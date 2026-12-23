plugins { id("com.android.application") version "8.7.3" }
android {
 namespace = "com.slavs109.tinykingdom"
 compileSdk = 35
 defaultConfig { applicationId = "com.slavs109.tinykingdom"; minSdk = 24; targetSdk = 35; versionCode = System.getenv("VERSION_CODE")?.toIntOrNull() ?: 1; versionName = "1.0" }
 compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
dependencies { testImplementation("junit:junit:4.13.2") }