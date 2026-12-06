import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../features/content_rules/controller/content_rules_controller.dart';
import '../features/content_rules/view/content_rules_search_targets.dart';
import '../features/diagnostics/controller/diagnostics_controller.dart';
import '../features/diagnostics/view/diagnostics_settings_view.dart';
import '../features/modules/controller/module_view_services.dart';
import '../features/modules/controller/modules_controller.dart';
import '../features/modules/view/module_settings_section.dart';
import '../features/paste_queue/controller/paste_queue_controller.dart';
import '../features/paste_queue/controller/paste_queue_shortcuts_controller.dart';
import '../features/paste_queue/view/paste_queue_header_action.dart';
import '../features/paste_queue/view/paste_queue_settings_view.dart';
import '../features/quick_access/controller/quick_access_controller.dart';
import '../features/quick_access/view/quick_access_settings_section.dart';
import '../features/settings/controller/settings_navigation_state.dart';
import '../features/settings/view/settings_search_target.dart';
import '../features/transforms/controller/transforms_settings_controller.dart';
import '../features/transforms/view/transforms_settings_view.dart';
import '../features/tray/controller/tray_menu_controller.dart';
import '../features/tray/models/tray_menu_model.dart';
import '../features/tray/view/tray_settings_view.dart';
import '../platform/desktop/global_shortcut.dart';
import '../shared/ignored_failure.dart';

/// The main window's feature controllers that outlive any one destination:
/// the paste queue, the settings-backed features and the tray's feature rows. They are created with the runtime connection and
/// released with it; each loads its data only while a view needs it.
class AppFeatures {
  AppFeatures({
    required this.pasteQueue,
    required this.transforms,
    required this.contentRules,
    required this.diagnostics,
    required this.openSettings,
    this.pasteQueueShortcuts,
    this.quickAccess,
    this.tray,
    this.modules,
    this.moduleServices = const ModuleViewServices(),
    this.openModuleSettings,
    bool Function()? capturePaused,
  }) {
    final queueSettings = PasteQueueSettingsContribution(
      pasteQueue,
      shortcuts: pasteQueueShortcuts,
    );
    pasteQueueSettingsSection = queueSettings.section;
    // Contributions own the GlobalKeys settings search scrolls to, so they
    // are built once rather than on every rebuild of the app.
    settingsSections = List.unmodifiable([
      if (tray case final tray?) TraySettingsContribution(tray).section,
      contentRulesSettingsSection(
        contentRules,
        onOpenPrivacy: () => openSettings(SettingsSectionId.privacy),
      ),
      queueSettings.feature,
      ?queueSettings.shortcutsFeature,
      if (quickAccess case final quickAccess?)
        quickAccessSettingsSection(
          controller: quickAccess,
          capturePaused: capturePaused ?? () => false,
        ),
      transformsSettingsSection(transforms),
      diagnosticsSettingsSection(diagnostics),
    ]);
  }

  final PasteQueueController pasteQueue;
  final PasteQueueShortcutsController? pasteQueueShortcuts;
  final TransformsSettingsController transforms;
  final ContentRulesController contentRules;
  final DiagnosticsController diagnostics;

  /// Android only.
  final QuickAccessController? quickAccess;

  /// Desktops with a tray or menu-bar menu only.
  final TrayMenuController? tray;

  /// Shows Settings at the given section.
  final ValueChanged<SettingsSectionId> openSettings;

  /// Modules whose tray actions the tray lists.
  final ModulesController? modules;

  /// What module views in Settings use from the app.
  final ModuleViewServices moduleServices;

  /// Shows the Settings section of a module.
  final ValueChanged<String>? openModuleSettings;

  /// Where the paste queue settings live on this platform.
  late final SettingsSectionId pasteQueueSettingsSection;

  late final List<SettingsFeatureSection> settingsSections;

  /// The header control, which also opens the queue drawer for the tray.
  final pasteQueueAction = GlobalKey<PasteQueueHeaderActionState>(
    debugLabel: 'paste-queue-action',
  );

  /// The Quick Paste shortcut as the tray shows it; null while it is off.
  final quickPasteShortcut = ValueNotifier<String?>(null);
  List<TrayModuleEntry>? _trayModules;
  bool _started = false;
  bool _disposed = false;

  /// Work that must finish before the presentation may be released.
  bool get busy =>
      pasteQueue.deliveryInFlight ||
      (pasteQueueShortcuts?.busy ?? false) ||
      transforms.busy ||
      contentRules.busy ||
      diagnostics.busy ||
      (quickAccess?.busy ?? false);

  /// Loads the queue, registers its shortcuts and feeds the tray's rows.
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    await pasteQueue.start();
    if (_disposed) return;
    final tray = this.tray;
    if (tray != null) {
      pasteQueue.trayStatus.addListener(_syncTrayQueue);
      modules?.addListener(_syncTrayModules);
      try {
        await Future.wait([
          tray.start(),
          _syncTrayModules(),
          tray.setPasteQueueHandler(openPasteQueue),
          tray.setContentRulesHandler(
            () => openSettings(SettingsSectionId.rules),
          ),
          tray.setPasteQueue(pasteQueue.trayStatus.value),
        ]);
      } catch (_) {
        // The tray is optional; the paste-queue shortcuts still register.
      }
    }
    if (_disposed) return;
    await pasteQueueShortcuts?.start();
  }

  /// Opens the queue drawer; a presentation released while hidden is
  /// rebuilt first, so the drawer opens after that frame.
  void openPasteQueue() {
    final action = pasteQueueAction.currentState;
    if (action != null) {
      unawaited(action.open());
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) unawaited(pasteQueueAction.currentState?.open());
    });
  }

  /// Shows the Quick Paste shortcut on the tray's Open Quick Paste item.
  /// [description] is the trigger a Linux portal confirmed, when it did.
  void showQuickPasteShortcut(
    DesktopShortcut? shortcut, {
    String? description,
  }) {
    final text =
        description ??
        (shortcut == null ? null : desktopShortcutText(shortcut));
    if (_disposed || text == quickPasteShortcut.value) return;
    quickPasteShortcut.value = text;
    unawaited(
      tray
          ?.setQuickPasteShortcut(text)
          .ignoreFailure('setting the tray shortcut'),
    );
  }

  Future<void> _syncTrayModules() async {
    final tray = this.tray;
    final modules = this.modules;
    if (tray == null || modules == null || _disposed) return;
    final entries = [
      for (final module in modules.activeModules)
        for (final action in module.surfaces.trayActions)
          TrayModuleEntry(
            moduleId: module.id,
            actionId: action.id,
            title: action.title,
            icon: moduleSettingsIcon(module),
          ),
    ];
    if (listEquals(entries, _trayModules)) return;
    _trayModules = entries;
    await tray
        .setModuleActions(entries, _runModuleAction)
        .ignoreFailure('setting the tray module actions');
  }

  /// Opens the module's settings section with the action's view in a
  /// drawer over it.
  void _runModuleAction(String moduleId, String actionId) {
    final modules = this.modules;
    final module = modules?.installedModule(moduleId);
    final action = module?.surfaces.trayActions
        .where((action) => action.id == actionId)
        .firstOrNull;
    if (modules == null || action == null) return;
    modules.requestDrawer(
      ModuleDrawerRequest(
        moduleId: moduleId,
        command: action.command,
        title: action.title,
      ),
    );
    openModuleSettings?.call(moduleId);
  }

  void _syncTrayQueue() {
    if (_disposed) return;
    unawaited(
      tray
          ?.setPasteQueue(pasteQueue.trayStatus.value)
          .ignoreFailure('setting the tray paste queue'),
    );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    pasteQueue.trayStatus.removeListener(_syncTrayQueue);
    modules?.removeListener(_syncTrayModules);
    pasteQueueShortcuts?.dispose();
    quickAccess?.dispose();
    transforms.dispose();
    contentRules.dispose();
    diagnostics.dispose();
    quickPasteShortcut.dispose();
    final tray = this.tray;
    try {
      if (tray != null) {
        // The menu outlives a runtime restart; its rows must not point here.
        await Future.wait([
          tray.setModuleActions(const [], null),
          tray.setPasteQueueHandler(null),
          tray.setContentRulesHandler(null),
          tray.setPasteQueue(null),
          tray.setQuickPasteShortcut(null),
        ]);
        await tray.dispose();
      }
    } finally {
      pasteQueue.dispose();
    }
  }
}

/// [shortcut] as the platform writes it: ⌃⌥⇧⌘V on macOS, Ctrl+Alt+Shift+V
/// on Windows and Linux.
String desktopShortcutText(
  DesktopShortcut shortcut, {
  TargetPlatform? platform,
}) {
  final macOS = (platform ?? defaultTargetPlatform) == TargetPlatform.macOS;
  final windows = (platform ?? defaultTargetPlatform) == TargetPlatform.windows;
  final modifiers = [
    for (final modifier in _modifierOrder)
      if (shortcut.modifiers.contains(modifier))
        switch (modifier) {
          DesktopShortcutModifier.control => macOS ? '⌃' : 'Ctrl',
          DesktopShortcutModifier.alt => macOS ? '⌥' : 'Alt',
          DesktopShortcutModifier.shift => macOS ? '⇧' : 'Shift',
          DesktopShortcutModifier.meta =>
            macOS
                ? '⌘'
                : windows
                ? 'Win'
                : 'Super',
        },
  ];
  final label = shortcut.displayKeys.last.keyLabel.trim();
  final key = label.isEmpty ? shortcut.key.debugName ?? '' : label;
  return macOS ? '${modifiers.join()}$key' : [...modifiers, key].join('+');
}

const _modifierOrder = [
  DesktopShortcutModifier.control,
  DesktopShortcutModifier.alt,
  DesktopShortcutModifier.shift,
  DesktopShortcutModifier.meta,
];
