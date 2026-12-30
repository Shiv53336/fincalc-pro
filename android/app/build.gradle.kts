plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The app made for trying on a phone, see .github/workflows/build-apk.yml. It has
// its own id, so that it installs beside the real app.
val testApp = System.getenv("TEST_APP") == "yes"
val keystorePath: String? = System.getenv("KEYSTORE_PATH")?.takeIf { it.isNotBlank() }

android {
    namespace = "com.fincalcpro.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.fincalcpro.app"
        if (testApp) applicationIdSuffix = ".test"
        manifestPlaceholders["appLabel"] = if (testApp) "FinCalc Test" else "FinCalc Pro"
        minSdk = flutter.minSdkVersion
        // Google Play takes only apps made for Android 16 (level 36) or newer.
        targetSdk = flutter.targetSdkVersion
        // Both come from "version" in pubspec.yaml. Raise the number after the
        // plus for every upload to Google Play.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = System.getenv("KEY_ALIAS")
            keyPassword = System.getenv("KEY_PASSWORD")
            storeFile = keystorePath?.let { file(it) }
            storePassword = System.getenv("STORE_PASSWORD")
        }
    }

    buildTypes {
        release {
            // Without a key of its own it is signed for testing only, which
            // Google Play doesn't accept.
            signingConfig = signingConfigs.getByName(if (keystorePath == null) "debug" else "release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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
