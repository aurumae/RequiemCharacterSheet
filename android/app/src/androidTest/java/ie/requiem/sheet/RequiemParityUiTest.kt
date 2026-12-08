package ie.requiem.sheet

import android.graphics.Bitmap
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.StateRestorationTester
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.test.platform.app.InstrumentationRegistry
import ie.requiem.rules.*
import java.io.File
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test

/** Real catalog UI acceptance; fixed synthetic catalogs cover rule outcomes in RequiemParityTest. */
class RequiemParityUiTest {
    @get:Rule val ui = createComposeRule()
    private val catalog = Catalog.bundled()

    private fun capture(name: String) {
        ui.waitForIdle()
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val profile = InstrumentationRegistry.getArguments().getString("visualProfile") ?: "normal"
        val directory = File(instrumentation.targetContext.getExternalFilesDir(null), "parity/$profile").apply { mkdirs() }
        val bitmap = requireNotNull(instrumentation.uiAutomation.takeScreenshot())
        File(directory, "parity-$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        bitmap.recycle()
    }
    private fun sheet(matcher: SemanticsMatcher): SemanticsNodeInteraction {
        ui.onNodeWithTag("character-sheet").performScrollToNode(matcher)
        return ui.onNode(matcher)
    }
    private fun identity(id: String): SemanticsNodeInteraction {
        ui.onNodeWithTag("identity-options").performScrollToNode(hasTestTag("identity-option-$id"))
        return ui.onNodeWithTag("identity-option-$id")
    }

    @Test fun unofficialSwitchAndExactBloodlineSurviveRestorationAndHiding() {
        val codec = CharacterCodec(catalog)
        var current = CharacterSave(clan = TraitSource(catalog = "mekhet"))
        val restoration = StateRestorationTester(ui)
        restoration.setContent {
            var saved by rememberSaveable { mutableStateOf(codec.encode(current)) }
            current = codec.decode(saved)
            SheetTheme { SheetEditor(current, catalog, false, { saved = codec.encode(current.edit(it, catalog)) }, null, {}, {}) }
        }
        sheet(hasText("Unofficial Content")).assertIsOff().performClick().assertIsOn()
        capture("unofficial-switch")
        sheet(hasContentDescription("Bloodline")).performClick()
        ui.onNodeWithTag("identity-search").performTextInput("Agonistes")
        capture("identity-keyboard")
        restoration.emulateSavedInstanceStateRestore()
        ui.onNodeWithTag("identity-search").assertTextContains("Agonistes").performImeAction()
        identity("agonistes-bloodlines-the-devoted").performClick()
        ui.runOnIdle { assertEquals("agonistes-bloodlines-the-devoted", current.bloodline.catalog) }
        restoration.emulateSavedInstanceStateRestore()
        sheet(hasContentDescription("Bloodline")).performClick()
        ui.onNodeWithTag("identity-search").performTextInput("Agonistes")
        ui.onNodeWithTag("identity-search").performImeAction()
        identity("agonistes-bloodlines-the-devoted").assertIsSelected()
        capture("selected-bloodline")
        identity("agonistes").assertIsNotSelected()
        ui.onNodeWithText("Cancel").performClick()
        sheet(hasContentDescription("Bloodline details")).performClick()
        ui.onNodeWithText("Bloodlines: The Devoted, p. 95").assertExists()
        ui.onNodeWithText("Gift").assertExists()
        capture("bloodline-gift")
        ui.onNodeWithText("Done").performClick()
        sheet(hasText("Unofficial Content")).performClick().assertIsOff()
        ui.runOnIdle { assertEquals("agonistes-bloodlines-the-devoted", current.bloodline.catalog); assertFalse(current.showsUnofficialContent) }
        restoration.emulateSavedInstanceStateRestore()
        sheet(hasText("Unofficial Content")).assertIsOff()
        sheet(hasContentDescription("Bloodline")).performClick()
        ui.onNodeWithTag("identity-search").performTextInput("Agonistes")
        ui.onNodeWithTag("identity-search").performImeAction()
        ui.onNodeWithText("No matching entries").assertExists()
    }

    @Test fun necromancyAndRitualDetailsShowCastingFactsWithoutCovenantWarnings() {
        val c = CharacterSave(showsUnofficialContent = true, disciplines = listOf(Discipline(TraitSource(catalog = "necromancy"), 4)))
        var entry by mutableStateOf(catalog.entry(CatalogKind.disciplines, "necromancy")!!)
        ui.setContent { SheetTheme { key(entry.id) { EntryDetailSheet(c.bookDetail(entry, catalog, 4)) {} } } }
        ui.onNodeWithText("Learned with").assertDoesNotExist()
        ui.onNodeWithText("Casting a ritual is a breaking point at Humanity 7 or higher.").assertExists()
        capture("necromancy")
        ui.runOnIdle { entry = catalog.entry(CatalogKind.rituals, "destroy-avernian-gateway")!! }
        ui.onNodeWithText("Material focus").assertExists()
        ui.onNodeWithText("Sacrifice").assertExists()
        ui.onNodeWithText("2 Vitae").performScrollTo().assertIsDisplayed()
        capture("ritual-casting")
        ui.onAllNodesWithText("Status", substring = true).assertCountEquals(0)
    }

    @Test fun styleTagsAndEveryAlternativeManeuverAreReadable() {
        val entry = catalog.entry(CatalogKind.merits, "grappling-hurt-locker")!!
        val detail = CharacterSave().bookDetail(entry, catalog, 4)
        ui.setContent { SheetTheme { EntryDetailSheet(detail) {} } }
        ui.onNodeWithText("Style Tag").performScrollTo().assertIsDisplayed()
        capture("style-tags")
        for (block in detail.blocks) {
            ui.onNodeWithTag("entry-details").performScrollToNode(hasText(block.title))
            ui.onNodeWithText(block.title).assertIsDisplayed()
                .assert(hasStateDescription(if (block.learned) "Learned" else "Not learned"))
        }
        assertTrue(detail.blocks.groupBy { it.dots }.values.any { it.size > 1 })
        capture("alternative-maneuvers")
    }

    @Test fun beastMeritWarnsInPlayAndRequiresItsSpecificGrantInCreation() {
        var c by mutableStateOf(CharacterSave(merits = listOf(Merit(TraitSource(catalog = "eidetic-memory"), rating = 1))))
        ui.setContent { SheetTheme { EntryPicker(EntryKind.Merit, c, catalog, false, {}, {}, {}, {}) } }
        ui.onNodeWithTag("catalog-search").performTextInput("Eidetic Memory (Advanced)")
        ui.onNodeWithTag("catalog-search").performImeAction()
        ui.onNodeWithTag("catalog-eidetic-memory-advanced").assertIsEnabled()
        ui.onNodeWithText("Only for Beasts", substring = true).assertExists()
        capture("beast-play-warning")
        ui.runOnIdle { c = c.copy(creation = CreationState()) }
        ui.onNodeWithTag("catalog-eidetic-memory-advanced").assertIsNotEnabled()
        capture("beast-creation-block")
        ui.runOnIdle { c = c.copy(bloodline = TraitSource(catalog = "agonistes")) }
        ui.onNodeWithTag("catalog-eidetic-memory-advanced").assertIsEnabled()
        ui.onAllNodesWithText("Only for Beasts", substring = true).assertCountEquals(0)
    }
}
