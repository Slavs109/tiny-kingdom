plugins { id("com.android.application") version "8.7.3" }
val buildCode = System.getenv("VERSION_CODE")?.toIntOrNull() ?: 1
android {
 namespace = "com.slavs109.tinykingdom"
 compileSdk = 35
 defaultConfig { applicationId = "com.slavs109.tinykingdom"; minSdk = 24; targetSdk = 35; versionCode = buildCode; versionName = "3.0.$buildCode" }
 buildTypes {
    getByName("release") {
        isMinifyEnabled = true
        proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        // Pull-request artifacts are test builds only. Main releases must pass
        // the shared workflow's stable signing and certificate gates.
        if (System.getenv("GITHUB_EVENT_NAME") == "pull_request") {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
 }
 androidResources { noCompress += listOf("ogg", "webp") }
 testOptions { unitTests.all { it.workingDir = projectDir } }
 lint { warningsAsErrors = false; abortOnError = true }
 compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
dependencies { testImplementation("junit:junit:4.13.2") }
tasks.register<Sync>("packageVersionedApk") {
    dependsOn("assembleRelease")
    from(layout.buildDirectory.dir("outputs/apk/release")) {
        include("*.apk")
        rename { "TinyKingdom-3.0.$buildCode.apk" }
    }
    into(layout.buildDirectory.dir("distributions"))
}
