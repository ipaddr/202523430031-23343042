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

// Bungkam warning "source/target value 8 is obsolete" yang berasal dari
// plugin pihak ketiga (mis. google_mlkit_commons) yang masih di-compile
// dengan Java 8 - kita tidak bisa mengubah kode plugin, dan ini hanya
// peringatan (bukan error). Modul aplikasi sendiri sudah pakai Java 17.
subprojects {
    tasks.withType<JavaCompile>().configureEach {
        options.compilerArgs.add("-Xlint:-options")
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
