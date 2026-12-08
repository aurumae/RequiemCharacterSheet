package ie.requiem.rules

import org.junit.Assert.*
import org.junit.Test

class RequiemParityTest {
    private fun identityCatalog(): Catalog {
        fun book(id: String, official: Boolean, suffix: String) = """{
          "format":"requiem-catalog","version":1,"book":{"id":"$id","name":"$id","official":$official},
          "clans":[{"id":"clan-$suffix","name":"Same Clan","source":{"book":"$id","page":1}}],
          "bloodlines":[{"id":"line-$suffix","name":"Same Line","source":{"book":"$id","page":2}},
            {"id":"unique-$suffix","name":"Unique $suffix","source":{"book":"$id","page":3}}]
        }"""
        return Catalog(mapOf("vtr2e-core.json" to book("core", true, "core"),
            "unofficial-a.json" to book("fan-a", false, "a"), "unofficial-b.json" to book("fan-b", false, "b")))
    }

    @Test fun selectedIdentitiesKeepTheirIdsAcrossDuplicateNamesAndReopening() {
        val catalog = identityCatalog()
        val codec = CharacterCodec(catalog)
        for (suffix in listOf("core", "a", "b")) {
            val c = CharacterSave().edit(SheetEdit.Identity(CharacterDetail.Clan, TraitSource(catalog = "clan-$suffix")), catalog)
                .edit(SheetEdit.Identity(CharacterDetail.Bloodline, TraitSource(catalog = "line-$suffix")), catalog)
            val reopened = codec.decode(codec.encode(c))
            assertEquals("clan-$suffix", reopened.clan.catalog)
            assertEquals("line-$suffix", reopened.bloodline.catalog)
            assertEquals(c.clan, CharacterDetail.Clan.source(reopened, catalog))
            assertEquals(c.bloodline, CharacterDetail.Bloodline.source(reopened, catalog))
            assertEquals(if (suffix == "core") "core" else "fan-$suffix",
                catalog.entry(CatalogKind.bloodlines, CharacterDetail.Bloodline.source(reopened, catalog))!!.bookId)
        }
        val c = CharacterSave()
        assertSame(c, c.edit(SheetEdit.Identity(CharacterDetail.Clan, TraitSource(catalog = "missing")), catalog))
    }

    @Test fun customAndLegacyNamesNeverAcquireUnofficialRules() {
        val catalog = identityCatalog()
        val codec = CharacterCodec(catalog)
        val c = CharacterSave().edit(SheetEdit.Detail(CharacterDetail.Bloodline, "Unique a"), catalog)
        assertEquals(TraitSource(custom = "Unique a"), c.bloodline)
        assertEquals(c.bloodline, codec.decode(codec.encode(c)).bloodline)
        assertEquals(c.bloodline, codec.decode("""{"schemaVersion":9,"name":"Legacy","bloodline":"Unique a"}""").bloodline)
        assertEquals("line-core", catalog.source(CatalogKind.bloodlines, "Same Line").catalog)
        // Choosing an unofficial entry explicitly still works; only name linking excludes it.
        assertEquals("unique-a", c.edit(SheetEdit.Identity(CharacterDetail.Bloodline, TraitSource(catalog = "unique-a")), catalog).bloodline.catalog)
    }
}
