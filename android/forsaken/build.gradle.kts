plugins {
    `java-library`
    kotlin("jvm")
    kotlin("plugin.serialization")
}
java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}
kotlin.compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
dependencies {
    api(project(":core"))
    api("org.jetbrains.kotlinx:kotlinx-serialization-json:1.9.0")
    testImplementation("junit:junit:4.13.2")
}

// Read the submitted catalogs and fixtures in place. This is not contract enrollment.
val catalogs = fileTree("../../ForsakenCharacterSheet/Catalogs") { include("*.json") }
val sharedBooks = listOf("cofd-core", "hurt-locker").map { file("../../RequiemCharacterSheet/Catalogs/$it.json") }
tasks.processResources {
    from(catalogs) { into("forsaken-catalogs") }
    from(sharedBooks) { into("forsaken-catalogs") }
    doLast {
        destinationDir.resolve("forsaken-catalogs/index.txt").writeText(
            (catalogs.files + sharedBooks).map { it.name }.sorted().joinToString("\n"))
    }
}
sourceSets.test {
    resources.srcDir("../../shared/fixtures/forsaken")
}
tasks.test {
    providers.gradleProperty("forsakenContractPlan").orNull?.let { systemProperty("forsakenContractPlan", it) }
    providers.gradleProperty("forsakenExchangeDir").orNull?.let {
        systemProperty("forsakenExchangeDir", it)
        outputs.upToDateWhen { false }
        outputs.doNotCacheIf("exchanges files with Swift") { true }
    }
    systemProperty("forsakenCatalogDir", file("../../ForsakenCharacterSheet/Catalogs").absolutePath)
    systemProperty("forsakenSwiftCatalog", file("../../ForsakenCharacterSheet/Models/ForsakenCatalog.swift").absolutePath)
    systemProperty("headingsDir", file("../../shared/forsaken-headings").absolutePath)
}
