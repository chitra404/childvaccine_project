allprojects {
    repositories {
        google()
        mavenCentral()
    }
    // Bug fix: file_picker + flutter_plugin_android_lifecycle are compiled
    // against android-34 but require 36+. This gradle hook forces them to
    // use 36 at configuration time.
    plugins.withId("com.android.library") {
        extensions.configure<com.android.build.gradle.LibraryExtension> {
            if (project.name == "file_picker" || project.name == "flutter_plugin_android_lifecycle") {
                compileSdk = 36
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
