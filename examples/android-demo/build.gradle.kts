// 根工程声明：子模块通过独立 build.gradle.kts 配置插件，无需私有 Maven 仓库即可验证 Gradle 远程构建
plugins {
    id("org.jetbrains.kotlin.jvm") version "2.0.21" apply false
}
