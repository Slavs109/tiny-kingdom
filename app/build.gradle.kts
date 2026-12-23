plugins { id("com.android.application") version "8.7.3" }
val buildCode = System.getenv("VERSION_CODE")?.toIntOrNull() ?: 1
android {
 namespace = "com.slavs109.tinykingdom"
 compileSdk = 35
 defaultConfig { applicationId = "com.slavs109.tinykingdom"; minSdk = 24; targetSdk = 35; versionCode = buildCode; versionName = "1.0.$buildCode" }
 buildTypes {
    getByName("release") {
        // Pull-request artifacts are test builds only. Main releases must pass
        // the shared workflow's stable signing and certificate gates.
        if (System.getenv("GITHUB_EVENT_NAME") == "pull_request") {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
 }
 compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
dependencies { testImplementation("junit:junit:4.13.2") }
tasks.register<Sync>("packageVersionedApk") {
    dependsOn("assembleRelease")
    from(layout.buildDirectory.dir("outputs/apk/release")) {
        include("*.apk")
        rename { "TinyKingdom-1.0.$buildCode.apk" }
    }
    into(layout.buildDirectory.dir("distributions"))
}

// The reusable APK pipeline requires a Gradle task. The only product this
// task stages is Godot's export, with no dependency on assembleRelease.
tasks.register<Exec>("exportGodot") {
    workingDir(rootProject.projectDir)
    environment("G", System.getenv("RUNNER_TEMP") + "/tiny-engine/godot")
    commandLine("bash", "tools/export.sh")
}

tasks.register<Exec>("emulatorGodot") {
    workingDir(rootProject.projectDir)
    environment("G", System.getenv("RUNNER_TEMP") + "/tiny-engine/godot")
    commandLine("bash", "tools/test-apk.sh")
}
