plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseStore = providers.environmentVariable("MEDICO_RELEASE_STORE").orNull
val releasePassword = providers.environmentVariable("MEDICO_RELEASE_PASSWORD").orNull

android {
    namespace = "com.medico.medico"

    compileSdk {
        version = release(37) {
            minorApiLevel = 0
        }
    }

    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.medico.medico"

        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("medicoRelease") {
            if (!releaseStore.isNullOrBlank() && !releasePassword.isNullOrBlank()) {
                storeFile = file(releaseStore)
                storePassword = releasePassword
                keyAlias = "medico"
                keyPassword = releasePassword
                storeType = "PKCS12"
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("medicoRelease")
        }
    }
}

tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        check(!releaseStore.isNullOrBlank() && !releasePassword.isNullOrBlank()) {
            "Run tool/build_release.ps1 to configure private Android signing."
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget =
            org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
