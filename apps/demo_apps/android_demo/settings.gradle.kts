pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "DevLensAndroidDemo"
include(":app")
includeBuild("../../sdks/android") {
    dependencySubstitution {
        substitute(module("com.devlens:devlens-android")).using(project(":devlens-android"))
    }
}
