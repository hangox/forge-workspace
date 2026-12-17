<div align="center">

<img src="./assets/forge-logo.svg" alt="Forge Logo" width="80" height="80" />

# Forge Workspace

**Official deployment & operations workspace template for the [Forge](https://github.com/hangox/forge) remote build system — bundling sanitized machine inventories, AI-guided 5-step bootstrap skills, and end-to-end Android/iOS demo verification.**

[![Core Engine](https://img.shields.io/badge/Core_Engine-forge_Submodule-2563eb?style=flat-square)](https://github.com/hangox/forge)
[![Template](https://img.shields.io/badge/GitHub-Use_this_template-16a34a?style=flat-square)](#5-step-quick-bootstrap-flow)
[![AI Skills](https://img.shields.io/badge/Dual--Dir_Skills-9_Included-7c3aed?style=flat-square)](#skills-overview)
[![Agents](https://img.shields.io/badge/Agents-Antigravity_%7C_Claude_Code_%7C_Codex-0284c7?style=flat-square)](#repository-layout)
[![License](https://img.shields.io/badge/license-Apache--2.0-475569?style=flat-square)](#license)

[简体中文](./README.md) | **English**

</div>

---

> [!IMPORTANT]
> **Looking for the Forge core source code or full documentation?**
>
> This repository (`forge-workspace`) is the **official companion deployment & operations template**. The core engine source code lives in **[`https://github.com/hangox/forge`](https://github.com/hangox/forge/blob/main/README.en.md)** (mounted as a git submodule at `forge/`), and deep-dive architecture, CLI, and operations guides live in the **[Forge Wiki](https://github.com/hangox/forge/wiki/Deployment-and-Workspace.en)**.
>
> *Preview asset path note: in this preview bundle the header logo and architecture SVGs resolve via `./assets/...`; when published at the root of the standalone public `forge-workspace` template repository, map them to `./assets/forge-logo.svg` and `./assets/arch-workspace-{light,dark}.svg`.*

## Table of Contents

- [Architecture & Repository Split](#architecture--repository-split)
- [One-Prompt AI Deployment (Copy & Paste)](#one-prompt-ai-deployment-copy--paste)
- [5-Step Quick Bootstrap Flow](#5-step-quick-bootstrap-flow)
- [Sanitized Inventory & Security Boundaries](#sanitized-inventory--security-boundaries)
- [End-to-End Verification Examples](#end-to-end-verification-examples)
- [Skills Overview](#skills-overview)
- [Repository Layout](#repository-layout)
- [Submodule & Configuration Hygiene](#submodule--configuration-hygiene)
- [License](#license)

---

## Architecture & Repository Split

Keeping core engine code separate from team-specific infrastructure lets you pull upstream Forge releases cleanly while keeping real server inventories, topologies, deployment records, and operational skills inside your own private team repository.

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/arch-workspace-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/arch-workspace-light.svg" />
    <img src="./assets/arch-workspace-light.svg" alt="Forge Workspace and Cluster Topology — Outer Private Ops Template and Upstream Engine Submodule" width="100%" />
  </picture>
</div>

| Repository | Role | What Belongs Here |
|---|---|---|
| **[`forge`](https://github.com/hangox/forge/blob/main/README.en.md)** *(mounted at `forge/`)* | Generic open-source engine | `manager/` (Hono + Drizzle + SQLite + React Web), `crates/` (`forge-runner`, `forge-client`, `forge-proto`, `forge-plugin-git`), `android-studio-plugin/`, AI Agent plugins, protocol schemas, Dockerfiles, integration tests, and 5 engineering skills. |
| **`forge-workspace`** *(this template → your private team repo)* | Team deployment & operations hub | Your team's `machines/` inventory & network topology, operational runbook skills (`forge-bootstrap`, `forge-deploy`, `iroh-relay-deploy`, `forge-admin`), real-machine `records/`, and runnable `examples/` templates. |

---

## One-Prompt AI Deployment (Copy & Paste)

After creating your repo from this template and cloning with `--recurse-submodules`, open the **workspace root** in **Antigravity**, **Claude Code**, or **Codex** and paste either prompt below to launch guided preflight checks, deployment, and demo verification (with strict **zero-plaintext secrets** guardrails).

> [!NOTE]
> **Self-hosted `iroh-relay` is optional (only when needed)**
>
> You do **not** need a self-hosted `iroh-relay` when workstations and runners sit on the same reachable subnet (direct QUIC P2P) or can use the default public relays. Deploy a self-hosted bridge relay via `iroh-relay-deploy` only when laptops and wired runners live on isolated subnets or inside an air-gapped intranet.

### Prompt A — Standard Guided Rollout (Recommended, Single-Host or Multi-Node)

```text
Please read AGENTS.md at the workspace root and load the forge-bootstrap skill to guide me through deploying Forge:
1. Collect my target host details (control-plane host, Linux Docker / optional macOS Native runners, and whether isolated subnets require an optional self-hosted iroh-relay) and write them into machines/machine.md and machines/topology.md.
2. Run read-only preflight checks (Docker version, free disk, ports, connectivity) across each host and show me a summary table for confirmation.
3. Once confirmed, use forge-deploy to bring up forge-manager + forge-web and the runners (only run iroh-relay-deploy and register RelayMap if my subnets are isolated or air-gapped).
4. Verify cluster readiness with forge-admin and walk me through an end-to-end test build with examples/android-demo (and examples/ios-demo if macOS/iOS-on-Linux runners are attached).
Enforce zero-plaintext secrets throughout — never write passwords, tokens, or private keys into tracked files.
```

### Prompt B — Single Linux Host Quick Trial (Skip Self-Hosted Relay)

```text
Please read AGENTS.md at the workspace root and load the forge-bootstrap skill to deploy Forge in single-host trial mode on this Linux machine: first run read-only preflight checks (Docker, disk space, ports 7877/7878/7979) and show me the result; once confirmed, use forge-deploy to start forge-manager + forge-web and one Linux Docker Runner on this host (skip self-hosted iroh-relay for now), then help me install the CLI and run examples/android-demo for my first remote build.
```

---

## 5-Step Quick Bootstrap Flow

### Step 1 — Create Your Team Repo & Clone with Submodules
Click **`Use this template`** on GitHub to create a **private** repository for your team (for example, `my-team/forge-workspace`), then clone recursively so `forge/` is initialized immediately:

```bash
git clone --recurse-submodules https://github.com/<your-team>/forge-workspace.git
cd forge-workspace

# If you already cloned without --recurse-submodules:
git submodule update --init --recursive
```

### Step 2 — Run AI-Guided `forge-bootstrap` Inventory & Preflight Checks
- Open the **workspace root** in **Antigravity**, **Claude Code**, or **Codex** and ask the agent to load the **`forge-bootstrap`** skill.
- Follow the interactive wizard to populate [machines/machine.md](./machines/machine.md) (domains, container registry, host SSH paths, disk mount points) and [machines/topology.md](./machines/topology.md), then run read-only preflight checks against [machines/env-checklist.md](./machines/env-checklist.md).

### Step 3 — Deploy Manager, Web, Runners (and Optional Self-Hosted Relay)
- Follow **`forge-deploy`** to build or pull container images and deploy `forge-manager` + `forge-web`, Linux Docker Runners (including optional iOS-on-Linux offline build images), and macOS Native Runners.
- **(Optional, only when needed)** Only if workstations (e.g., office Wi-Fi) and runners (e.g., isolated wired LAN) cannot reach each other directly, or you run in an air-gapped intranet, follow **`iroh-relay-deploy`** to deploy a self-hosted `iroh-relay` (`v1.0.3`) and register it into Manager's RelayMap. Otherwise, direct P2P or default relays work out of the box and you can skip this step.

### Step 4 — Verify Control Plane & Run End-to-End Demo Projects
- Use **`forge-admin`** to verify Manager Web authentication, runner health, and scheduling readiness.
- Run the bundled [examples/android-demo/](./examples/android-demo/README.md) and [examples/ios-demo/](./examples/ios-demo/README.md) projects to validate full end-to-end remote builds, CAS sync, live logs, and artifact pull before touching production repositories.

### Step 5 — Onboard Production Repos & Maintain Daily Hygiene
- Copy the minimal `.forge/config.toml`, `.forge/recipe.md`, and single-source `AGENTS.md` (with `CLAUDE.md` containing `@AGENTS.md`) patterns from `examples/` into your application repositories.
- Run all operational changes, upgrades, and troubleshooting from this workspace root, and guard agent configuration integrity with `node forge/scripts/check-agent-configs.ts --root .`.

---

## Sanitized Inventory & Security Boundaries

This template enforces clear operational boundaries so teams can collaborate safely with AI agents without leaking secrets:

- **Three-Element Host Identity**: Every host record, command log, and verification report under `machines/` and `records/` must identify nodes by **Hostname + IP + Role** — never ambiguous labels like "the Mac mini" or "build box".
- **On-Demand Inventory Reading**: Real host addresses and SSH paths live in `machines/machine.md` and `machines/topology.md` and are read on demand — never `@`-imported into global instruction files or committed into the `forge/` source submodule.
- **Zero-Plaintext Credentials Policy**: Project tokens, admin passwords, registry credentials, TLS keys, code-signing `.p12` certificates, and Ed25519 private keys **must never be committed** to any tracked file, passed via shell `argv`, or pasted into chat logs. Inject credentials via your team's password manager / secret vault or ephemeral `0600` files and clean up immediately.
- **Local Personal Notes**: Put workstation-specific reminders in `.gitignore`-ignored `LOCAL.md` (never create `AGENTS.override.md`).

---

## End-to-End Verification Examples

The [`examples/`](./examples/README.md) directory ships minimal, sanitized reference projects for both mobile platforms so you can validate a fresh cluster in minutes and reuse the configs for real repositories:

| Demo Project | Target Runner Kind | What It Validates | Guide |
|---|---|---|---|
| **`examples/android-demo`** | Linux Docker Runner | `.forge/config.toml` (`tags`, `registry` image, `[[cache]]`, `[sync].exclude`, top-level `[[hooks]]`), shallow-clone preflight guard (`preflight.sh`), build scan helper, and a minimal Kotlin Gradle skeleton. | [examples/android-demo/README.md](./examples/android-demo/README.md) |
| **`examples/ios-demo`** | Linux Container *(iOS-on-Linux primary)* + macOS Native *(fallback)* | Dual-route named tasks (`ios-sim-linux`, `ios-device-linux`, `ios-sim-macos`, `ios-device-macos`), 12 GiB sync ceiling & secret exclusions, self-contained CocoaPods preflight, and remote unsigned build + local `[tasks.export-ipa]` `client.after` signing/export hook template. | [examples/ios-demo/README.md](./examples/ios-demo/README.md) |

---

## Skills Overview

The workspace exposes **9 dual-directory symmetric skills** across `.claude/skills/` and `.agents/skills/` (single-hop relative symlinks), ensuring Antigravity, Claude Code, and Codex discover the exact same operational and engineering guardrails when opened at the workspace root:

| Skill | Origin | Core Responsibility |
|---|---|---|
| `forge-bootstrap` | Workspace entity | Cold-start wizard for new teams: collects host facts interactively, runs read-only preflight checks, and orchestrates deployment + demo verification. |
| `forge-deploy` | Workspace entity | Release & production deployment: engineering guardrails, Manager / Web / Linux Docker Runner / macOS Native Runner upgrades, iOS-on-Linux offline image workflows, and rollbacks. |
| `iroh-relay-deploy` | Workspace entity | Self-hosted Iroh Relay (`1.0.3`) deployment & troubleshooting, dual-NIC relay criteria, hot RelayMap registration, and macOS Local Network Privacy (`EHOSTUNREACH`) triage. |
| `forge-admin` | Workspace entity | Manager `/api/*` operations: session auth, soft-hiding synthetic test builds, runner enable/disable/retire & `state_change_reason` inspection, and job cancellation. |
| `forge-discipline` | `forge/` submodule | Troubleshooting discipline, probe validity, evidence standards, shared worktree rules, and multi-agent coordination. |
| `forge-docs` | `forge/` submodule | Source repository documentation, numbered indexes, and one-file-per-item `docs/todo/` workflow. |
| `forge-git` | `forge/` submodule | Git remote topology, rebase/push safety, worktree lifecycle, and large artifact / LFS admission checks. |
| `forge-test` | `forge/` submodule | Rust local build concurrency coordination, unit/contract tests, Docker loopback integration tests, and real-build acceptance. |
| `web-design` | `forge/` submodule | Frontend design system specification (shadcn/ui + React) for `manager/web` and `forge-client/ui-app`. |

---

## Repository Layout

```text
forge-workspace/
├── README.md                 # Simplified Chinese guide (default)
├── README.en.md              # English guide (this file)
├── AGENTS.md                 # Single source of truth for workspace AI rules (<= 24,000 bytes)
├── CLAUDE.md                 # Claude Code shim importing @AGENTS.md
├── .gitignore                # Ignores secrets, .env, LOCAL.md, and .forge/ runtime artifacts
├── .claude/skills/           # 4 workspace ops skills + 5 symlinks into forge/.claude/skills/
├── .agents/skills/           # 9 single-hop relative symlinks (1:1 mirror for Codex & Antigravity)
├── machines/                 # Sanitized host inventory, topology & env preflight checklist
│   ├── 00-概述.md             # Entry index
│   ├── machine.md            # Host list template (hostname + IP + role + paths)
│   ├── topology.md           # Network topology template
│   └── env-checklist.md      # Read-only preflight checklist
├── records/
│   ├── verification/         # Real-machine troubleshooting & release verification logs
│   └── todo/                 # Ops-sensitive todos (tokens, renewal windows, host tasks)
├── examples/                 # End-to-end Android & iOS onboarding demo projects
│   ├── android-demo/
│   └── ios-demo/
└── forge/                    # Git submodule → https://github.com/hangox/forge
```

---

## Submodule & Configuration Hygiene

```bash
# 1. Update the forge/ submodule to a newer upstream release
cd forge
git fetch origin --tags
git checkout vX.Y.Z
cd ..
git add forge && git commit -m "chore: bump forge submodule to vX.Y.Z"

# 2. Validate dual-directory skill symmetry, single-hop symlinks, YAML frontmatter,
#    and the 24,000-byte AGENTS.md budget after editing skills or instructions
node forge/scripts/check-agent-configs.ts --root .
```

> [!NOTE]
> When `.gitmodules` configures `ignore = dirty`, running `git status` at the outer workspace root will not report uncommitted changes inside `forge/`. Always run `git status` inside `forge/` before committing engine changes. For step-by-step cluster deployment, runner setup, and Relay troubleshooting, see **[Forge Wiki · Deployment & Workspace](https://github.com/hangox/forge/wiki/Deployment-and-Workspace.en)** and **[Home](https://github.com/hangox/forge/wiki/Home.en)**.

---

## License

Intended for open-source template distribution under the **Apache License 2.0** (add the final `LICENSE` file prior to public publication).
