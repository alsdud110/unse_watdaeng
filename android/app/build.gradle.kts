import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 출시용 서명 정보 (android/key.properties). 이 파일과 키 파일(.jks)은 저장소에 올리지 않는다
// (android/.gitignore 에 key.properties, *.jks 가 들어 있다).
// 파일이 없으면 출시 빌드도 디버그 키로 서명한다 (스토어에는 올릴 수 없지만 `flutter run --release` 는 된다).
val keyProperties = Properties()
val keyPropertiesFile = rootProject.file("key.properties")
if (keyPropertiesFile.exists()) keyProperties.load(FileInputStream(keyPropertiesFile))

android {
    namespace = "com.unsewatdaeng.app"
    compileSdk = 37 // 알림 플러그인이 쓰는 androidx.core 가 37 을 요구
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications 의 예약 알림에 필요
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.unsewatdaeng.app"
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

    lint {
        // AGP 9.3 의 lint 가 Java 17 에서 webview_flutter(광고 패키지가 씀)를 읽다가 죽는다(List.removeLast).
        // Java 21 이상으로 빌드하게 되면 지운다.
        checkReleaseBuilds = false
    }

    signingConfigs {
        if (keyPropertiesFile.exists()) {
            create("release") {
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keyPropertiesFile.exists()) "release" else "debug")
            // AdMob 이 끌고 오는 WorkManager·알림 플러그인 클래스를 R8 이 지우지 않게(없으면 시작하자마자 죽음)
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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
}

flutter {
    source = "../.."
}
