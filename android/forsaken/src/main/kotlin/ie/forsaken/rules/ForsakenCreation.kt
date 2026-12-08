package ie.forsaken.rules

import ie.chronicles.core.*
import java.util.Locale

data class CreationBudget(val used: Int = 0, val allowed: Int = 0, val priority: Int? = null) {
    val remaining get() = allowed - used
}
data class CreationProblem(val code: String, val description: String, val step: Int, val budget: Boolean = false)
data class CreationReport(
    val attributes: Map<TraitCategory, CreationBudget>, val skills: Map<TraitCategory, CreationBudget>,
    val specialties: CreationBudget, val renown: CreationBudget, val shadowFacets: CreationBudget,
    val wolfFacets: CreationBudget, val rites: CreationBudget, val merits: CreationBudget,
    val problems: Set<CreationProblem>,
) {
    val isWithinLimits get() = problems.isEmpty()
    val overspend get() = (attributes.values + skills.values + listOf(specialties, renown, shadowFacets, wolfFacets, merits))
        .sumOf { (-it.remaining).coerceAtLeast(0) }
    fun allows(other: CreationReport) = problems.containsAll(other.problems) && other.overspend <= overspend
}
data class CreationStep(val number: Int, val title: String, val detail: String, val status: Status) {
    enum class Status { done, inProgress, problem }
}
sealed interface PendingCreationTrait {
    data class Merit(val entry: ForsakenEntry?, val rating: Int) : PendingCreationTrait
    data class Facet(val found: CatalogFacet) : PendingCreationTrait
    data class Rite(val dots: Int) : PendingCreationTrait
}
val creationPriorityNames = listOf("Primary", "Secondary", "Tertiary")
val ForsakenRules.freeSkillChoices get() = (if (isPure) tribe else auspice)?.strings("skills").orEmpty()
val ForsakenRules.freeSkillGiver get() = (if (isPure) tribe else auspice)?.name
val ForsakenRules.freeTotemDots get() = if (isPure) 2 else 1
val ForsakenRules.needsFreeSkill get() = state.creation != null && freeSkillChoices.isNotEmpty() && state.creation.freeSkill !in freeSkillChoices
fun ForsakenRules.grantedRenownDots(kind: Renown) = state.creation?.grantedRenown?.count { it == kind } ?: 0
val ForsakenRules.creationReport get() = creationReport()

/** Mirrors ForsakenCreation.swift. Reading a report never repairs or writes a resumed save. */
fun ForsakenRules.creationReport(
    levels: Map<String, Int> = traitSnapshot().mapValues { it.value.level }, pending: PendingCreationTrait? = null,
): CreationReport {
    fun level(key: String) = levels[key] ?: 0
    val problems = linkedSetOf<CreationProblem>()
    fun problem(code: String, text: String, step: Int, budget: Boolean = false) { problems += CreationProblem(code, text, step, budget) }
    fun budgets(skills: Boolean): Map<TraitCategory, CreationBudget> = TraitCategory.entries.associateWith { category ->
        val priorities = if (skills) state.creation?.skillPriorities else state.creation?.attributePriorities
        val priority = priorities?.get(category.name.lowercase(Locale.ROOT))?.takeIf { it in 0..2 }
        val used = if (skills) state.skills.filter { sk -> modernSkillDefinitions.any { it.id == sk.skill && it.category == category } }.sumOf {
            val rating = level("skill:${it.skill}")
            rating - if (it.skill == state.creation?.freeSkill && it.skill in freeSkillChoices && rating > 0) 1 else 0
        } else attributeDefinitions.filter { it.category == category }.sumOf { (level("attribute:${it.id}") - 1).coerceAtLeast(0) }
        val budget = CreationBudget(used, priority?.let { (if (skills) listOf(11,7,4) else listOf(5,4,3))[it] } ?: 0, priority)
        if (budget.remaining < 0) problem("${if (skills) "skills" else "attributes"}/${category.name.lowercase(Locale.ROOT)}",
            "More ${category.title} ${if (skills) "Skill" else "Attribute"} dots than its priority allows", if (skills) 3 else 2, true)
        budget
    }
    val attributes = budgets(false); val skills = budgets(true)
    val specialties = CreationBudget(state.skills.sumOf { level("specialty:${it.skill}") }, 3)
    if (specialties.used > 3) problem("specialties", "More than 3 Specialties", 4, true)
    val renownLevels = Renown.entries.associateWith { level("renown:${it.name}") }
    val ghost = tribe?.text("kind") == "ghost-wolf"
    val renown = CreationBudget(renownLevels.values.sum(), if (isPure || ghost) 2 else 3)
    if (renown.remaining < 0) problem("renown/${renown.allowed}", "More than ${renown.allowed} Renown dots", 5, true)
    if (renownLevels.values.any { it > 2 }) problem("renownAboveTwo", "No Renown can start above 2", 5)
    if (renown.remaining <= 0) listOfNotNull(effectiveAuspice, tribe).forEach { giver ->
        val kind = Renown.entries.firstOrNull { it.name == giver.text("renown") }
        if (kind != null && renownLevels[kind] == 0) problem("renownMissing/${giver.name}", "${giver.name} Renown (${kind.title}) needs a dot", 5)
    }
    val auspiceRenown = moonGiftRenown?.let { renownLevels[it] } ?: 0
    if (ghost && auspiceRenown > 1) problem("ghostWolf/${moonGiftRenown?.name}",
        "Ghost Wolves can't start with their Moon Gift's second Facet, so ${moonGiftRenown?.title} starts at 1", 5)
    if (isPure && tribe?.text("renown") != null) {
        val allowed = tribe!!.strings("secondaryRenown") + tribe!!.text("renown")!!
        if (renownLevels.any { it.value > 0 && it.key.name !in allowed }) problem("pureRenown",
            "The Pure's second Renown dot goes in the tribe's primary or secondary Renown", 5)
    }
    data class Gift(val gift: ForsakenEntry?, val facet: ForsakenEntry?, val name: String, val kind: String)
    val gifts = state.facets.filter { level("facet:${it.id.saveKey()}") > 0 }.map {
        val found = catalog.facet(it.source.catalog)
        Gift(found?.gift, found?.facet, facetName(it), found?.gift?.text("kind") ?: it.customKind.name)
    }.toMutableList()
    if (pending is PendingCreationTrait.Facet) pending.found.let { gifts += Gift(it.gift, it.facet, it.facet.name, it.gift.text("kind").orEmpty()) }
    val shadow = gifts.filter { it.kind == "shadow" }
    val shadowFacets = CreationBudget(shadow.size, if (isPure) 3 else if (ghost) 1 else 2)
    if (shadowFacets.remaining < 0) problem("shadow/${shadowFacets.allowed}",
        if (ghost) "Ghost Wolves start with one Shadow Gift Facet" else "More than ${shadowFacets.allowed} Shadow Gift Facets", 6, true)
    if (shadow.count { it.gift?.let { gift -> !hasAffinity(gift) } == true } > if (isPure) 1 else 0)
        problem("affinities", "Too many Shadow Gift Facets outside your tribe's and auspice's Gifts", 6)
    val shadowGifts = shadow.mapNotNull { it.gift?.id }
    if (!isPure && shadowGifts.distinct().size < shadowGifts.size) problem("distinctGifts", "The two Shadow Gift Facets come from two different Gifts", 6)
    val wolfFacets = CreationBudget(gifts.count { it.kind == "wolf" }, if (!isPure && auspiceRenown >= 2) 0 else 1)
    if (wolfFacets.remaining < 0) problem("wolf/${wolfFacets.allowed}", if (wolfFacets.allowed == 0)
        "No Wolf Gift Facet: two dots of auspice Renown bring the Moon Gift's second Facet instead" else "More than 1 Wolf Gift Facet", 6, true)
    gifts.forEach { gift ->
        val kind = Renown.entries.firstOrNull { it.name == gift.facet?.text("renown") }
        if (kind != null && renownLevels[kind] == 0) problem("facet/${gift.name}/${kind.name}", "${gift.name} needs a dot of ${kind.title}", 6)
    }
    val rites = CreationBudget(state.rites.sumOf { level("rite:${it.id.saveKey()}") } + ((pending as? PendingCreationTrait.Rite)?.dots ?: 0), 2)
    val extraRites = (rites.used - 2).coerceAtLeast(0)
    if (extraRites > 5) problem("rites", "More than 7 dots of Rites (2 free, up to 5 from Merit dots)", 6, true)
    data class MeritRow(val entry: ForsakenEntry?, val name: String, val dots: Int, val qualifier: String?)
    val meritList = state.merits.map { MeritRow(catalog.entry(CatalogKind.merits, it.source.catalog),
        catalog.name(CatalogKind.merits, it.source), level("merit:${it.id.saveKey()}"), it.qualifier) }.toMutableList()
    if (pending is PendingCreationTrait.Merit) meritList += MeritRow(pending.entry, pending.entry?.name.orEmpty(), pending.rating, null)
    var usedFreeLanguage = false
    val urge = level("primalUrge:primalUrge")
    val meritDots = meritList.sumOf { row ->
        val free = when {
            row.entry?.id == "totem" -> freeTotemDots
            row.entry?.id == "language" && !usedFreeLanguage && CatalogSearch("First Tongue").matches(row.qualifier.orEmpty()) -> { usedFreeLanguage = true; 1 }
            else -> 0
        }
        (row.dots - free).coerceAtLeast(0)
    } + extraRites + (urge - 1).coerceAtLeast(0) * 5
    val merits = CreationBudget(meritDots, 10)
    if (merits.remaining < 0) problem("merits", "More than 10 Merit dots, counting extra Rites and 5 per extra dot of Primal Urge", 7, true)
    meritList.forEach { row -> row.entry?.takeIf { meritBonus(it.id) == 0 }?.let { entry ->
        if (meritUnavailableReason(entry) != null) problem("unavailable/${row.name}", "${row.name} isn't available to werewolves", 7)
        else if (prerequisiteChecks(entry).any { it.met == false }) problem("prerequisites/${row.name}", "${row.name}'s prerequisites aren't met", 7)
    } }
    if (urge > 3) problem("primalUrge", "Primal Urge can start at most at 3", 7)
    if (state.harmony != 7) problem("harmony", "Harmony starts at 7", 5)
    return CreationReport(attributes, skills, specialties, renown, shadowFacets, wolfFacets, rites, merits, problems)
}

fun ForsakenRules.creationMaximum(key: String, cap: Int): Int {
    if (state.creation == null) return cap
    val levels = traitSnapshot().mapValues { it.value.level }.toMutableMap()
    val current = levels[key] ?: 0
    val report = creationReport(levels)
    for (rating in cap downTo current + 1) {
        levels[key] = rating
        if (report.allows(creationReport(levels))) return rating
    }
    return current
}
private fun CreationReport.reason(other: CreationReport): String? {
    if (allows(other)) return null
    return (other.problems - problems).sortedWith(compareBy({ !it.budget }, { it.description })).firstOrNull()?.description
        ?: other.problems.sortedWith(compareBy({ !it.budget }, { it.description })).firstOrNull()?.description
        ?: "No starting dots remaining"
}
fun ForsakenRules.creationReason(pending: PendingCreationTrait): String? = if (state.creation == null) null else creationReport.reason(creationReport(pending = pending))
fun ForsakenRules.creationReason(next: ForsakenState): String? = if (state.creation == null) null else creationReport.reason(ForsakenRules(next, catalog).creationReport)

fun guidedForsakenState() = ForsakenState(creation = CreationState(), merits = listOf(
    Merit(TraitSource(catalog = "totem"), rating = 1), Merit(TraitSource(catalog = "language"), qualifier = "First Tongue", rating = 1)))

fun ForsakenState.withCreationPriority(priority: Int, category: TraitCategory, skills: Boolean): ForsakenState {
    val state = creation ?: return this
    if (priority !in 0..2) return this
    val priorities = (if (skills) state.skillPriorities else state.attributePriorities).toMutableMap()
    val old = priorities[category.name.lowercase(Locale.ROOT)]
    priorities.entries.firstOrNull { it.value == priority && it.key != category.name.lowercase(Locale.ROOT) }?.key?.let { other ->
        if (old == null) priorities.remove(other) else priorities[other] = old
    }
    priorities[category.name.lowercase(Locale.ROOT)] = priority
    return copy(creation = if (skills) state.copy(skillPriorities = priorities) else state.copy(attributePriorities = priorities))
}
fun ForsakenState.withFreeSkill(id: String?): ForsakenState {
    val state = creation ?: return this
    if (state.freeSkill == id) return this
    return copy(skills = skills.map { skill -> when (skill.skill) {
        state.freeSkill -> skill.copy(rating = (skill.rating - 1).coerceAtLeast(0))
        id -> skill.copy(rating = (skill.rating + 1).coerceAtMost(5))
        else -> skill
    } }, creation = state.copy(freeSkill = id))
}
/** Called only after an explicit identity change, never while opening an existing sheet. */
fun ForsakenState.applyingCreationGrants(catalog: ForsakenCatalog): ForsakenState {
    val creation = creation ?: return this
    val rules = ForsakenRules(this, catalog)
    val wanted = listOfNotNull(rules.effectiveAuspice?.text("renown"), rules.tribe?.text("renown")).mapNotNull { name -> Renown.entries.firstOrNull { it.name == name } }
    var next = this
    if (wanted != creation.grantedRenown) {
        val values = renown.toMutableMap()
        creation.grantedRenown.forEach { values[it.name] = ((values[it.name] ?: 0) - 1).coerceAtLeast(0) }
        wanted.forEach { values[it.name] = ((values[it.name] ?: 0) + 1).coerceAtMost(2) }
        next = next.copy(renown = values.filterValues { it > 0 }, creation = creation.copy(grantedRenown = wanted))
    }
    if (next.creation?.freeSkill != null && next.creation.freeSkill !in rules.freeSkillChoices) next = next.withFreeSkill(null)
    val totem = next.merits.firstOrNull { it.source.catalog == "totem" }
    if (totem != null && totem.rating < rules.freeTotemDots) next = next.copy(merits = next.merits.map { if (it.id == totem.id) it.copy(rating = rules.freeTotemDots) else it })
    return next
}

val ForsakenRules.creationSteps: List<CreationStep> get() {
    val report = creationReport
    fun step(number: Int, title: String, detail: String, done: Boolean) = CreationStep(number, title, detail,
        if (report.problems.any { it.step == number }) CreationStep.Status.problem else if (done) CreationStep.Status.done else CreationStep.Status.inProgress)
    fun describe(budgets: Map<TraitCategory, CreationBudget>) = if (budgets.values.none { it.priority != null }) "Choose a priority for each category"
        else budgets.entries.sortedWith(compareBy({ it.value.priority ?: 3 }, { it.key.ordinal })).joinToString(" · ") { (category, budget) ->
            if (budget.priority == null) "${category.title}: choose a priority" else "${category.title} (${creationPriorityNames[budget.priority].lowercase()}) ${budget.used} of ${budget.allowed}" }
    fun spent(budgets: Map<TraitCategory, CreationBudget>) = budgets.values.all { it.priority != null && it.remaining == 0 }
    val aspirations = state.aspirations.count { it.text.isNotBlank() }
    val missing = buildList {
        if (state.tribe.catalog == null && state.tribe.custom.isNullOrEmpty()) add("tribe")
        if (!isPure && state.auspice.catalog == null && state.auspice.custom.isNullOrEmpty()) add("auspice")
        if (isPure && huntersAspect == null) add("Hunter's Aspect")
        if (needsFreeSkill) freeSkillGiver?.let { add("$it Skill dot") }
        if (state.blood.catalog == null && state.blood.custom.isNullOrEmpty()) add("Blood")
        if (state.bone.catalog == null && state.bone.custom.isNullOrEmpty()) add("Bone")
        if (state.fleshTouchstone.isBlank() || state.spiritTouchstone.isBlank()) add("Touchstones")
        if (state.kuruthTriggerSet.custom == "") add("Kuruth triggers")
    }
    return listOf(
        step(1, "Concept", "A concept and three Aspirations ($aspirations of 3)", state.concept.isNotBlank() && aspirations >= 3),
        step(2, "Attributes", describe(report.attributes), spent(report.attributes)),
        step(3, "Skills", describe(report.skills), spent(report.skills)),
        step(4, "Skill Specialties", "${report.specialties.used} of 3", report.specialties.remaining == 0),
        step(5, if (isPure) "Pure Traits" else "Forsaken Traits", (if (missing.isEmpty()) "" else "Needs ${missing.joinToString(", ")} · ") +
            "Renown ${report.renown.used} of ${report.renown.allowed}", missing.isEmpty() && report.renown.remaining == 0),
        step(6, "Gifts and Rites", "Shadow Facets ${report.shadowFacets.used} of ${report.shadowFacets.allowed}" +
            (if (report.wolfFacets.allowed > 0) " · Wolf ${report.wolfFacets.used} of ${report.wolfFacets.allowed}" else "") +
            " · Rites ${report.rites.used} of ${report.rites.allowed}", report.shadowFacets.remaining == 0 && report.wolfFacets.remaining == 0 && report.rites.remaining <= 0),
        step(7, "Merits", "${report.merits.used} of 10, counting extra Rites and Primal Urge ${state.primalUrge}", report.merits.remaining == 0),
    )
}
