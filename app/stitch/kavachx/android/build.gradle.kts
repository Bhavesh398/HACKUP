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
rootProject.ext["compileSdkVersion"] = 34
rootProject.ext["minSdkVersion"] = 23
rootProject.ext["targetSdkVersion"] = 34

subprojects {
    configurations.all {
        resolutionStrategy.eachDependency {
            if (requested.group == "androidx.work" && requested.name.startsWith("work-runtime")) {
                useVersion("2.9.1")
            }
        }
    }
    afterEvaluate {
        val project = this
        if (project.hasProperty("android")) {
            val android = project.property("android") as com.android.build.gradle.BaseExtension
            android.compileSdkVersion(34)
            android.defaultConfig {
                minSdk = 24
                targetSdk = 34
            }
            // Fix for 'Namespace not specified' in older plugins
            if (android is com.android.build.gradle.LibraryExtension) {
                if (android.namespace == null) {
                    android.namespace = "com.kavachx.shim.${project.name.replace(":", "_")}"
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
