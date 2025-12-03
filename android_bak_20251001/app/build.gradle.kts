// android/app/build.gradle.kts  (MÓDULO app)
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.orionflutter"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.example.orionflutter"

        // ✅ Kotlin DSL usa estas propiedades (no uses minSdkVersion/targetSdkVersion)
        minSdkVersion flutter.minSdkVersion
        targetSdk = 35

        versionCode = 1
        versionName = "1.0"
    }

    // Requerido por flutter_local_notifications: Java 17 + desugaring
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false
            // isShrinkResources = false  // por si en algún sitio lo activaste
        }
        debug {
            isMinifyEnabled = false
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Desugaring obligatorio para flutter_local_notifications
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
    implementation("org.jetbrains.kotlin:kotlin-stdlib")
}
