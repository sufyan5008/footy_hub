import java.util.Properties
import java.io.FileInputStream

// 1. Load the key.properties file securely
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.football_updates_leagues.football_updates"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.football_updates_leagues.football_updates"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = 4          // Increment this by 1 for every update
        versionName = "1.0.3"

        multiDexEnabled = true // 🔹 Add this line
    }

    // 2. Configure the Release Signature
    // 2. Configure the Release Signature safely
    signingConfigs {
        create("release") {
            // We use .toString() instead of 'as String' to prevent the null-cast crash
            keyAlias = keystoreProperties["keyAlias"]?.toString()
            keyPassword = keystoreProperties["keyPassword"]?.toString()
            storePassword = keystoreProperties["storePassword"]?.toString()

            val stFile = keystoreProperties["storeFile"]?.toString()
            if (stFile != null) {
                storeFile = file(stFile)
            }
        }
    }
    buildTypes {
        release {
            // 3. Apply the 'release' signing config instead of 'debug'
            signingConfig = signingConfigs.getByName("release")

            // Pro-tip: shrink the app size to make it faster to download
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}


dependencies {
    // Standard Flutter/Android dependency
    implementation("androidx.multidex:multidex:2.0.1")

    // Fix for the "Unable to obtain a JavascriptEngine" AdMob error
    implementation("androidx.javascriptengine:javascriptengine:1.0.0-beta01")

    // Optional: Ensures Google Play Services is up to date for Ads
    implementation("com.google.android.gms:play-services-ads:23.0.0")
}