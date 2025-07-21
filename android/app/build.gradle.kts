plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.sample1"  // Use your app's actual package
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }
    defaultConfig {
        applicationId = "com.example.sample1" 
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// Automatically add a namespace to any plugin or library module that lacks one
subprojects {
    afterEvaluate {
        if (plugins.hasPlugin("com.android.library")) {
            extensions.findByName("android")?.let { androidExt ->
                val namespaceProp = androidExt.javaClass.getMethod("getNamespace")
                    .invoke(androidExt) as? String
                if (namespaceProp.isNullOrBlank()) {
                    androidExt.javaClass.getMethod("setNamespace", String::class.java)
                        .invoke(androidExt, "com.example.${project.name}")
                }
            }
        }
    }
}
