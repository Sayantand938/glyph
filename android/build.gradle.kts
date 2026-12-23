import com.android.build.gradle.BaseExtension

plugins {
    // Brings AGP onto the root build classpath (version pinned in
    // settings.gradle.kts) without applying it to the root project —
    // needed for the compileSdk override below.
    id("com.android.application") apply false
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Force every module — including plugin libraries — onto the app's
// compileSdk. super_native_extensions 0.9.1 (latest, via super_clipboard)
// hardcodes compileSdk 31, which fails AGP's AAR metadata check against
// current dependencies (device_info_plus requires 34+). Must match
// flutter.compileSdkVersion (36 for Flutter 3.50.x); bump together when
// upgrading Flutter. Registered BEFORE the evaluationDependsOn block
// below: afterEvaluate callbacks must be attached before any subproject
// is force-evaluated.
subprojects {
    afterEvaluate {
        extensions.findByName("android")?.let { ext ->
            if (ext is BaseExtension) {
                ext.compileSdkVersion(36)
            }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
