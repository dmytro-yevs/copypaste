plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeystorePath = providers.environmentVariable("ANDROID_KEYSTORE_PATH").orNull
val releaseKeystorePassword =
    providers.environmentVariable("ANDROID_KEYSTORE_PASSWORD").orNull
val releaseKeyAlias = providers.environmentVariable("ANDROID_KEY_ALIAS").orNull
val releaseKeyPassword = providers.environmentVariable("ANDROID_KEY_PASSWORD").orNull
val releaseSigningConfigured = listOf(
    releaseKeystorePath,
    releaseKeystorePassword,
    releaseKeyAlias,
    releaseKeyPassword,
).all { !it.isNullOrBlank() }

// Robolectric needs one Android framework jar per @Config(sdk = ...) level and
// otherwise downloads it from Maven Central while the tests run. Gradle resolves
// and caches them instead, and the tests read them offline. A test on a new level
// fails naming the missing jar: DefaultSdkProvider in the Robolectric release used
// below lists each level's version and preinstrumentation (-i) suffix.
val robolectricSdkVersions = mapOf(
    24 to "7.0.0_r1-robolectric-r1-i7",
    26 to "8.0.0_r4-robolectric-r1-i7",
    32 to "12.1-robolectric-8229987-i7",
    36 to "16-robolectric-13921718-i7",
)
// One configuration per level: within one, conflict resolution keeps only the newest.
val robolectricSdks = robolectricSdkVersions.map { (level, version) ->
    configurations.create("robolectricSdk$level") {
        isCanBeConsumed = false
        isTransitive = false
        dependencies.add(project.dependencies.create("org.robolectric:android-all-instrumented:$version"))
    }
}
val robolectricSdkDirectory = layout.buildDirectory.dir("robolectric-sdk")
val prepareRobolectricSdks = tasks.register<Sync>("prepareRobolectricSdks") {
    from(robolectricSdks)
    into(robolectricSdkDirectory)
}

android {
    // AGP packages the universal APK and ABI APKs from one Flutter compilation.
    // The universal output retains x86_64 for existing updater compatibility.
    if (providers.gradleProperty("split-per-abi").orNull == "true") {
        splits.abi.isUniversalApk = true
        // Universal split output also includes transitive dependency ABIs.
        // Flutter has no x86 engine; preserve the existing three-ABI contract.
        packaging.jniLibs.excludes.add("**/x86/**")
    }
    namespace = "com.copypaste.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.copypaste.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // gradle.properties keeps the same version code for universal and split APKs.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Flutter configures ABI filters from --target-platform and --split-per-abi.
    }

    signingConfigs {
        if (releaseSigningConfigured) {
            create("release") {
                storeFile = file(releaseKeystorePath!!)
                storePassword = releaseKeystorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.findByName("release")
        }
    }

    externalNativeBuild {
        cmake {
            version = "3.22.1"
            path = file("src/main/cpp/CMakeLists.txt")
        }
    }

    buildFeatures {
        aidl = true
        buildConfig = true
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
        unitTests.all {
            // Robolectric's Android 16 runtime accesses OpenJDK file descriptors.
            it.jvmArgs("--add-opens=java.base/jdk.internal.access=ALL-UNNAMED")
            it.inputs.files(prepareRobolectricSdks)
                .withPropertyName("robolectricSdks")
                .withPathSensitivity(PathSensitivity.NAME_ONLY)
            it.systemProperty("robolectric.offline", "true")
            it.systemProperty("robolectric.dependency.dir", robolectricSdkDirectory.get().asFile.absolutePath)
        }
    }

}

val requireReleaseSigning by tasks.registering {
    doLast {
        check(releaseSigningConfigured) {
            "Release signing requires ANDROID_KEYSTORE_PATH, " +
                "ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, and ANDROID_KEY_PASSWORD."
        }
        check(file(releaseKeystorePath!!).isFile) {
            "ANDROID_KEYSTORE_PATH does not name a release keystore."
        }
    }
}

tasks.configureEach {
    if (name == "assembleRelease" || name == "bundleRelease") {
        dependsOn(requireReleaseSigning)
    }
    if (name.startsWith("package") && name.endsWith("UnitTestForUnitTest")) {
        // Host tests package Flutter assets as Android resources.
        val variant = name.removePrefix("package").removeSuffix("UnitTestForUnitTest")
        dependsOn("copyFlutterAssets$variant")
    }
}

java {
    toolchain {
        languageVersion = JavaLanguageVersion.of(25)
    }
}

dependencies {
    implementation("com.jakewharton:process-phoenix:3.0.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("com.google.android.gms:play-services-code-scanner:16.1.0")
    // SMS User Consent: one-tap SMS codes without SMS permissions.
    implementation("com.google.android.gms:play-services-auth-api-phone:18.3.1")
    implementation("dev.rikka.shizuku:api:13.1.5")
    implementation("dev.rikka.shizuku:provider:13.1.5")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.17")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
