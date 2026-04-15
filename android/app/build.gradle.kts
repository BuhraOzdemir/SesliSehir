

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") // Google services pluginini buraya ekledim
}
import java.util.Properties
// local.properties dosyasını oku
val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localPropertiesFile.inputStream().use { stream ->
        localProperties.load(stream)
    }
}

// Flutter versiyon bilgilerini al
val flutterVersionCode = localProperties.getProperty("flutter.versionCode")?.toIntOrNull() ?: 1
val flutterVersionName = localProperties.getProperty("flutter.versionName") ?: "1.0"

android {
    namespace = "com.example.sesli_sehir"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.example.sesli_sehir"
        minSdk = 23
        targetSdk = 35
        versionCode = flutterVersionCode
        versionName = flutterVersionName
    }

    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            isShrinkResources = false    
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation ("androidx.core:core-ktx:1.10.1") // Sürüm farklı olabilir, önemli olan var olması
    implementation ("androidx.appcompat:appcompat:1.6.1") // Bu da genellikle gereklidir.
    implementation("org.jetbrains.kotlin:kotlin-stdlib:1.8.20")
    implementation("com.google.android.material:material:1.9.0")
    implementation(kotlin("stdlib", "1.7.10"))
}


