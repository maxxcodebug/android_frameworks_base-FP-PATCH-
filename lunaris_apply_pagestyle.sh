#!/bin/bash
set -e
ROOT="$HOME/evox/hardware/dolby/LunarisDolby"
SRC="$ROOT/src/org/lunaris/dolby"

echo "== Backing up files =="
cp "$SRC/ui/screens/Navigation.kt" "$SRC/ui/screens/Navigation.kt.bak"
cp "$SRC/ui/screens/ModernDolbySettingsScreen.kt" "$SRC/ui/screens/ModernDolbySettingsScreen.kt.bak"
cp "$SRC/ui/components/ModernComponents.kt" "$SRC/ui/components/ModernComponents.kt.bak"

echo "== Creating PageStylePrefs.kt =="
cat > "$SRC/ui/components/PageStylePrefs.kt" << 'KOTLIN_EOF'
/*
 * Copyright (C) 2026 Anshuman_X (maxxcodebug)
 * SPDX-License-Identifier: Apache-2.0
 */

package org.lunaris.dolby.ui.components

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.State
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.remember
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Fixed app branding. NOTHING in PageStyleRepository/PageStyleScreen reads
 * from or writes to this object — it is not user-editable, by design.
 */
object AppBrand {
    const val NAME = "Lunaris Dolby"
    const val CREDIT = "Anshuman_X (maxxcodebug)"
}

enum class PageIconStyle { ACCENT, PLAIN, FILLED }

enum class PageCornerStyle(val radius: Dp) {
    SOFT(8.dp), ROUNDED(16.dp), PILL(28.dp)
}

data class PageStyle(
    val headerTitle: String = AppBrand.NAME,
    val subtitleText: String = "Experience immersive audio",
    val showTitle: Boolean = true,
    val showSubtitle: Boolean = true,
    val iconStyle: PageIconStyle = PageIconStyle.ACCENT,
    val cornerStyle: PageCornerStyle = PageCornerStyle.ROUNDED
) {
    val cardShape: RoundedCornerShape get() = RoundedCornerShape(cornerStyle.radius)
}

private const val PREFS_NAME = "dolby_page_style"
private const val KEY_TITLE = "header_title"
private const val KEY_SUBTITLE = "subtitle_text"
private const val KEY_SHOW_TITLE = "show_title"
private const val KEY_SHOW_SUBTITLE = "show_subtitle"
private const val KEY_ICON_STYLE = "icon_style"
private const val KEY_CORNER_STYLE = "corner_style"

class PageStyleRepository(context: Context) {
    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private val _style = MutableStateFlow(readStyle())
    val style: StateFlow<PageStyle> = _style.asStateFlow()

    private fun readStyle(): PageStyle = PageStyle(
        headerTitle = prefs.getString(KEY_TITLE, null) ?: AppBrand.NAME,
        subtitleText = prefs.getString(KEY_SUBTITLE, null) ?: "Experience immersive audio",
        showTitle = prefs.getBoolean(KEY_SHOW_TITLE, true),
        showSubtitle = prefs.getBoolean(KEY_SHOW_SUBTITLE, true),
        iconStyle = runCatching {
            PageIconStyle.valueOf(prefs.getString(KEY_ICON_STYLE, PageIconStyle.ACCENT.name)!!)
        }.getOrDefault(PageIconStyle.ACCENT),
        cornerStyle = runCatching {
            PageCornerStyle.valueOf(prefs.getString(KEY_CORNER_STYLE, PageCornerStyle.ROUNDED.name)!!)
        }.getOrDefault(PageCornerStyle.ROUNDED)
    )

    fun update(transform: (PageStyle) -> PageStyle) {
        val next = transform(_style.value)
        prefs.edit()
            .putString(KEY_TITLE, next.headerTitle)
            .putString(KEY_SUBTITLE, next.subtitleText)
            .putBoolean(KEY_SHOW_TITLE, next.showTitle)
            .putBoolean(KEY_SHOW_SUBTITLE, next.showSubtitle)
            .putString(KEY_ICON_STYLE, next.iconStyle.name)
            .putString(KEY_CORNER_STYLE, next.cornerStyle.name)
            .apply()
        _style.value = next
    }

    fun resetAll() = update { PageStyle() }

    companion object {
        @Volatile private var instance: PageStyleRepository? = null
        fun get(context: Context): PageStyleRepository =
            instance ?: synchronized(this) {
                instance ?: PageStyleRepository(context).also { instance = it }
            }
    }
}

@Composable
fun rememberPageStyleRepository(): PageStyleRepository {
    val context = LocalContext.current
    return remember(context) { PageStyleRepository.get(context) }
}

@Composable
fun rememberPageStyle(): State<PageStyle> {
    val repo = rememberPageStyleRepository()
    return repo.style.collectAsState()
}
KOTLIN_EOF

echo "== Creating PageStyleScreen.kt =="
cat > "$SRC/ui/screens/PageStyleScreen.kt" << 'KOTLIN_EOF'
/*
 * Copyright (C) 2026 Anshuman_X (maxxcodebug)
 * SPDX-License-Identifier: Apache-2.0
 */

package org.lunaris.dolby.ui.screens

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.navigation.NavController
import org.lunaris.dolby.ui.components.*

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PageStyleScreen(navController: NavController) {
    val repo = rememberPageStyleRepository()
    val style by repo.style.collectAsState()
    var showResetDialog by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                modifier = Modifier.padding(end = 8.dp),
                title = {
                    Text(
                        "Page style",
                        style = MaterialTheme.typography.headlineMedium,
                        fontWeight = FontWeight.SemiBold,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                },
                navigationIcon = {
                    IconButton(onClick = { navController.navigateUp() }) {
                        Icon(
                            Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = "Back",
                            tint = MaterialTheme.colorScheme.onSurface
                        )
                    }
                },
                actions = {
                    IconButton(onClick = { showResetDialog = true }) {
                        Icon(
                            Icons.Default.RestartAlt,
                            contentDescription = "Reset",
                            tint = MaterialTheme.colorScheme.onSurface
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = Color.Transparent)
            )
        },
        containerColor = MaterialTheme.colorScheme.surfaceContainer
    ) { paddingValues ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .verticalScroll(rememberScrollState())
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            ModernSettingsCard(title = "Header", icon = Icons.Default.Edit) {
                OutlinedTextField(
                    value = style.headerTitle,
                    onValueChange = { v -> repo.update { it.copy(headerTitle = v) } },
                    label = { Text("Title") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(modifier = Modifier.height(12.dp))
                OutlinedTextField(
                    value = style.subtitleText,
                    onValueChange = { v -> repo.update { it.copy(subtitleText = v) } },
                    label = { Text("Subtitle") },
                    singleLine = true,
                    enabled = style.showSubtitle,
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(modifier = Modifier.height(12.dp))
                ModernSettingSwitch(
                    title = "Show title",
                    subtitle = "Display the header title",
                    checked = style.showTitle,
                    onCheckedChange = { checked -> repo.update { it.copy(showTitle = checked) } }
                )
                Spacer(modifier = Modifier.height(8.dp))
                ModernSettingSwitch(
                    title = "Show subtitle",
                    subtitle = "Display the header subtitle",
                    checked = style.showSubtitle,
                    onCheckedChange = { checked -> repo.update { it.copy(showSubtitle = checked) } }
                )
            }

            ModernSettingsCard(title = "Icons", icon = Icons.Default.Tune) {
                StyleOptionRow(
                    options = PageIconStyle.entries.map { it.name.lowercase().replaceFirstChar(Char::uppercase) },
                    selectedIndex = PageIconStyle.entries.indexOf(style.iconStyle),
                    onSelect = { index -> repo.update { it.copy(iconStyle = PageIconStyle.entries[index]) } }
                )
            }

            ModernSettingsCard(title = "Corners", icon = Icons.Default.GraphicEq) {
                StyleOptionRow(
                    options = PageCornerStyle.entries.map { it.name.lowercase().replaceFirstChar(Char::uppercase) },
                    selectedIndex = PageCornerStyle.entries.indexOf(style.cornerStyle),
                    onSelect = { index -> repo.update { it.copy(cornerStyle = PageCornerStyle.entries[index]) } }
                )
            }

            Spacer(modifier = Modifier.height(70.dp))
        }
    }

    if (showResetDialog) {
        ModernConfirmDialog(
            title = "Reset page style",
            message = "This resets the title, subtitle, icon style and corner style back to defaults.",
            icon = Icons.Default.RestartAlt,
            onConfirm = {
                repo.resetAll()
                showResetDialog = false
            },
            onDismiss = { showResetDialog = false }
        )
    }
}

@Composable
private fun StyleOptionRow(
    options: List<String>,
    selectedIndex: Int,
    onSelect: (Int) -> Unit
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        options.forEachIndexed { index, label ->
            val selected = index == selectedIndex
            Surface(
                onClick = { onSelect(index) },
                modifier = Modifier
                    .weight(1f)
                    .height(48.dp),
                shape = if (selected) MaterialTheme.shapes.extraLarge else MaterialTheme.shapes.large,
                color = if (selected) MaterialTheme.colorScheme.primaryContainer
                        else MaterialTheme.colorScheme.surfaceContainerHigh,
                contentColor = if (selected) MaterialTheme.colorScheme.onPrimaryContainer
                        else MaterialTheme.colorScheme.onSurface
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Text(
                        text = label,
                        style = MaterialTheme.typography.labelLarge,
                        fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Medium
                    )
                }
            }
        }
    }
}
KOTLIN_EOF

echo "== Patching Navigation.kt, ModernDolbySettingsScreen.kt, ModernComponents.kt =="
python3 << 'PYEOF'
import io

def patch(path, replacements):
    with open(path, "r", encoding="utf-8") as f:
        content = f.read().replace("\r\n", "\n")
    for old, new in replacements:
        if content.count(old) != 1:
            raise SystemExit(f"!! Anchor not found (or not unique) in {path}:\n{old[:120]}...")
        content = content.replace(old, new, 1)
    with open(path, "w", encoding="utf-8") as f:
        f.write(content)
    print(f"patched: {path}")

root = __import__("os").path.expanduser("~/evox/hardware/dolby/LunarisDolby/src/org/lunaris/dolby")

# 1) Navigation.kt
nav_path = f"{root}/ui/screens/Navigation.kt"
patch(nav_path, [
    (
'''    object DapProbe : Screen("dap_probe")
    object About : Screen("about")
}''',
'''    object DapProbe : Screen("dap_probe")
    object About : Screen("about")
    object PageStyle : Screen("page_style")
}'''
    ),
    (
'''        composable(Screen.About.route) {
            AboutScreen(
                navController = navController
            )
        }
    }
}''',
'''        composable(Screen.About.route) {
            AboutScreen(
                navController = navController
            )
        }

        composable(Screen.PageStyle.route) {
            PageStyleScreen(
                navController = navController
            )
        }
    }
}'''
    ),
])

# 2) ModernDolbySettingsScreen.kt
mds_path = f"{root}/ui/screens/ModernDolbySettingsScreen.kt"
patch(mds_path, [
    (
'''    val uiState by viewModel.uiState.collectAsState()
    val scenes by viewModel.scenes.collectAsState()
    val sleepState by viewModel.sleepState.collectAsState()''',
'''    val uiState by viewModel.uiState.collectAsState()
    val scenes by viewModel.scenes.collectAsState()
    val sleepState by viewModel.sleepState.collectAsState()
    val pageStyle by rememberPageStyle()'''
    ),
    (
'''                title = {
                    Column {
                        Text(
                            stringResource(R.string.dolby_title),
                            style = MaterialTheme.typography.headlineMedium,
                            fontWeight = FontWeight.SemiBold,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                        Text(
                            stringResource(R.string.dolby_summary),
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                },
                expandedHeight = 92.dp,
                actions = {
                    IconButton(onClick = { navController.navigate(Screen.About.route) }) {
                        Icon(
                            Icons.Default.Info, 
                            contentDescription = "About",
                            tint = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    IconButton(onClick = { showResetDialog = true }) {
                        Icon(
                            Icons.Default.RestartAlt, 
                            contentDescription = "Reset",
                            tint = MaterialTheme.colorScheme.onSurface
                        )
                    }
                },''',
'''                title = {
                    Column {
                        if (pageStyle.showTitle) {
                            Text(
                                pageStyle.headerTitle,
                                style = MaterialTheme.typography.headlineMedium,
                                fontWeight = FontWeight.SemiBold,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                        }
                        if (pageStyle.showSubtitle) {
                            Text(
                                pageStyle.subtitleText,
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                        // Fixed branding credit -- NOT part of Page style customization.
                        Text(
                            text = "by " + AppBrand.CREDIT,
                            style = MaterialTheme.typography.labelSmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.6f)
                        )
                    }
                },
                expandedHeight = 104.dp,
                actions = {
                    IconButton(onClick = { navController.navigate(Screen.PageStyle.route) }) {
                        Icon(
                            Icons.Default.Edit,
                            contentDescription = "Page style",
                            tint = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    IconButton(onClick = { navController.navigate(Screen.About.route) }) {
                        Icon(
                            Icons.Default.Info, 
                            contentDescription = "About",
                            tint = MaterialTheme.colorScheme.onSurface
                        )
                    }
                    IconButton(onClick = { showResetDialog = true }) {
                        Icon(
                            Icons.Default.RestartAlt, 
                            contentDescription = "Reset",
                            tint = MaterialTheme.colorScheme.onSurface
                        )
                    }
                },'''
    ),
])

# 3) ModernComponents.kt
mc_path = f"{root}/ui/components/ModernComponents.kt"
patch(mc_path, [
    (
'''fun DolbyMainCard(
    enabled: Boolean,
    onEnabledChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    onEasterEggUnlocked: () -> Unit = {}
) {
    val haptic = rememberHapticFeedback()
    val scope = rememberCoroutineScope()
    val context = LocalContext.current
    var logoTaps by remember { mutableStateOf(0) }

    Card(
        modifier = modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.extraLarge,''',
'''fun DolbyMainCard(
    enabled: Boolean,
    onEnabledChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    onEasterEggUnlocked: () -> Unit = {}
) {
    val haptic = rememberHapticFeedback()
    val scope = rememberCoroutineScope()
    val context = LocalContext.current
    var logoTaps by remember { mutableStateOf(0) }
    val pageStyle by rememberPageStyle()

    Card(
        modifier = modifier.fillMaxWidth(),
        shape = pageStyle.cardShape,'''
    ),
    (
'''    Card(
        modifier = modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.large,
        colors = CardDefaults.cardColors(
            // Opaque on purpose: the floating particle layer renders behind
            // this card, and any alpha lets particles bleed through it.
            containerColor = MaterialTheme.colorScheme.secondaryContainer
        ),''',
'''    val pageStyle by rememberPageStyle()

    Card(
        modifier = modifier.fillMaxWidth(),
        shape = pageStyle.cardShape,
        colors = CardDefaults.cardColors(
            // Opaque on purpose: the floating particle layer renders behind
            // this card, and any alpha lets particles bleed through it.
            containerColor = MaterialTheme.colorScheme.secondaryContainer
        ),'''
    ),
    (
'''@Composable
fun ModernSettingsCard(
    title: String,
    icon: ImageVector,
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit
) {
    Card(
        modifier = modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.extraLarge,
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceContainerLow
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(modifier = Modifier.padding(20.dp)) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier.padding(bottom = 16.dp)
            ) {
                Surface(
                    modifier = Modifier.size(40.dp),
                    shape = MaterialTheme.shapes.medium,
                    color = MaterialTheme.colorScheme.primaryContainer
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = icon,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.onPrimaryContainer,
                            modifier = Modifier.size(24.dp)
                        )
                    }
                }
                
                Spacer(modifier = Modifier.width(12.dp))
                
                Text(
                    text = title,
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.SemiBold,
                    color = MaterialTheme.colorScheme.onSurface
                )
            }
            
            content()
        }
    }
}''',
'''@Composable
fun ModernSettingsCard(
    title: String,
    icon: ImageVector,
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit
) {
    val pageStyle by rememberPageStyle()
    val iconBg: Color
    val iconTint: Color
    when (pageStyle.iconStyle) {
        PageIconStyle.ACCENT -> {
            iconBg = MaterialTheme.colorScheme.primaryContainer
            iconTint = MaterialTheme.colorScheme.onPrimaryContainer
        }
        PageIconStyle.PLAIN -> {
            iconBg = MaterialTheme.colorScheme.surfaceContainerHighest
            iconTint = MaterialTheme.colorScheme.onSurfaceVariant
        }
        PageIconStyle.FILLED -> {
            iconBg = MaterialTheme.colorScheme.primary
            iconTint = MaterialTheme.colorScheme.onPrimary
        }
    }
    Card(
        modifier = modifier.fillMaxWidth(),
        shape = pageStyle.cardShape,
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceContainerLow
        ),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(modifier = Modifier.padding(20.dp)) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier.padding(bottom = 16.dp)
            ) {
                Surface(
                    modifier = Modifier.size(40.dp),
                    shape = MaterialTheme.shapes.medium,
                    color = iconBg
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(
                            imageVector = icon,
                            contentDescription = null,
                            tint = iconTint,
                            modifier = Modifier.size(24.dp)
                        )
                    }
                }
                
                Spacer(modifier = Modifier.width(12.dp))
                
                Text(
                    text = title,
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.SemiBold,
                    color = MaterialTheme.colorScheme.onSurface
                )
            }
            
            content()
        }
    }
}'''
    ),
])

print("ALL PATCHES APPLIED OK")
PYEOF

echo ""
echo "== Done. New files: =="
echo "  $SRC/ui/components/PageStylePrefs.kt"
echo "  $SRC/ui/screens/PageStyleScreen.kt"
echo "== Patched: Navigation.kt, ModernDolbySettingsScreen.kt, ModernComponents.kt =="
echo "== .bak backups kept next to each patched file =="
