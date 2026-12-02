plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.gymflow.gymflow_white_label"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Retain the package used by the original Android build.
        applicationId = "com.gymflow.gymflow_white_label"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        missingDimensionStrategy("billingclient", "bc8")
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val storePath = providers.environmentVariable("GYMFLOW_UPLOAD_STORE").orNull
    signingConfigs {
        if (storePath != null) {
            create("upload") {
                storeFile = file(storePath)
                storePassword = providers.environmentVariable("GYMFLOW_STORE_PASSWORD").get()
                keyAlias = providers.environmentVariable("GYMFLOW_KEY_ALIAS").get()
                keyPassword = providers.environmentVariable("GYMFLOW_KEY_PASSWORD").get()
            }
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("upload")
        }
    }
}

flutter {
    source = "../.."
}

gradle.taskGraph.whenReady {
    if (allTasks.any { it.project == project && it.name in listOf("bundleRelease", "assembleRelease") }) {
        require(!System.getenv("GYMFLOW_UPLOAD_STORE").isNullOrBlank()) { "Configure the GymFlow upload key for release builds." }
    }
}
