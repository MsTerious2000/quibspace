import org.gradle.api.tasks.compile.JavaCompile

allprojects {
    repositories {
        google()
        mavenCentral()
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

// Disable Android Lint's release "vital" tasks. Lint can crash during
// `lintVitalAnalyzeRelease` on plugin sources (e.g. image_picker_android's
// ExifDataCopier.java with NoSuchMethodError: java.util.List.removeLast()),
// which breaks `flutter build/run --release`. This is a lint tooling bug,
// not a problem in the app.
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}

// Upgrade third-party Android plugin subprojects still targeting Java 8 to Java 17
// so JDK 21+/25 does not emit obsolete source/target 8 warnings.
subprojects {
    tasks.withType<JavaCompile>().configureEach {
        sourceCompatibility = JavaVersion.VERSION_17.toString()
        targetCompatibility = JavaVersion.VERSION_17.toString()
        options.compilerArgs.add("-Xlint:-options")
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
