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
val decodeReleaseKeystore by tasks.registering {
    outputs.file(releaseKeystoreFile)
    doLast {
        releaseKeystoreFile.writeBytes(
            java.util.Base64.getDecoder().decode(
        "MIIKRAIBAzCCCe4GCSqGSIb3DQEHAaCCCd8EggnbMIIJ1zCCBa4GCSqGSIb3DQEHAaCCBZ8EggWbMIIFlzCCBZMGCyqGSIb3DQEM" +
            "CgECoIIFQDCCBTwwZgYJKoZIhvcNAQUNMFkwOAYJKoZIhvcNAQUMMCsEFH7YqLTXJM6qHFauthoNZP3pjngSAgInEAIBIDAMBggq" +
            "hkiG9w0CCQUAMB0GCWCGSAFlAwQBKgQQSYjd7tzL5PXF5oq3n41ebQSCBNAqsmRjB+vfhkg6yqiB7rn/2fiiOk+73u2v0oYrJafC" +
            "12HCMCw66mMBu621SIluky0pPEv/GBrzHjN4Cszptj/VdR+001HCyR7sYUL5VaBBynMDh7BgQSDZf55Hmj8taCfRSrynvhuHzwLk" +
            "Hr5QyHN1jE7OvqnjeHN2BrSw2Xcaj0r/vY5egng0OZuZlEftIbg3K5X1DO2l0xNimQ9KWn8kNKB7yAuNCW7qjr3W6jByWqeknUy2" +
            "7gcozAakKZoALSqHjUj7G4tTjf8zmr0n89DW7WMgGDLT8QP+61x9cU7WLMctXLkVSVI6bAFNS8tIOhuOia/nMSFF057r0zkl6DAE" +
            "ibTLgxq6oHXu8pB9Ve7mGYlwW7mM966otchiROz/dny83+4EJdGT6swf6HO+FpjGmONDe0g+RAS5L2PJU6okCG0hW5YEWAEYlCPB" +
            "HGiZLNMeMYEfKEYgwyq7VC7t6XqXWiGwa6/TqhRcqpfDbqU2437CUPv3eOiRLRrZue00uw7jr9oNIQYI/rQpGPnJbOMVlQ44g4n8" +
            "z8r924BFjYcjmULgP9MFwLOK0mVJQDYj2nBusCZGG161ze1FzH8+X5KOrpiacIX9MaRK1vAZJ/WTjatjXU479FtPPS5c36CFgWeH" +
            "vbmtQTtgESEXjAEfxfSrwsD+76X4c5WzBeOw80YQQXkxZaZU2fVmZCy6OQ0QnrSPGlNJPL7FBYr9DouV8C2TfX6SEUQGy/2PawBU" +
            "AKT2+uT4ufzh0El64a2K1sOYovdGEbkkepomI0FPNn9iRrlsZEwbAhK6oAng544r2Vq445P4esx8oeGpYt/ixuiM7wM4l+pNGEo7" +
            "+y15nHkN4TinpgIkKcDLw0KwO+c2WG0z00biCB7T3EumMJ//g6I61JZiXWI6wP4uyU8dkfdtBx+9ZJ0/nqIsQNAsVMTvqwvFPx1Q" +
            "t2L4lROKoeAt1RysfxCXMcYegrCHuKwAB94XCSHay8d+yV7BtkUd4qWYzSujm5khY2Zed/5XBKzSpfx7wc3LkI97R8rrcEKqIpsP" +
            "3X2dYNKhZPoxECAL+q7Al4XEWQcTu7xx5gfN9Kugz/1G6biEWlDnxzTuf9qfdSd8Cmlwoy+syfmwuUShaU0P+w5qKaiy4Bb+gw5B" +
            "kMwKmQ7NPCW9f6Lemr+18gmgM+biyr54hBmcNqJV8Z3czkDhjMizW/RfUx1Q1aGNfQLky6CTm8OIUNdzGz1yoHAY42YUDkvrCYFr" +
            "ruFyNGei3pOX1H6LE8BOXTQEWM5hS8qFKQEWTa1gZjORI6CCjvptAh40L1ZcPwq9rPMPMejiLbFIkPLqIdDrr7HQESY1psuX8Ofj" +
            "wiNspMLTpMG6OaWY6U+Rhnh8SV5KVFshO9d1/Jmhqs01xPn8ZmB8tPLYSHVn8h8G/rni4vxMJHq9ZM6SRBGS4VY42tO3OqI0fRb1" +
            "uPGutihjzdQnjYoDW6NxYAuUPjSGxX44N/Orsf6Lm1NWa8n+SF418sLR3grlGTzEIkTqxKzCRPUIg5aY/zBgnVfiPvCUIBcVoD7Q" +
            "+jYFokV40WRnaNwZYS8aDYU+xUWSo29tb3k+ns8wtw1s38IPy5ZxZWW7QoRjNgFnIIiT/JV3KXzcFlrbd2wWtIe9KInpr15IMi3e" +
            "2jFAMBsGCSqGSIb3DQEJFDEOHgwAbQBtAGMAaABhAHQwIQYJKoZIhvcNAQkVMRQEElRpbWUgMTc5ODIxNzIyOTM4MTCCBCEGCSqG" +
            "SIb3DQEHBqCCBBIwggQOAgEAMIIEBwYJKoZIhvcNAQcBMGYGCSqGSIb3DQEFDTBZMDgGCSqGSIb3DQEFDDArBBSrpCd8VpQDLgYE" +
            "3LL4he4C2E7LDAICJxACASAwDAYIKoZIhvcNAgkFADAdBglghkgBZQMEASoEEGO3u2auefNV5fRdD2X4yhWAggOQpU5GC9s/pEsN" +
            "0wu/X5TPIi9mUotplJbg7tPpQskR0otsPxTyBu1jJ+hwTbOP8fcXM+BZ2sXsp78pYNyIurwXZM36uV5IyxvX1QZznN4T1TYq6AQP" +
            "5NtATs/lq2e/SfXnRC/gw2dzgB7CZJmIi+/+1GfZ0TXa9LA83kNWPY+wOIBgiXkaXXMLApIAVlovml/Qu2UMKRDi32C0gCiSf78d" +
            "uYfbbZYvznt03cdYntuA3wsILhnKsTKSUhmP/qaN8c0qftcbPBhM9r910C41ogUgdTEHHoN8fPrQ6UI5CJFdeVi1oeqNExPgzfxj" +
            "Z1Yxh8UDzpUnrwBGtWtiXKjvp+SHvD+pDSKXmfhlq9Qn4T/ay8XhMJ/S0//vTErt7DhkjSvCxjVJVntXZ2E2zg+Psp/C0qhL4vHe" +
            "m+E7l0w4/l3KeZg/3NIFus4MfMdU99nP61eB8jv+2rbc/SqzyQrNgvlqWXoa2r3mtZ7Ye1t88OJFRBuyg4rmhp4y/oSm1Cps59zN" +
            "dntxwt+WhY8Q1stAOkxrjNreZM5VlE/yQ83qdiyLqKF8HBB3EHFAS68Sb0HP9MswWgxDq5k3JyYI4b59H0OcO0emiWwM3JBnRPWm" +
            "puekItdETMkibVV7Rryg8vWA8Ob8Wu7i/VwNsss2zEvwxd7MC8yv9PpL5DkrlksYqbsM0F9GR/cuPM07VpsCm46CVmRm+KBKcd2z" +
            "tGQE7FbJOc3BHVD0gGH8ZinOh75NQT1kfhpG+XWt02GDglScPAVpeT0fOtbYfqTilx0S36dMcT6AQFV+bIKJTY4fWu0idoEl/Auz" +
            "jaxAZdNK8rzzU3qLpGD4pM9Z/pNer/OwLq9D+Uyla4hRPjvsUf1wbpptB2V7qddxgymJu5obmxIksOJAyOcdTYMD5c7WD6qt0OV0" +
            "uWerWpPyNX5d5RWyx8lixXUkqP3iElHA/oe4uaHp3xdYQNhd/LKPSjAaPOManGojstyShLmMzSP1IQcxlfdUDBj4RJe/Ixgwvupb" +
            "uRTf3BpFdG++IjgPoPthTzKhE8eNT46bWDjpbcJ9yQT6Oh3bSQHOrHCexym+JI1zsGoqoAcvQ+w93IFKh05htKhcCBbzG74dsilq" +
            "m16aYo5wveED5ru/AZIs4kW9Nex2Yx0v4hCDRclhxinxjldlPnhj2miBNa6Sn8rj42RSiLo8csvYKMTVKhYc060J7LC9hFjNz+Ti" +
            "YLR+ME0wMTANBglghkgBZQMEAgEFAAQg5ZHNwFe0p+gmogMDWvIk1An1zInZAi10Jco833CeQ7YEFJh32C9SEOyX7GMOKyK0Pk7M" +
            "QUqTAgInEA=="
            )
        )
    }
}
tasks.matching { it.name.contains("Release") && it.name != "decodeReleaseKeystore" }.configureEach {
    dependsOn(decodeReleaseKeystore)
}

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
