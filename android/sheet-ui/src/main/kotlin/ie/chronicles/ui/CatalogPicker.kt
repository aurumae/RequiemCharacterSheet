package ie.chronicles.ui

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.text.*
import androidx.compose.material3.*
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.unit.dp

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CatalogPicker(title: String, searchLabel: String, query: String, onQuery: (String) -> Unit,
    tag: String, dismiss: () -> Unit, state: SheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    containerColor: Color = Color.White, plainHeading: Boolean = false,
    rows: LazyListScope.() -> Unit) {
    val focus = LocalFocusManager.current
    ModalBottomSheet(onDismissRequest = dismiss, sheetState = state, containerColor = containerColor) {
        // The modal already applies IME insets. Keep search and dismissal reachable
        // when a landscape keyboard leaves too little height for the full heading.
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            val compact = maxHeight < 240.dp
            Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp)) {
                if (!compact) {
                    if (plainHeading) Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        SheetText(title, Modifier.weight(1f), style = MaterialTheme.typography.titleMedium)
                        TextButton(onClick = dismiss) { SheetText("Cancel") }
                    } else ModalHeading(title, "Cancel", dismiss)
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    OutlinedTextField(query, onQuery, label = { SheetText(searchLabel) }, singleLine = true,
                        keyboardOptions = KeyboardOptions(imeAction = ImeAction.Done),
                        keyboardActions = KeyboardActions(onDone = { focus.clearFocus() }),
                        modifier = Modifier.weight(1f).testTag("$tag-search"))
                    if (compact) TextButton(onClick = dismiss) { SheetText("Cancel") }
                }
                LazyColumn(Modifier.weight(1f, fill = false).testTag("$tag-options"),
                    contentPadding = PaddingValues(bottom = 24.dp), content = rows)
            }
        }
    }
}
