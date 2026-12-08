package ie.requiem.rules

import ie.chronicles.core.CatalogBook
import ie.chronicles.core.CatalogIndex
import kotlinx.serialization.json.*

enum class CatalogKind {
    disciplines, merits, banes, clans, bloodlines, covenants, rituals, devotions, mysteries, scales, archetypes, conditions, elderBanes,
    tilts, weapons, weaponTags, armor, equipment
}

/** Indexes the original book JSON, keeping the full rule and presentation data on each entry. */
class Catalog(files: Map<String, String>) {
    private val indexes: Map<CatalogKind, CatalogIndex<JsonObject>>

    private val loadedBooks = linkedMapOf<String, CatalogBook>()
    val bookMetadata: Map<String, CatalogBook> get() = loadedBooks
    val books: Map<String, String>

    init {
        val rows = CatalogKind.entries.associateWith { mutableListOf<JsonObject>() }
        val parsed = files.mapValues { Json.parseToJsonElement(it.value).jsonObject }
            .filterValues { it["format"]?.jsonPrimitive?.content == "requiem-catalog" && it.getValue("version").jsonPrimitive.int <= 1 }
        val order = compareBy<Map.Entry<String, JsonObject>> { it.value.obj("book")?.get("official") == JsonPrimitive(false) }
            .thenBy { it.key != "vtr2e-core.json" }.thenBy { it.key }
        for ((_, file) in parsed.entries.sortedWith(order)) {
            val book = CatalogBook.read(file.getValue("book").jsonObject)
            loadedBooks.putIfAbsent(book.id, book)
            for (kind in CatalogKind.entries) {
                for (element in file[kind.name]?.jsonArray.orEmpty()) {
                    val entry = element.jsonObject
                    rows.getValue(kind).add(entry)
                }
            }
        }
        books = loadedBooks.mapValues { it.value.name }
        indexes = rows.mapValues { (_, entries) -> CatalogIndex(entries,
            { it.getValue("id").jsonPrimitive.content }, { it.getValue("name").jsonPrimitive.content },
            { loadedBooks[it.obj("source")?.str("book")]?.official != false }) }
    }

    val hasUnofficialContent: Boolean get() = bookMetadata.values.any { !it.official }

    fun entries(kind: CatalogKind): Map<String, JsonObject> = indexes.getValue(kind).byId

    fun names(kind: CatalogKind): List<String> = entries(kind).values.map { it.getValue("name").jsonPrimitive.content }

    fun name(kind: CatalogKind, source: TraitSource): String = indexes.getValue(kind).name(source)
    fun source(kind: CatalogKind, name: String): TraitSource = indexes.getValue(kind).source(name)

    companion object {
        private fun resource(name: String): String =
            requireNotNull(Catalog::class.java.getResourceAsStream("/catalogs/$name")) { "Missing catalog resource: $name" }
                .bufferedReader(Charsets.UTF_8).use { it.readText() }

        fun bundled(): Catalog = Catalog(resource("index.txt").lines().filter { it.isNotEmpty() }.associateWith(::resource))
    }
}

/** Filtering belongs to choices, never to lookup of an already-owned entry. */
fun CharacterSave.visibleEntries(kind: CatalogKind, catalog: Catalog): List<BookEntry> =
    catalog.bookEntries(kind).filter { showsUnofficialContent || catalog.bookMetadata[it.bookId]?.official != false }
