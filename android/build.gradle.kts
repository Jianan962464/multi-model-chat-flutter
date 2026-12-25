allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// 固定签名：把固定 debug keystore 写入 ~/.android，release 沿用模板的
// debug 签名配置，从而每次 CI 构建签名一致、可覆盖安装。
val fixedDebugKeystore = File(System.getProperty("user.home"), ".android/debug.keystore")
fixedDebugKeystore.parentFile.mkdirs()
fixedDebugKeystore.writeBytes(
    java.util.Base64.getDecoder().decode(
        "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" 
    )
)
