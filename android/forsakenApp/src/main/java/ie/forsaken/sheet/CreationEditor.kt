package ie.forsaken.sheet

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.*
import androidx.compose.ui.unit.dp
import ie.chronicles.core.*
import ie.chronicles.ui.*
import ie.forsaken.rules.*

@Composable internal fun CreationStepRow(step: CreationStep, jump: (ForsakenSection) -> Unit) {
    val status = when (step.status) { CreationStep.Status.done -> "Done"; CreationStep.Status.inProgress -> "Not done"; CreationStep.Status.problem -> "Breaks a rule" }
    Column(Modifier.fillMaxWidth().clickable(role = Role.Button) {
        jump(when (step.number) { 2 -> ForsakenSection.Attributes; 3, 4 -> ForsakenSection.Skills; 6 -> ForsakenSection.ShadowGifts; 7 -> ForsakenSection.Merits; else -> ForsakenSection.Character })
    }.padding(8.dp).semantics(mergeDescendants = true) { stateDescription = status }.testTag("creation-step-${step.number}")) {
        SheetText("${step.number}. ${step.title}", style = LocalSheetType.current.trait)
        SheetText(step.detail, style = MaterialTheme.typography.bodySmall, color = SheetColors.muted)
        SheetText(status, style = MaterialTheme.typography.labelSmall, color = if (step.status == CreationStep.Status.problem) SheetColors.caution else SheetColors.muted)
    }
    SheetRule()
}

@Composable internal fun CreationPriority(rules: ForsakenRules, category: TraitCategory, skills: Boolean, editable: Boolean, navigate: (String) -> Unit) {
    val budget = (if (skills) rules.creationReport.skills else rules.creationReport.attributes).getValue(category)
    val kind = if (skills) "Skill" else "Attribute"
    PlayChoice("${category.title} $kind priority", budget.priority?.let {
        "${creationPriorityNames[it]} · ${if (budget.remaining < 0) "${-budget.remaining} over" else "${budget.remaining} left"}"
    } ?: "Choose priority", editable, { navigate("creation|priority|${category.name}|$skills") })
}

@Composable internal fun CreationDialogs(parts: List<String>, rules: ForsakenRules, actions: ForsakenActions, navigate: (String?) -> Unit) {
    val dismiss = { navigate(null) }
    when (parts.getOrNull(1)) {
        "priority" -> {
            val category = TraitCategory.valueOf(parts[2]); val skills = parts[3].toBoolean()
            val budget = (if (skills) rules.creationReport.skills else rules.creationReport.attributes).getValue(category)
            ChoiceDialog("${category.title} ${if (skills) "Skill" else "Attribute"} priority", creationPriorityNames.mapIndexed { index, name ->
                PlayOption(index.toString(), name, "${(if (skills) listOf(11,7,4) else listOf(5,4,3))[index]} dots")
            }, budget.priority?.toString(), dismiss) { actions.priority(it.toInt(), category, skills); dismiss() }
        }
        "freeSkill" -> ChoiceDialog("${rules.freeSkillGiver.orEmpty()} Skill dot", rules.freeSkillChoices.map { PlayOption(it, traitTitle(it)) },
            rules.state.creation?.freeSkill, dismiss, dismissLabel = "Later") { actions.freeSkill(it); dismiss() }
        "reminder" -> AlertDialog(onDismissRequest = dismiss, title = { SheetText("Some steps aren't done") }, text = {
            LazyColumn { rules.creationSteps.filter { it.status != CreationStep.Status.done }.forEach { step -> item { PlayInfo(step.title, step.detail) } } }
        }, confirmButton = { TextButton(onClick = { navigate("creation|finish") }) { SheetText("Finish Anyway") } },
            dismissButton = { TextButton(onClick = dismiss) { SheetText("Keep Going") } })
        "finish" -> {
            var bonus by rememberSaveable { mutableIntStateOf(0) }
            var input by rememberSaveable { mutableStateOf(false) }
            if (input) DraftDialog("Bonus Experiences", listOf(DraftField("Bonus Experiences (0–200)", bonus.toString(), numeric = true)),
                { input = false }, valid = { it[0].toIntOrNull() in 0..200 }) { bonus = it[0].toInt() }
            else AlertDialog(onDismissRequest = dismiss, title = { SheetText("Finish Creation") }, text = {
                Column {
                    PlayNote("If your Storyteller allows a more experienced werewolf, add the bonus Experiences here. They're spent in XP Mode, which turns on now.")
                    CounterRow("Bonus Experiences", bonus, true, bonus > 0, bonus < 200, { bonus = (bonus + it).coerceIn(0,200) }, { input = true }, valueBetweenButtons = true)
                }
            }, confirmButton = { TextButton(enabled = rules.creationReport.isWithinLimits, onClick = { actions.finishCreation(bonus); dismiss() }) { SheetText("Finish") } },
                dismissButton = { TextButton(onClick = dismiss) { SheetText("Cancel") } })
        }
        "leave" -> PlayConfirm("Leave guided creation?", "The character keeps everything so far, without the starting-dot limits, as if made with a blank sheet.",
            "Leave Guided Creation", dismiss) { actions.leaveCreation() }
    }
}
