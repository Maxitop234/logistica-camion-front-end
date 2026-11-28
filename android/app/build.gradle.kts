import java.util.Properties

// Firma release: android/key.properties (fuera de git) solo indica, en
// propiedadesFirma, dónde están las propiedades guardadas fuera del repositorio
// (storeFile, storePassword, keyAlias y keyPassword). Sin ellas el release no se
// compila: nunca se firma con la clave debug.
fun leerPropiedades(archivo: File): Properties? =
    if (archivo.isFile) Properties().apply { archivo.inputStream().use { load(it) } } else null

val firma: Properties? =
    leerPropiedades(rootProject.file("key.properties"))
        ?.getProperty("propiedadesFirma")
        ?.let { leerPropiedades(File(it)) }
        ?.takeIf { p ->
            listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
                .all { !p.getProperty(it).isNullOrBlank() } &&
                File(p.getProperty("storeFile")).isFile
        }

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "cl.ecoruta.temuco"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "cl.ecoruta.temuco"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (firma != null) {
            create("release") {
                storeFile = File(firma.getProperty("storeFile"))
                storePassword = firma.getProperty("storePassword")
                keyAlias = firma.getProperty("keyAlias")
                keyPassword = firma.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

// El APK release es solo para ARM: sin esto algunos plugins dejan librerías
// x86_64 sueltas y un equipo x86 instalaría una app sin el motor.
androidComponents {
    onVariants(selector().withBuildType("release")) { variante ->
        variante.packaging.jniLibs.excludes.add("**/x86_64/*.so")
    }
}

// Solo el release exige la firma; las compilaciones debug no la necesitan.
if (firma == null) {
    tasks.matching { it.name == "preReleaseBuild" }.configureEach {
        doFirst {
            throw GradleException(
                "Falta la firma release: crea android/key.properties con " +
                    "propiedadesFirma=<ruta al key.properties externo> y verifica que ese " +
                    "archivo y su keystore existan (ver android/key.properties.example).",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
