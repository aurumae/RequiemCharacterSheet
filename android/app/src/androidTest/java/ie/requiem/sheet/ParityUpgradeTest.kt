package ie.requiem.sheet

import androidx.test.platform.app.InstrumentationRegistry
import ie.requiem.rules.*
import java.io.File
import java.util.UUID
import org.junit.Assert.*
import org.junit.Assume.assumeTrue
import org.junit.Test

/** Stage legacy and future-for-beta-3 saves under code 11, then install code 12 without uninstalling. */
class ParityUpgradeTest {
    @Test fun legacyAndUnofficialCharactersSurviveInPlaceUpdateWithoutRewriting() {
        assumeTrue(InstrumentationRegistry.getArguments().getString("parityUpgradeCheck") == "true")
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        assertEquals(12L, context.packageManager.getPackageInfo(context.packageName, 0).longVersionCode)
        val expected = File(context.filesDir, "ParityUpgradeExpected").listFiles().orEmpty().filter { it.extension == "json" }
        assertEquals("Stage ordinary, guided, Conditions, elder-bane and unofficial-content saves under code 11 first", 5, expected.size)
        val catalog = Catalog.bundled()
        val codec = CharacterCodec(catalog)
        val store = CharacterFiles(File(context.filesDir, "Characters"), catalog)
        val characters = expected.map { original ->
            val bytes = original.readBytes()
            val character = codec.decode(bytes.decodeToString())
            val id = UUID.fromString(original.nameWithoutExtension)
            val opened = store.open(id)
            assertEquals(character, opened.saved)
            assertArrayEquals(bytes, store.export(id).bytes)
            store.persist(opened, opened.saved)
            assertArrayEquals(bytes, store.export(id).bytes)
            character
        }
        assertTrue(characters.any { it.creation != null })
        assertTrue(characters.any { it.conditions.isNotEmpty() })
        assertTrue(characters.any { it.elderBaneActive })
        assertTrue(characters.any { it.showsUnofficialContent })
    }
}
