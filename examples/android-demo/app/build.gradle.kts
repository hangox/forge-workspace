plugins {
    id("org.jetbrains.kotlin.jvm")
    application
}

repositories {
    mavenCentral()
}

application {
    mainClass.set("com.example.forgedemo.MainKt")
}

kotlin {
    jvmToolchain(17)
}
