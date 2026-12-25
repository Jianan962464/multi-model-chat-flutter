println("::error::MARKER script start")
plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 固定签名（v1.4 起）：自签 keystore 以 base64 内嵌，构建时解码使用，
// 保证每次 CI 构建签名一致、可覆盖安装。仓库公开意味着任何人都能用同一
// 签名打包——这是个人自用 App 的取舍（不上应用商店、无付费/账号资产）；
// 若将来分发给他人，应改走 GitHub Secrets 注入私有 keystore。
val releaseKeystoreFile = file("mmchat-release.p12")
releaseKeystoreFile.writeBytes(
    java.util.Base64.getDecoder().decode(
        "MIIKXAIBAzCCChIGCSqGSIb3DQEHAaCCCgMEggn/MIIJ+zCCBFIGCSqGSIb3DQEHBqCCBEMwggQ/AgEAMIIEOAYJKoZIhvcNAQcB" +
            "MFcGCSqGSIb3DQEFDTBKMCkGCSqGSIb3DQEFDDAcBAgvUmsBB3lH2wICCAAwDAYIKoZIhvcNAgkFADAdBglghkgBZQMEASoEEHnR" +
            "XmlWviRK4IVENecSAdaAggPQ21xw9XATvxVqVGWW1ObHQc/ecwb3bwTjOrxzjL+ju53KQqyD1oeZQDjqpa+DY75VlIW7QKCjVLE8" +
            "63Rf9nSkkVMmYOqGtdgLcWfpT1w4RZGac/o3eiHvRuvn4RXfVcyyyRKxOCwUsYNyC6YSfkcAv1XPn7b+XOghsSrPZ/NOLgP31fRe" +
            "xBZapqmFgte19VN2mqAdWcNGWUFe3F6xRGxADBy7ButUkkrZZ0xVH4YwU2LS1kzKx3EWUjHu23AexJZ4YIE1Fvj0TzQ0jofl+w5D" +
            "nYWpa7X0WWNKY+ObnUehp4NQJpo63z/6+arjHvzgCYVm4xdoIWK7hfEoRy8w73jk+WaqNPuOxxHVf8csGm4rZkgN4CMfaf8MNtp0" +
            "TZFvxeBsdGlOD2U4tErow7S0qmli7mhV+TeuCNKO0jnd31jTQeqVD7YrXmqvW6rc7ekHn1pkRu+Y36B7hpL+0BTqcrsfYoAmdGBv" +
            "mwH32v7bLUph9x8qaiK5pD4Z/2sgqlC4ZslBF99mwsC6axP+epSRqh2iFF766apTOQG+pcvxT+c3uUGL8WQc4TA+EGP5aPEJ5t5h" +
            "Kkwk33+/keBlwGU0c6vtGGVOW2T6Z1S2zmgv3HuogP6GvkV7Ju8a0zm+Mo7IOx7WoN1AOL+Zi3KB29qw6qKiR3DkUITdrgJLZVI9" +
            "H+dEvQmzqKRqYElNAkXTzRtJ3BhB5YcC3jK8iRePwWxmw0DX5O2Mit9jz2PwLte+EC15ML/WhuDYDSB6f1fXD7hAJsptmYhzELse" +
            "+ReUXwSTkq2+RB4vUlS+el7nl04uHAO58k5YfXEPCJ8fEJvJxOIBD4JgipbucVNAoRV0qLm4LjTnkuPMjZ8AhL/KfXbL5x17vmnD" +
            "KlqPdWpcPY6AVQWM6cFJBROPEnG+jUXFbHzLwBp4rHF1LiKEiU/r0Wy2+Bo9ewIIM1tNJY5Tu4kr7jdrjNsAVf2SbEmyKO6Kb43n" +
            "t/YbaaEQx45SGOmIiUEdTZILeuF4FZ6jDJc7zYgSt1CHgfxc2SjyMTaSIKo9ltQuyUctFFjU/BPox4pi7O7Ccsk7qHydkyPcVWhJ" +
            "dT83mTEo5a+HNBtox7H8EkjYpvaZ/D/l39Tal/d0KZ96PiL8+RJJ5MuhJ9ruxLcGZn5UlE+/UN6CuZueGoo0iOjUrWImLwHk5KTY" +
            "AcFhIEz7v2cFd/ko1EHGnWE1/yxLf9icdtclpbrZpXwI4+BviWPItV/F7kC5mpdJzAnxTrST1H6IaaXuWAj0mUffKb091ZjYtl7n" +
            "VJeV98UE6/Gb1kjIQJZ050hOJTCCBaEGCSqGSIb3DQEHAaCCBZIEggWOMIIFijCCBYYGCyqGSIb3DQEMCgECoIIFMTCCBS0wVwYJ" +
            "KoZIhvcNAQUNMEowKQYJKoZIhvcNAQUMMBwECJa/1o0Zr40xAgIIADAMBggqhkiG9w0CCQUAMB0GCWCGSAFlAwQBKgQQ6BMsYJZt" +
            "cKnEwiF6itvdhwSCBNA830aTHWGestkg9ItvS56rNjRQNAgNPLuaCuhz/fe4cOi5tuAIeYl3F+f7d64VTxwu/Peu4/Qf2PQeDf21" +
            "+Z+N9ibv9K0YHWeUNnp6UmuKStK59umLGp4PtC7Y14Fh4ihAiKChqzjSbtj15ElRBCse0X2yrqu5CIeVldHN+LRZ4KagomZcTXWp" +
            "LmX9A7dLo3fHGIFekp3I1Liitty2sYuzB0/6W96dn+sxarvDrGcJ+qmY7TY+ITXCJINdq5HTQdIvyDzoRexwKirxYD03fEB9MTKI" +
            "p1wHVJPkY0msNEljJV7PdKekYn+MCSmrKsxBPkDkDsDPY7Rr8uwyP7TXi7KWBwwpHn202xe5xylN7A2wNTbTz4HGxXoDtXXsB4Fh" +
            "sN+Ols7Lbrgnuq9IOqrPKoJxxTZLZXT2c/sXaUEzbkNcJ24t0kEa5etA3QR/TV2xKjo2ugSqzSoMpq0PDORHdwEEW5+Qno0WM2nl" +
            "AqqI5a/CSIHaRu68yUbElO26hhakEoNnpGH5H4+KPC0fa3TYIKVS5/dljkjEqXOcIEePjzMARijlPH37jjaYXL1sOK7sVhc44uth" +
            "OcSsOYbpwphDp+yLAo1I/XWR3JKsQoWUIMETSpUP3doUrQ6+VIiV3AFMfKQKmyHup9fDC59vce82FW/1zk/GBBy6//xIBnVgSQQU" +
            "QuSYP3CaPJqIQ58mucELk+gMarfGtsf78kLGo0ZCP9mjAgChCEWs1hJpQOJZd6Vi6JhQ3jLpkDUSeQOMiLm3JxGZJqd5ApzGABDL" +
            "DT+OEhkjvlgpTnXjf9bMaO4Lpdpf7C2pdUnLjo6rRVq3s+XaYJGTnUpklqv/fDdA47mWzV+rgqfhxfF52wGCJFT6cioE2LDtVIab" +
            "R0EZdGf/w3UvGayegdvW23dv7xIfSLG0LfMMo/sKJY7a83jdXN97cVEwIT7JnLFmguLYk2qHWk1/CqcpeRFk5GOoOtFauPAPhM1H" +
            "uogtcJdxQ8poNFSoePL/Zy7LSmq46UEjlUC5gUDxKfbRULGgi48cY5KFTSZUw7CDPWHEPWqzyFvWzwpfiG4GtdTNf7muw8QBfOLm" +
            "geYru1C9n06YckuCjcOIZUNjf7A6EYhSc5NZaFO46s+1+rFrZd2zsg7EkRiNDTXPdLeyzXNrspyEAfz90JN05fLTPxpGLms29QeT" +
            "N4hijw59cuwOxQZrqpBrct9R3ewFZb1FE4+qQYyulL/HPAlwy0/ZkiOKvqHEU56jKcWEyDD010G0e4VHsXyAPiQvqiqYrR44dPZQ" +
            "Gx/qHk2c/ktLy/HeD/97HAomfTkMdtbUmRijlUyl9Nbde3z6G9o6StYCYD4dAL3H2qshp7+s/Vx/WaHtV8gRSVY3xu7wPrU7Rvri" +
            "I3VjedQ3LQi8I3D2ngHV9Eq6KSzc1ZPfQVImbYPDZlB939gvw0VsE68dBCL1/h7Zgx9SeFNjcpUWVBJdqlu7KHEYbZn5uKv3LQHx" +
            "WNtTkromT0+c0K9d5QU5PtTVPo6K+xfDyxW5g5Y1CGvnWuze7rMkMhDDJfP/q5pMLLort3qxGyZsZhpnnyETjEzDwSnG56VV6/sw" +
            "4FSNB3Td9zcYQOCct7ZPEqFIxrdCx7r4IJ0eV8DjqoW15Rq0clykkQWmjssH8DFCMBsGCSqGSIb3DQEJFDEOHgwAbQBtAGMAaABh" +
            "AHQwIwYJKoZIhvcNAQkVMRYEFFkS8zYjPgHeedbrWYWRzDp7A+I4MEEwMTANBglghkgBZQMEAgEFAAQg7jZJhH8UTD1vW2eQKXqR" +
            "amaU4LodvHzG8fB9RXqURE8ECMGOR7EP15w5AgIIAA=="
    )
)

println("::error::MARKER keystore decoded")
android {
    namespace = "com.example.multi_model_chat_flutter"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.multi_model_chat_flutter"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            storeFile = releaseKeystoreFile
            storePassword = "mmchat-fixed-signing-v1"
            keyAlias = "mmchat"
            keyPassword = "mmchat-fixed-signing-v1"
            storeType = "PKCS12"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// 临时诊断：把失败任务原因打成 GitHub Actions annotation（修好后删除）
gradle.addListener(object : org.gradle.api.execution.TaskExecutionListener {
    override fun beforeExecute(task: org.gradle.api.Task) {}
    override fun afterExecute(task: org.gradle.api.Task, state: org.gradle.api.tasks.TaskState) {
        var e: Throwable? = state.failure
        while (e != null) {
            println("::error::TASK ${task.path} FAILED: ${e.javaClass.name}: ${e.message}")
            e = e.cause
        }
    }
})

println("::error::MARKER script end")
