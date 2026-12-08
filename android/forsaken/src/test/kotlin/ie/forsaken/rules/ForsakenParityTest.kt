package ie.forsaken.rules

import ie.chronicles.core.*
import kotlinx.serialization.json.*
import org.junit.Assert.*
import org.junit.Test

class ForsakenParityTest {
    private val catalog = ForsakenCatalog.bundled

    @Test fun hurtLockerIncludesSharedCombatReferenceAndStyleDetails() {
        val kinds = listOf(CatalogKind.merits, CatalogKind.conditions, CatalogKind.tilts, CatalogKind.weapons,
            CatalogKind.weaponTags, CatalogKind.armor, CatalogKind.equipment)
        for (kind in kinds) assertTrue(kind.name, catalog.all(kind).any { it.source.book == "hurt-locker" })
        val shotgun = catalog.entry(CatalogKind.weapons, "shotgun")!!
        assertEquals("9-again", shotgun.array("tags").single().jsonObject.getValue("id").jsonPrimitive.content)
        for (weapon in catalog.all(CatalogKind.weapons)) for (tag in weapon.array("tags"))
            assertNotNull(catalog.entry(CatalogKind.weaponTags, tag.jsonObject.getValue("id").jsonPrimitive.content))
        assertTrue(catalogDetails(catalog.entry(CatalogKind.merits, "iron-chin")!!, catalog)
            .any { it.title == "Style Tag(s)" && "Striking" in it.text })
        val style = catalog.entry(CatalogKind.merits, "grappling-hurt-locker")!!
        val names = style.array("styleManeuvers").map { it.jsonObject.getValue("name").jsonPrimitive.content }
        val details = catalogDetails(style, catalog)
        assertTrue(names.all { name -> details.any { it.title == name } })
        assertTrue(catalog.sourceFiles.indexOf("hurt-locker.json") > catalog.sourceFiles.indexOf("dark-eras-companion.json"))
    }

    @Test fun mortalOnlyMeritsWarnFirstAndOrdinaryPlayCanStillAddThem() {
        val rules = ForsakenRules(ForsakenState())
        for (id in listOf("telekinesis", "mind-control", "damn-lucky", "psychic-vampirism")) {
            val entry = catalog.entry(CatalogKind.merits, id)!!
            assertEquals("Only for mortals", rules.meritUnavailableReason(entry))
            assertEquals(PrerequisiteCheck("Only for mortals", false, true), rules.prerequisiteChecks(entry).first())
            assertTrue(rules.prerequisiteChecks(entry).prerequisiteWarning().startsWith("Only for mortals"))
            val edited = ForsakenEdits().change(ForsakenCodec().character()) { it.copy(merits = listOf(Merit(TraitSource(catalog = id)))) }
            assertEquals(id, edited.state.merits.single().source.catalog)
        }
        assertEquals("Only for humans", rules.prerequisiteChecks(catalog.entry(CatalogKind.merits, "apocalypsis-fidei")!!).first().description)
        assertNull(rules.meritUnavailableReason(catalog.entry(CatalogKind.merits, "air-of-menace")!!))
    }

    @Test fun unofficialNamesStayCustomAcrossImportWhileExplicitChoicesRetainTheirRules() {
        val text = """{"format":"forsaken-catalog","version":1,"book":{"id":"fan","name":"Fan","official":false},"tribes":[{"id":"fan-tribe","name":"The Night Wolves","summary":"Test tribe","source":{"book":"fan"},"kind":"pure","renown":"glory"}],"merits":[{"id":"fan-merit","name":"Night Eyes","summary":"Test merit","source":{"book":"fan"},"ratings":[1]}]}"""
        val c = ForsakenCatalog.fromFiles(mapOf("fan.json" to text))
        assertEquals(TraitSource(custom = "Night Wolves"), c.index(CatalogKind.tribes).source("Night Wolves"))
        val codec = ForsakenCodec(c)
        val typed = codec.character(ForsakenState(tribe = TraitSource(custom = "Night Wolves"),
            merits = listOf(Merit(TraitSource(custom = "Night Eyes"))), showsUnofficialContent = true))
        val opened = codec.decode(codec.encode(typed))
        assertEquals(typed.state.tribe, opened.state.tribe)
        assertEquals(typed.state.merits.single().source, opened.state.merits.single().source)
        assertFalse(ForsakenRules(opened.state, c).isPure)
        val picked = codec.character(typed.state.copy(tribe = TraitSource(catalog = "fan-tribe"), showsUnofficialContent = false))
        assertTrue(ForsakenRules(codec.decode(codec.encode(picked)).state, c).isPure)
        assertTrue(c.visible(CatalogKind.tribes, false).isEmpty())
    }
}
