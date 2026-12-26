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

// v1.7.2 图标：用户定版图（暖色纯色底、飞檐节点、金线统一）以 base64 内嵌，
// 配置阶段解码并生成各密度 mipmap 与自适应图标，避免二进制文件入仓。
val iconPngBytes = java.util.Base64.getDecoder().decode(
        "iVBORw0KGgoAAAANSUhEUgAAAbAAAAGwCAIAAABHLKd9AAAxi0lEQVR42u3dd4BcVd3/8fM955bpW7MlddN7L6QTQlVKREAQEkJA" +
        "5FERseHP9gCKqI+FR9FHBYVQQpVepaWRThJCeu/b28xOvfeec35/zG4ICNJSZnc/L/0rhCWZufOe77mVnJZKBgAAjHG8BAAACCIA" +
        "AIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIA" +
        "AIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAAgCACACCIAAAIIgAAgggAgCAC" +
        "ACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCAC" +
        "ACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgi" +
        "AACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgi" +
        "AACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAg" +
        "AgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIII8OE0XgI46Qy8BHCSAqi1Uowx4gZjjBExrbWSjDHinBHh" +
        "FQIEETpFCpVShmmLcIAx7WViWkutmTBsYUaY1jKV8twMRxYBQYQOHkMluTDtcH6ifu/hJSvq1m+s27RJSVdrZQcKCwf1Kx4xuNv4" +
        "ycHi3l4yrjyHuMCLBicMOS2VeBXgBNVQSjMYclLNmx68f/vjT7Xsr2Ie58IkIsZIK6mky0wd7lU+8EtfHHzppYFImROPkUATAUGE" +
        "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" +
        "FRVxbvrC9QfWbfjXr5qrt/WdcMWhTS+mWmoNK+C5KX+45JQv/k9xjzGuk1sDgtbaMP3vvPqb7cvvNewgEbmZeEH5kOlz/mFY/hw7" +
        "+VwTN51U09IF/xWt2W5YAaa1m4lXjL5w/AW/kF46p4ZErZXpC29+44+bF/3J9IWJkZQOER8/67Yew87NuSZqzU1r3XO37Fn/hOkL" +
        "k2aemwrkdQ0W9qjeuTi/bPDw07/dbdAZnpvCYIggfoIVdHZU3Lb0rs2L/mT584gbWksuzHS8vqT3KdOuuEt5Tg59tWotTF9z9baF" +
        "9842TD9jxJgmYaZaaobP/NbgGde7yebc2fq1kqY/f+Orv9269K/+SKmWHiNGjGdSzVMu+1P5gBknojJat759+t9uB0d01C9qEma6" +
        "pe6Nf3xZeQ5xQzPFyfDchC9YPPMrjxqW//0jbfYn6/94l7l/33Le9/s/8jd8WLvtYP2BdYvvv9ryhbXWjGkiIb0MY3rApHn9Tplt" +
        "+SIYDBHET/55kZ6wAk6q6fW7L/XcDBFlb6RIRFor0w4TcZ1Lt1Yk4tJNSy/z77+ejXtubXmMnHRL24L03VddGD7DCqjjfHvzbA60" +
        "kowR/7fviezpyu9OqUTSy3iZRPZr5t2fQcywgoz40X8FYkRcaK0YEX3InKuz/9Pq6H/xfRdKKeURI33U60Nc0McZnIm0kk4q9u6/" +
        "SNxzkl16jZs29z4v2aSUh8Hww+BitQ/frrjQWkrPIWEw991FnNZaGL6ew8/jhsV0rhwB0FoL047V7Tq85VVh+toOLJKUbqiwZ48h" +
        "5+TSoRXNGGmtD219JRWrIm5kZx8iUkqbdqiw+6hQYY9sEY7Df1sTCSfZmIxV55cO1Fo3VW5S0m0bl0grL5BX7qZb3EyCOGeaEedu" +
        "Oh5L7+GcjkxpRKSkW9Z/uj9SqjyXiDTTnAsnFWuu2RYu6p1JNDipKHHjvcUnppVhBQ07GMjryrlx5CBSU9UWz00SCaYVcaOw+wgv" +
        "kxSmzYWZPV7cXL2tbc+1/g/bAQkzFa3UWnIutD7SRPLclJeKai1RQwTxU04RynOD+T2Ke4zev+EZf6RMa0VcpKLV3YeePezsHzIv" +
        "nVNLZmbYqcYDNbuXe5mEYQeznyKnpa7PGd/tO+la5sZZ7tzMTitmhIL5XVc9eVMgrzx7nxWtpOckxl3wl6I+U47za0tMK6YV4yK7" +
        "FDh67mNMt454rTXRxA0nFX3tbxelEw2mFdJMEYl0vK6s75Qx5/+Mvec5t8S00sojbjCtdOv35XuDyDQRMcYZ50f9U9LKZVq3/QqR" +
        "yJaUjvwKU94H/cD3z7bcDjbuf2vhPVeQFczmmIg7mXhR91HC9LlpFwtlLJk/fWW4YSaj1auf/mHT4Y3ZDa6gfMi4WbeFCnvJHDt0" +
        "q7U07XDd/tWrnrgpk2wkbijp9h3/5ZFn3SS9DLFcPG677sWf71v/JDcsrRUnMeKsm/qOv8xNx0/EMHtkN99H/be0VoYVqN+/dtWT" +
        "N2USDZwLKZ3C7qMmX3KH5c//gHOwsj/5I/8K/3mn4Qfu2fxYm4EyreD25fdsWfx/SnnZSbbXiAvGnnerZjp31jQIYjtNohaGpaRb" +
        "ue2NdKLOsMM9Bp9l2MHcfCJtdudmtGZb7d5VjGlfuLTboNO1krl3Ikv27BCDETu89dVMolFrlV86qKTPRM9J5OAnVmtl2qFY3a7K" +
        "7Qu1VnagoOvAmXagIEcfTKy1YYdq965srt5KxK1AQffBZzFiWno4kIIgHoMPA5Ew7dbd524mrpXM2asUtFbC8AnTxxhjWrqZeNtK" +
        "LRf/rIzItEOMOCOmPTfXzmT6kBdWM0ZeJq6Ul8t/WsMKcsNkmjGt3Ez8Yw2tCCKC+LH3esnWl6x1109OT7VHdmzl/h70Iy8sI8r5" +
        "i+GOfmFzfzM4shuU4UDKx4SDKh/7q6P9bFJExNrPJfp4YY/bn5Zjb+EnhUdxAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAg" +
        "AgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAg" +
        "AgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAI" +
        "IgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAIIgAAgggAgCACACCIAAAI" +
        "IgAAgggAgCACACCIAAAIIgAAgggAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACA" +
        "IAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACAIAIAIIgAAAgiAACCCACA" +
        "IAIAIIgAAAgiAAAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAA" +
        "CCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgAgiAAACCIAAIIIAIAgAgB0EP8fGXOZ181p/MsAAAAASUVORK5CYII="
)
val iconMaster = javax.imageio.ImageIO.read(java.io.ByteArrayInputStream(iconPngBytes))
// v1.7.2: adaptive icon safe zone. Background is solid warm cream; the full
// composition lives in the foreground scaled to 66% and centered, so launcher
// masks (circle/squircle) never crop the eave/node artwork.
val iconBg = java.awt.Color(250, 243, 230)
fun writeIconPng(file: File, size: Int, scale: Double, fillBg: Boolean) {
    file.parentFile.mkdirs()
    val img = java.awt.image.BufferedImage(size, size, java.awt.image.BufferedImage.TYPE_INT_ARGB)
    val g = img.createGraphics()
    g.setRenderingHint(java.awt.RenderingHints.KEY_INTERPOLATION, java.awt.RenderingHints.VALUE_INTERPOLATION_BILINEAR)
    if (fillBg) { g.color = iconBg; g.fillRect(0, 0, size, size) }
    val inner = (size * scale).toInt()
    val off = (size - inner) / 2
    g.drawImage(iconMaster, off, off, inner, inner, null)
    g.dispose()
    javax.imageio.ImageIO.write(img, "png", file)
}
fun writeSolidPng(file: File, size: Int) {
    file.parentFile.mkdirs()
    val img = java.awt.image.BufferedImage(size, size, java.awt.image.BufferedImage.TYPE_INT_ARGB)
    val g = img.createGraphics()
    g.color = iconBg; g.fillRect(0, 0, size, size); g.dispose()
    javax.imageio.ImageIO.write(img, "png", file)
}
val resDir = File(rootDir, "app/src/main/res")
listOf("mdpi" to 48, "hdpi" to 72, "xhdpi" to 96, "xxhdpi" to 144, "xxxhdpi" to 192).forEach { (density, size) ->
    writeIconPng(File(resDir, "mipmap-$density/ic_launcher.png"), size, 0.82, true)
    writeIconPng(File(resDir, "mipmap-$density/ic_launcher_round.png"), size, 0.72, true)
}
listOf("mdpi" to 108, "hdpi" to 162, "xhdpi" to 216, "xxhdpi" to 324, "xxxhdpi" to 432).forEach { (density, size) ->
    writeSolidPng(File(resDir, "mipmap-$density/ic_launcher_background.png"), size)
    writeIconPng(File(resDir, "mipmap-$density/ic_launcher_foreground.png"), size, 0.66, false)
}
val adaptiveDir = File(resDir, "mipmap-anydpi-v26")
adaptiveDir.mkdirs()
val adaptiveXml = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
"""
File(adaptiveDir, "ic_launcher.xml").writeText(adaptiveXml)
File(adaptiveDir, "ic_launcher_round.xml").writeText(adaptiveXml)
