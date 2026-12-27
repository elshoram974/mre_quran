import groovy.json.JsonSlurper
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // Uploads the R8 mapping of release builds, so native stack traces in
    // Crashlytics read as code.
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The Maps keys of this machine or of CI (docs/GOOGLE_MAPS_SETUP.md). The file
// is not in git; a build without it draws no Google map.
val mapsConfigFile = rootProject.file("../assets/config/google_maps.local.json")
val mapsApiKey: String =
    if (mapsConfigFile.exists()) {
        (JsonSlurper().parse(mapsConfigFile) as Map<*, *>)["androidApiKey"] as? String ?: ""
    } else {
        ""
    }

// The upload key, kept outside git: android/key.properties names the keystore
// and its passwords. Without the file a release build is signed with the debug
// key, so it still builds, and no store takes it.
val keyProperties = Properties().apply {
    val propertiesFile = rootProject.file("key.properties")
    if (propertiesFile.exists()) {
        propertiesFile.inputStream().use(::load)
    }
}

android {
    namespace = "net.mrecode.mre_quran"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Needed by flutter_local_notifications for scheduled reminders.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "net.mrecode.mre_quran"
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
        manifestPlaceholders["ANDROID_MAPS_API_KEY"] = mapsApiKey
        manifestPlaceholders["HUAWEI_APP_ID"] =
            providers.gradleProperty("huaweiAppId").orNull.orEmpty()
    }

    signingConfigs {
        if (!keyProperties.isEmpty) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // The launch screen: animated on Android 12+, held until the app is ready.
    implementation("androidx.core:core-splashscreen:1.0.1")
    // PushMessagingService and FcmPushTransport, at the Firebase version of
    // the Flutter plugins.
    implementation(platform("com.google.firebase:firebase-bom:${rootProject.project(":firebase_core").properties["FirebaseSDKVersion"]}"))
    implementation("com.google.firebase:firebase-messaging")
    // Whether Google's services work here (FcmPushTransport).
    implementation("com.google.android.gms:play-services-base:18.9.0")
    // Push messages on phones without Google's services (D-222). Set up by the
    // app id in gradle.properties alone: no Huawei Gradle plugin, no config file.
    implementation("com.huawei.hms:push:6.13.0.302")
    // The ayah videos (AyahVideoExporter, D-271). The version is the player's
    // own (just_audio), so its ExoPlayer is not moved to another.
    implementation("androidx.media3:media3-transformer:1.4.1")
    implementation("androidx.media3:media3-effect:1.4.1")
    implementation("androidx.media3:media3-exoplayer:1.4.1")
    // The plain Kotlin rules (MissedRings) are tested on the computer.
    testImplementation("junit:junit:4.13.2")
}

flutter {
    source = "../.."
}
