---
name: forge-admin
description: >-
  forge 管理面（manager /api/*）的生产运维操作。用管理页凭据换取会话 cookie；软隐藏/恢复合成测试构建（POST /api/jobs/hide、/unhide 及三计数解读）；查询被隐藏任务（?includeHidden=true）；启用/禁用/安全移除 Runner（PATCH/DELETE /api/runners/:id）与查看 state_change_reason；取消卡住或异常构建（DELETE /api/jobs/:id）。当用户说“隐藏测试构建”“成功率不准”“禁用这台 runner”“移除 runner”“取消这个构建”“这台机器为什么被禁用”“管理页 API 怎么调”时使用。生产部署走 forge-deploy，测试走 forge-test。
---

# forge 管理面操作手册

**本手册所有写操作直接作用于生产 Manager 的 `/api/*`。** 默认纪律是：**先 GET 只读核数、再执行写操作**；能用只读接口查明的问题，绝不用写接口试探。

> 动手前按需读取 [machines/machine.md](../../../machines/machine.md) 确认 Manager 地址（`<manager_url>`）。

---

## 一、凭据安全与获取会话 Cookie

- `/api/*` 管理接口**仅认会话 Cookie**（`sessionAuth`），传递 `Authorization: Bearer` 会直接返回 `401 BAD_TOKEN`。
- 只有 `role: "admin"` 的会话可执行写操作；`readonly` 会话写操作返回 `403 ROLE_FORBIDDEN`。
- **凭据零明文**：严禁把管理页密码写进 git 文件或 `curl -d '{"token": "..."}'` 命令行参数（会被 `ps` 看见）。通过团队密码库或用户输入写入 `0600` 临时文件注入，用完即删：

```bash
ADMIN="<manager_url>"   # 例如 https://forge.example.com
CJ="/tmp/.forge-admin-cj"
install -m 600 /dev/null /tmp/.forge-admin-body.json
# 安全写入 JSON：{"token":"<admin_token>"} 到 /tmp/.forge-admin-body.json 后执行：
curl -s -c "${CJ}" -X POST -H 'Content-Type: application/json' \
     --data @/tmp/.forge-admin-body.json "${ADMIN}/api/session"
rm -f /tmp/.forge-admin-body.json

# 验证当前会话身份
curl -s -b "${CJ}" "${ADMIN}/api/session"
```

---

## 二、软隐藏 / 恢复合成测试构建（`hide` / `unhide`）

用于将压测或探针机留下的合成失败构建从首页成功率与默认列表中软隐藏（不影响历史详情 `GET /api/jobs/:id`、产物拉取及调度占槽）。

### 1. 先查数，再动手（必做）

支持按 `hostname`、`clientEndpointId`、`project` 组合筛选（至少传一个，空 body `{}` 会被 `400 INVALID_BODY` 拒绝）：

```bash
# 查看可见条数 vs 包含隐藏项的总条数
curl -s -b "${CJ}" "${ADMIN}/api/jobs?hostname=<ci-test-host>&pageSize=1" | python3 -c 'import json,sys;print("可见:",json.load(sys.stdin)["total"])'
curl -s -b "${CJ}" "${ADMIN}/api/jobs?hostname=<ci-test-host>&includeHidden=true&pageSize=1" | python3 -c 'import json,sys;print("全部:",json.load(sys.stdin)["total"])'
```

### 2. 执行隐藏与三计数解读

```bash
curl -s -b "${CJ}" -X POST -H 'Content-Type: application/json' \
     -d '{"hostname":"<ci-test-host>"}' "${ADMIN}/api/jobs/hide"
# 恢复可见：POST /api/jobs/unhide
```

返回 `{ "matched": 4, "hidden": 3, "skippedNonTerminal": 1 }`：
- `matched`：命中的总行数（含已隐藏和仍在跑的非终态）；若为 `0`，通常是筛选条件写错。
- `hidden`：本次**实际变更**的行数（非“累计被隐藏总数”；第二次幂等执行会返回 `0`）。
- `skippedNonTerminal`：被终态护栏跳过的正在运行/排队任务（`hide` 永远不会隐藏非终态任务）。

---

## 三、Runner 查询、禁用 / 启用与安全退役

### 1. 查看节点状态与禁用原因（`stateChangeReason`）

不要靠猜判断某台机器为什么不接活，直接读取列表：

```bash
curl -s -b "${CJ}" "${ADMIN}/api/runners" | python3 -c '
import json,sys
for r in json.load(sys.stdin)["items"]:
    print("%-24s state=%-9s online=%-5s retiredAt=%s reason=%s" % (
        r["name"], r["state"], r["online"], r["retiredAt"], r["stateChangeReason"]))'
# 如需查看已退役节点，追加 ?includeRetired=true
```

### 2. 禁用 / 启用节点

```bash
curl -s -b "${CJ}" -X PATCH -H 'Content-Type: application/json' \
     -d '{"state":"disabled","reason":"维护升级或磁盘清理"}' \
     "${ADMIN}/api/runners/<runner_id>"
```

响应恒为 `{}`，**改完务必回读 `GET /api/runners` 验证 `state` 与 `stateChangeReason`**。禁用后不再分配新任务，已在跑的构建不受影响。不要随意修改接管节点 `tags`（清空 tags 会触发 `409 EMPTY_TAGS_REQUIRES_CONFIRMATION`）。

### 3. 安全移除退役节点（三道守卫）

```bash
# 前置：1. 已禁用（disabled）；2. 无活跃 v1/native 任务；3. 建议已停服务，若仍在线需显式带 confirmFreshHeartbeat=true
curl -s -b "${CJ}" -X DELETE "${ADMIN}/api/runners/<runner_id>?confirmFreshHeartbeat=true" -w '\nHTTP %{http_code}\n'
# 预期返回 HTTP 204 空响应体；移除只标记 retiredAt 吊销凭据，不清理远端磁盘。
```

---

## 四、取消构建（注意：`DELETE /api/jobs/:id` 是取消而非删除）

Forge 不提供删除历史 Job 记录的入口。`DELETE /api/jobs/:id` 的真实语义是向执行器下发取消指令（`performCancel`）：

```bash
curl -s -b "${CJ}" -X DELETE "${ADMIN}/api/jobs/<job_id>"
```

- 返回 `{"status":"canceled"}` 或 `{"status":"cancel_requested"}`；对已终态且非 `canceled` 的任务会回 `409 ALREADY_TERMINAL`。
- 仅在 Runner 永久失联导致任务卡在不确定状态时，才考虑应急释放接口 `POST /api/jobs/:id/force-release`。

---

## 五、操作结束清理会话

```bash
curl -s -b "${CJ}" -X DELETE "${ADMIN}/api/session"
rm -f "${CJ}"
```
