plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.childvaccine_project"
    // Bug fix: file_picker 8.x pulls in flutter_plugin_android_lifecycle,
    // which requires compileSdk 36+. flutter.compileSdkVersion (the
    // Flutter SDK's own bundled default) was still resolving to 34 on
    // this machine's Flutter install, causing "compiled against
    // android-34" build failures - overriding it explicitly here fixes
    // that regardless of what the Flutter SDK's own default is.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (and some other plugins)
        // - lets modern Java 8+ APIs work on older Android versions too.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.childvaccine_project"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
    // The actual library that isCoreLibraryDesugaringEnabled needs at
    // build time - without this line, the flag above alone isn't enough.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
