import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Flutter forwards --dart-define values as Base64 key=value entries.
val adKeys = listOf("ADMOB_APP_ID", "ADMOB_BANNER_ID", "ADMOB_REWARDED_ID")
val adDefines = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(',').filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    .filter { it.substringBefore('=') in adKeys }
    .associate { it.substringBefore('=') to it.substringAfter('=') }
val demoAppId = "ca-app-pub-3940256099942544~3347511713"
val releaseAppId = adDefines["ADMOB_APP_ID"] ?: demoAppId
if (adDefines.isNotEmpty()) {
    val publisher = releaseAppId.substringBefore('~')
    val unit = Regex("$publisher/[0-9]{10}")
    require(releaseAppId.matches(Regex("ca-app-pub-[0-9]{16}~[0-9]{10}")) &&
        adKeys.drop(1).all { adDefines[it].orEmpty().matches(unit) } &&
        adDefines["ADMOB_BANNER_ID"] != adDefines["ADMOB_REWARDED_ID"]) {
        "Set ADMOB_APP_ID, ADMOB_BANNER_ID and ADMOB_REWARDED_ID together for the same publisher."
    }
}

android {
    namespace = "com.nanogram3d.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.nanogram3d.nano2"
        manifestPlaceholders["admobApplicationId"] = demoAppId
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

    val keystoreProperties = Properties()
    val keystorePropertiesFile = rootProject.file("key.properties")
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
    }

    val envStoreFile = System.getenv("ANDROID_KEYSTORE_PATH")
    val envStorePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
    val envKeyAlias = System.getenv("ANDROID_KEY_ALIAS")
    val envKeyPassword = System.getenv("ANDROID_KEY_PASSWORD")

    val hasKeyProperties = keystorePropertiesFile.exists() &&
        !keystoreProperties.getProperty("storeFile").isNullOrBlank() &&
        !keystoreProperties.getProperty("storePassword").isNullOrBlank() &&
        !keystoreProperties.getProperty("keyAlias").isNullOrBlank() &&
        !keystoreProperties.getProperty("keyPassword").isNullOrBlank()

    val hasEnvSigning = !envStoreFile.isNullOrBlank() &&
        !envStorePassword.isNullOrBlank() &&
        !envKeyAlias.isNullOrBlank() &&
        !envKeyPassword.isNullOrBlank()

    signingConfigs {
        if (hasKeyProperties || hasEnvSigning) {
            create("release") {
                if (hasKeyProperties) {
                    storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                    storePassword = keystoreProperties.getProperty("storePassword")
                    keyAlias = keystoreProperties.getProperty("keyAlias")
                    keyPassword = keystoreProperties.getProperty("keyPassword")
                } else {
                    storeFile = file(envStoreFile!!)
                    storePassword = envStorePassword
                    keyAlias = envKeyAlias
                    keyPassword = envKeyPassword
                }
            }
        }
    }

    buildTypes {
        release {
            manifestPlaceholders["admobApplicationId"] = releaseAppId
            // Release AABs must never be signed with debug keys.
            if (hasKeyProperties || hasEnvSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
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

dependencies {
    implementation("com.android.billingclient:billing:8.3.0")
}
