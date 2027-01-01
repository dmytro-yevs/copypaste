import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';

import 'dart:async';

import '../../modules/controller/module_view_services.dart';
import '../../modules/controller/modules_controller.dart';
import '../../modules/models/module_models.dart';
import '../../modules/view/module_settings_section.dart';

import 'package:flutter/foundation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/localization/app_language.dart';
import '../../../app/navigation/app_page_route.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_appearance.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_tooltip.dart';
import '../../../platform/desktop/desktop_visibility_controller.dart';
import '../../../platform/macos/macos_paste_access.dart';
import '../../../shared/adaptive_breakpoints.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/failure_toasts.dart';
import '../../../shared/state_view.dart';
import '../../history_import/repository/history_import_repository.dart';
import '../../applications/controller/application_directory.dart';
import '../../applications/repository/application_catalog.dart';
import '../controller/quick_paste_settings_controller.dart';
import '../controller/settings_controller.dart';
import '../controller/launch_at_login_controller.dart';
import '../controller/macos_paste_access_controller.dart';
import '../controller/settings_navigation_state.dart';
import '../controller/storage_maintenance_controller.dart';
import '../models/settings_models.dart';
import '../../../app/device_preferences.dart';
import '../../../app/window_material_controller.dart';
import '../../update/controller/app_update_controller.dart';
import 'sections/about_section.dart';
import 'sections/appearance_section.dart';
import 'sections/built_in_settings_section.dart';
import 'sections/clipboard_section.dart';
import 'sections/data_section.dart';
import 'sections/diagnostics_section.dart';
import 'sections/general_section.dart';
import 'sections/modules_section.dart';
import 'sections/notifications_section.dart';
import 'sections/privacy_section.dart';
import 'sections/quick_paste_section.dart';
import 'sections/shortcuts_section.dart';
import 'sections/sync_section.dart';
import 'settings_search_target.dart';
import 'settings_section.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.quickPaste,
    this.desktopVisibility,
    this.launchAtLogin,
    this.appUpdate,
    this.modules,
    this.onOpenAndroidCaptureSetup,
    this.onShowWelcomeTour,
    this.language,
    this.featureSections = const [],
    this.applications = const RuntimeApplicationCatalog(),
    this.moduleServices,
    this.devicePreferences,
    this.windowMaterial,
    this.appearance,
    this.storage,
    this.historyImport = const RuntimeHistoryImportRepository(),
    this.onClearHistory,
  });

  final SettingsController controller;
  final QuickPasteSettingsController? quickPaste;
  final DesktopVisibilityController? desktopVisibility;
  final LaunchAtLoginController? launchAtLogin;
  final AppUpdateController? appUpdate;
  final ModulesController? modules;
  final Future<void> Function()? onOpenAndroidCaptureSetup;
  final Future<void> Function()? onShowWelcomeTour;
  final AppLanguageController? language;
  final DevicePreferences? devicePreferences;
  final WindowMaterialController? windowMaterial;

  /// The theme mode and accent of every window.
  final AppAppearance? appearance;
  final StorageMaintenanceController? storage;

  /// Deletes every unpinned clip, offered in Settings > Data.
  final Future<bool> Function()? onClearHistory;

  /// Feature-owned section content, in the order it renders.
  final List<SettingsFeatureSection> featureSections;

  /// Applications the excluded applications list picks from and names.
  final ApplicationCatalog applications;

  /// Reads other clipboard managers' history and CopyPaste exports.
  final HistoryImportRepository historyImport;

  /// What module views use from the app; defaults to [applications] only.
  final ModuleViewServices? moduleServices;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _keys = SettingsTargetKeys();
  late final _applications = ApplicationDirectory(widget.applications);

  /// The macOS paste access row's state; null on other platforms.
  late final _pasteAccess = defaultTargetPlatform == TargetPlatform.macOS
      ? MacosPasteAccessController(MethodChannelMacosPasteAccessGateway())
      : null;

  /// The built-in sections, recreated with the widget.
  late Map<SettingsSectionId, BuiltInSettingsSection> _builtInSections;

  /// The relay address being typed, until it is saved.
  String? _relayDraft;
  final _detailRevision = ValueNotifier<int>(0);
  final _searchFocus = FocusNode();
  late final TextEditingController _searchController;
  Timer? _highlightTimer;

  SettingsSectionId get _selectedSection =>
      widget.controller.navigation.section;
  String get _searchQuery =>
      widget.controller.navigation.searchText.trim().toLowerCase();
  String? get _selectedTargetId =>
      widget.controller.navigation.selectedTargetId;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.controller.navigation.searchText,
    );
    _builtInSections = _createBuiltInSections();
    // The macOS setting decides whether capture is held.
    _pasteAccess?.addListener(() => widget.controller.refreshCapture());
    unawaited(_pasteAccess?.refresh());
  }

  @override
  void didUpdateWidget(SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _builtInSections = _createBuiltInSections();
  }

  String? _highlightedTargetId;

  /// Compact section pages open over the list; one may open another.
  int _compactRoutes = 0;
  bool get _compactRouteOpen => _compactRoutes > 0;

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _detailRevision.dispose();
    _pasteAccess?.dispose();
    super.dispose();
  }

  Map<SettingsSectionId, BuiltInSettingsSection> _createBuiltInSections() {
    final linuxDesktop = widget.quickPaste?.tracksLinuxIntegration == true
        ? widget.quickPaste
        : null;
    final sections = <BuiltInSettingsSection>[
      GeneralSettingsSection(
        keys: _keys,
        screen: context,
        controller: widget.controller,
        language: widget.language,
        launchAtLogin: widget.launchAtLogin,
        desktopVisibility: widget.desktopVisibility,
        devicePreferences: widget.devicePreferences,
        quickPaste: widget.quickPaste,
      ),
      AppearanceSettingsSection(
        keys: _keys,
        appearance: widget.appearance,
        windowMaterial: widget.windowMaterial,
      ),
      ClipboardSettingsSection(
        keys: _keys,
        screen: context,
        controller: widget.controller,
        onOpenAndroidCaptureSetup: widget.onOpenAndroidCaptureSetup,
        pasteAccess: _pasteAccess,
        linuxDesktop: linuxDesktop,
      ),
      PrivacySettingsSection(
        keys: _keys,
        screen: context,
        controller: widget.controller,
        applications: widget.applications,
        directory: _applications,
        linuxDesktop: linuxDesktop,
      ),
      QuickPasteSettingsSection(keys: _keys, quickPaste: widget.quickPaste),
      ShortcutsSettingsSection(keys: _keys, quickPaste: widget.quickPaste),
      SyncSettingsSection(
        keys: _keys,
        screen: context,
        controller: widget.controller,
        relayDraft: () => _relayDraft,
        onRelayDraftChanged: (value) {
          setState(() => _relayDraft = value);
          // The compact section page is its own route; setState does not
          // rebuild it.
          _detailRevision.value++;
        },
        onOpenModules: () => _openSection(SettingsSectionId.modules),
      ),
      NotificationsSettingsSection(keys: _keys, controller: widget.controller),
      DataSettingsSection(
        keys: _keys,
        screen: context,
        controller: widget.controller,
        historyImport: widget.historyImport,
        applications: _applications,
        storage: widget.storage,
        devicePreferences: widget.devicePreferences,
        onClearHistory: widget.onClearHistory,
      ),
      ModulesSettingsSection(
        keys: _keys,
        modules: widget.modules,
        services: _moduleServices,
      ),
      DiagnosticsSettingsSection(keys: _keys, controller: widget.controller),
      AboutSettingsSection(
        keys: _keys,
        screen: context,
        controller: widget.controller,
        appUpdate: widget.appUpdate,
        devicePreferences: widget.devicePreferences,
        onShowWelcomeTour: widget.onShowWelcomeTour,
      ),
    ];
    return {for (final section in sections) section.id: section};
  }

  @override
  Widget build(BuildContext context) {
    final visibility = widget.desktopVisibility;
    final content = FailureToasts(
      listenable: widget.controller,
      failure: () => widget.controller.failureMessage,
      // Rows that follow the desktop visibility or startup controllers
      // listen to them themselves; the navigation follows these.
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.controller, widget.modules]),
        builder: (context, _) => _loadedContent(() => _content(context)),
      ),
    );
    final startup = widget.launchAtLogin;
    final withStartup = startup == null
        ? content
        : FailureToasts(
            listenable: startup,
            failure: () => startup.error,
            child: content,
          );
    final pasteAccess = _pasteAccess;
    final withPasteAccess = pasteAccess == null
        ? withStartup
        : FailureToasts(
            listenable: pasteAccess,
            failure: () => pasteAccess.error,
            child: withStartup,
          );
    if (visibility == null) return withPasteAccess;
    return FailureToasts(
      listenable: visibility,
      failure: () => visibility.error,
      child: withPasteAccess,
    );
  }

  Widget _loadedContent(Widget Function() ready) =>
      switch (widget.controller.loadState) {
        SettingsLoadState.loading => const StateView.loading(),
        SettingsLoadState.error => StateView.error(
          title: context.l10n.settingsUnavailableTitle,
          message: widget.controller.errorMessage,
          onRetry: widget.controller.retry,
        ),
        SettingsLoadState.ready => ready(),
      };

  Widget _content(BuildContext context) {
    final selectedSection = _effectiveSelectedSection;
    // Sections list under their group headings; search results do not.
    final groups = _searchQuery.isEmpty ? _sectionGroups() : null;
    final targets = groups == null
        ? _searchResults()
        : [for (final (_, members) in groups) ...members];
    final noSearchResults = _searchQuery.isNotEmpty && targets.isEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSidebar =
            constraints.maxWidth >= AdaptiveBreakpoints.settingsNavigation;
        final content = _compactRouteOpen
            ? const SizedBox.shrink()
            : noSearchResults
            ? StateView.empty(
                title: context.l10n.settingsNoResultsTitle,
                message: context.l10n.settingsNoResultsMessage,
              )
            : _sectionContent(context, selectedSection);

        if (showSidebar) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: AppLayoutSize.settingsNavigationWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.sidebarSurface(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: AppTheme.settingsSearchPadding,
                        child: _searchField(),
                      ),
                      Expanded(
                        child: NavigationSidebar(
                          key: const ValueKey<String>(
                            'settings-navigation-sidebar',
                          ),
                          // The pane paints the background; a sidebar fill
                          // would cover the search field's focus ring.
                          padding: AppTheme.settingsNavigationPadding,
                          spacing: AppTheme.settingsNavigationSpacing,
                          labelSize: NavigationLabelSize.large,
                          selectedKey: _selectedNavigationKey(
                            targets,
                            selectedSection,
                          ),
                          onSelected: (key) =>
                              _selectNavigationTarget(key, targets),
                          children: [
                            if (groups == null)
                              for (final target in targets)
                                _navigationItem(target)
                            else
                              for (final (index, (group, members))
                                  in groups.indexed) ...[
                                SliverToBoxAdapter(
                                  child: _NavigationGroupHeading(
                                    key: ValueKey<String>(
                                      'settings-group-${group.name}',
                                    ),
                                    label: group.label,
                                    first: index == 0,
                                  ),
                                ),
                                for (final target in members)
                                  _navigationItem(target),
                              ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const VerticalDivider(),
              Expanded(child: content),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppTheme.settingsSearchPadding,
              child: _searchField(),
            ),
            Expanded(
              child: noSearchResults
                  ? Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.lg),
                      child: content,
                    )
                  : _compactNavigationList(
                      context,
                      groups ?? [(null, targets)],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _sectionContent(
    BuildContext context,
    SettingsSectionId selectedSection, {
    bool showHeading = true,
  }) {
    final controller = widget.controller;
    return SingleChildScrollView(
      key: PageStorageKey<String>('settings-${selectedSection.slug}-scroll'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.huge,
      ).add(EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayoutSize.settingsContentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (controller.healthNotice case final message?) ...[
                Alert(
                  leading: AppTheme.attentionAlertIcon(context),
                  title: Text(context.l10n.settingsAttentionTitle),
                  content: Text(message),
                  trailing: AppTooltip(
                    tooltip: (context) => TooltipContainer(
                      child: Text(context.l10n.commonDismiss),
                    ),
                    child: Semantics(
                      label: context.l10n.commonDismiss,
                      child: Button.ghost(
                        key: const ValueKey<String>('settings-error-dismiss'),
                        style: AppTheme.controlButtonStyle(
                          const ButtonStyle.ghostIcon(),
                        ),
                        onPressed: controller.clearMessages,
                        child: const AppIconFrame(child: Icon(LucideIcons.x)),
                      ),
                    ),
                  ),
                ),
                const Gap(AppSpacing.xxxl),
              ],
              _sectionBody(selectedSection, showHeading: showHeading),
            ],
          ),
        ),
      ),
    );
  }

  /// A section's own rows with the feature contributions to it.
  Widget _sectionBody(SettingsSectionId section, {required bool showHeading}) {
    if (section == SettingsSectionId.module) {
      return _withContributions(
        section,
        _moduleSection(showHeading: showHeading),
      );
    }
    final builtIn = _builtInSections[section];
    final own = builtIn?.build(
      context,
      _sectionScope,
      showHeading: showHeading,
    );
    if (builtIn == null || builtIn.sharesFrameWithContributions) {
      return _featureSection(section, showHeading: showHeading, leading: own);
    }
    return _withContributions(section, own!);
  }

  Widget _searchField() {
    return TextField(
      key: const ValueKey<String>('settings-search'),
      controller: _searchController,
      focusNode: _searchFocus,
      placeholder: Text(context.l10n.settingsSearchPlaceholder),
      onChanged: _updateSearch,
      // The icon slots would otherwise be empty focus scopes that stop Tab.
      skipInputFeatureFocusTraversal: true,
      features: const [
        InputFeature.leading(AppIconFrame(child: Icon(LucideIcons.search))),
        InputFeature.clear(),
      ],
    );
  }

  Widget _navigationItem(SettingsSearchTarget target) => NavigationItem(
    key: ValueKey<String>(target.widgetKey),
    style: AppTheme.settingsNavigationButtonStyle,
    selectedStyle: AppTheme.settingsNavigationSelectedButtonStyle,
    // The default marquee keeps a ticker running for as long as a label is
    // too long.
    overflow: NavigationOverflow.ellipsis,
    spacing: AppTheme.settingsNavigationIconSpacing,
    label: _navigationTargetLabel(target),
    child: AppIconFrame(
      size: AppIconSize.sm,
      child: Icon(target.icon, size: AppIconSize.sm),
    ),
  );

  /// [groups] without a heading list their targets alone.
  Widget _compactNavigationList(
    BuildContext context,
    List<(SettingsSectionGroup?, List<SettingsSearchTarget>)> groups,
  ) {
    return ListView(
      key: const ValueKey<String>('settings-category-list'),
      controller: PrimaryScrollController.maybeOf(context),
      primary: false,
      padding: AppTheme.settingsNavigationPadding.add(
        EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      ),
      children: [
        for (final (index, (group, targets)) in groups.indexed) ...[
          if (group != null)
            _NavigationGroupHeading(
              key: ValueKey<String>('settings-group-${group.name}'),
              label: group.label,
              first: index == 0,
            ),
          for (final (row, target) in targets.indexed) ...[
            if (row > 0)
              const Divider(theme: AppTheme.settingsNavigationDividerTheme),
            Button.ghost(
              key: ValueKey<String>('mobile-${target.widgetKey}'),
              style: AppTheme.settingsCategoryButtonStyle,
              alignment: Alignment.centerLeft,
              onPressed: () => _openCompactSection(context, target),
              child: Row(
                children: [
                  AppIconFrame(
                    size: AppIconSize.md,
                    child: Icon(target.icon, size: AppIconSize.md),
                  ),
                  const Gap(AppTheme.settingsNavigationIconSpacing),
                  Expanded(child: _navigationTargetLabel(target)),
                  const Gap(AppSpacing.sm),
                  const AppIconFrame(
                    size: AppIconSize.sm,
                    child: Icon(LucideIcons.chevronRight, size: AppIconSize.sm),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  /// Shows [section] as its navigation entry would, over an open compact
  /// page when there is one.
  void _openSection(SettingsSectionId section) {
    final target = SettingsSearchTarget(
      id: 'section-${section.slug}',
      section: section,
      label: section.label,
      description: section.description ?? '',
      targetKey: _keys.section(section),
    );
    if (_compactRouteOpen) {
      _openCompactSection(context, target);
    } else {
      _activateTarget(target);
    }
  }

  void _openCompactSection(BuildContext context, SettingsSearchTarget target) {
    _compactRoutes++;
    _activateTarget(target);
    final route = AppPageRoute<void>(
      disableAnimations: MediaQuery.disableAnimationsOf(context),
      settings: RouteSettings(name: 'settings/${target.section.slug}'),
      passive: () => mounted && _holdsNoInput(target.section),
      builder: (context) => AnimatedBuilder(
        animation: Listenable.merge([widget.controller, _detailRevision]),
        builder: (context, _) => Scaffold(
          headers: [
            AppBar(
              leading: [
                Semantics(
                  label: context.l10n.settingsBackToSettings,
                  child: Button.ghost(
                    key: const ValueKey<String>('settings-back'),
                    style: AppTheme.navigationIconButtonStyle,
                    onPressed: () => Navigator.of(context).pop(),
                    child: const AppIconFrame(
                      child: Icon(LucideIcons.arrowLeft),
                    ),
                  ),
                ),
              ],
              title: Text(target.sectionLabel),
            ),
            const Divider(),
          ],
          child: _loadedContent(
            () => _sectionContent(context, target.section, showHeading: false),
          ),
        ),
      ),
    );
    unawaited(Navigator.of(context).push<void>(route));
    unawaited(
      route.completed.then<void>((_) {
        if (!mounted) return;
        setState(() {
          _compactRoutes--;
          // The closed page's relay field no longer shows the draft.
          _relayDraft = null;
        });
      }),
    );
  }

  /// Whether [section] shows only built-in controls that apply immediately.
  /// Feature, module and shortcut-recording content may hold input.
  bool _holdsNoInput(SettingsSectionId section) =>
      _contributions(section).isEmpty &&
      section != SettingsSectionId.module &&
      !(_builtInSections[section]?.holdsInput ?? false);

  Widget _navigationTargetLabel(SettingsSearchTarget target) {
    if (!target.isSearchResult) return Text(target.label);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(target.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(
          target.sectionLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ).muted().textSmall(),
      ],
    );
  }

  SettingsSectionId get _effectiveSelectedSection =>
      _sectionAvailable(_selectedSection)
      ? _selectedSection
      : SettingsSectionId.clipboard;

  bool _sectionAvailable(SettingsSectionId section) {
    if (!section.availableOn(defaultTargetPlatform)) return false;
    if (section == SettingsSectionId.module) return _moduleSections.isNotEmpty;
    final hasContributions = _contributions(section).isNotEmpty;
    return _builtInSections[section]?.isAvailable(
          hasContributions: hasContributions,
        ) ??
        hasContributions;
  }

  Iterable<SettingsFeatureSection> _contributions(SettingsSectionId section) =>
      widget.featureSections.where(
        (contribution) => contribution.section == section,
      );

  SettingsSectionScope get _sectionScope =>
      SettingsSectionScope(highlightedTargetId: _highlightedTargetId);

  /// Appends feature contributions after a built-in section's content.
  Widget _withContributions(SettingsSectionId section, Widget content) {
    final contributions = _contributions(section).toList(growable: false);
    if (contributions.isEmpty) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        content,
        for (final contribution in contributions) ...[
          const Gap(AppSpacing.xxxl),
          contribution.builder(context, _sectionScope),
        ],
      ],
    );
  }

  /// A section the feature contributions make up, after any [leading] rows.
  Widget _featureSection(
    SettingsSectionId section, {
    required bool showHeading,
    Widget? leading,
  }) {
    final contributions = _contributions(section).toList(growable: false);
    return SettingsSection(
      key: _keys.section(section),
      title: section.label,
      description: section.description,
      showHeading: showHeading,
      icon: section.icon,
      groupContent: false,
      children: [
        if (leading != null) ...[leading, const Gap(AppSpacing.xxxl)],
        for (var i = 0; i < contributions.length; i++) ...[
          if (i > 0) const Gap(AppSpacing.xxxl),
          contributions[i].builder(context, _sectionScope),
        ],
      ],
    );
  }

  ModuleViewServices get _moduleServices =>
      widget.moduleServices ??
      ModuleViewServices(applications: widget.applications);

  /// Enabled modules with a settings surface, each its own section.
  List<InstalledModule> get _moduleSections => [
    for (final module
        in widget.modules?.activeModules ?? const <InstalledModule>[])
      if (module.surfaces.settings != null) module,
  ];

  /// The selected module section, or the first while none is.
  InstalledModule? get _selectedModule {
    final modules = _moduleSections;
    final id = widget.controller.navigation.moduleId;
    return modules.where((module) => module.id == id).firstOrNull ??
        modules.firstOrNull;
  }

  Widget _moduleSection({required bool showHeading}) {
    final module = _selectedModule!;
    return KeyedSubtree(
      key: _keys.section(SettingsSectionId.module),
      child: ModuleSettingsSection(
        key: ValueKey<String>('module-section-${module.id}'),
        modules: widget.modules!,
        module: module,
        services: _moduleServices,
        showHeading: showHeading,
      ),
    );
  }

  List<SettingsSearchTarget> _searchResults() => _searchTargets()
      .where((target) => target.matches(_searchQuery))
      .toList(growable: false);

  /// The listed sections under their headings; a group with none is left out.
  List<(SettingsSectionGroup, List<SettingsSearchTarget>)> _sectionGroups() {
    return [
      for (final group in SettingsSectionGroup.values)
        if (_sectionTargets(group.sections) case final targets
            when targets.isNotEmpty)
          (group, targets),
    ];
  }

  List<SettingsSearchTarget> _sectionTargets(
    Iterable<SettingsSectionId> sections,
  ) {
    return [
      for (final section in sections)
        if (section == SettingsSectionId.module)
          for (final module in _moduleSections)
            SettingsSearchTarget(
              id: 'section-${section.slug}-${module.id}',
              section: section,
              label: module.title,
              description: module.description,
              targetKey: _keys.section(section),
              moduleId: module.id,
              moduleIcon: moduleSettingsIcon(module),
            )
        else if (_sectionAvailable(section))
          SettingsSearchTarget(
            id: 'section-${section.slug}',
            section: section,
            label: section.label,
            description: section.description ?? '',
            targetKey: _keys.section(section),
          ),
    ];
  }

  /// The rows of every listed section, in navigation order: a section's own
  /// rows first, then those its feature contributions add.
  List<SettingsSearchTarget> _searchTargets() {
    return [
      for (final group in SettingsSectionGroup.values)
        for (final section in group.sections)
          if (_sectionAvailable(section)) ...[
            ...?_builtInSections[section]?.searchTargets(context),
            for (final contribution in _contributions(section))
              ...contribution.searchTargets(context),
          ],
    ];
  }

  Key? _selectedNavigationKey(
    List<SettingsSearchTarget> targets,
    SettingsSectionId selectedSection,
  ) {
    final selected = _selectedTarget(targets, selectedSection);
    return selected == null ? null : ValueKey<String>(selected.widgetKey);
  }

  SettingsSearchTarget? _selectedTarget(
    List<SettingsSearchTarget> targets,
    SettingsSectionId selectedSection,
  ) {
    final moduleId = _selectedModule?.id;
    for (final target in targets) {
      if (_searchQuery.isEmpty &&
          target.section == selectedSection &&
          (target.moduleId == null || target.moduleId == moduleId)) {
        return target;
      }
      if (_searchQuery.isNotEmpty && target.id == _selectedTargetId) {
        return target;
      }
    }
    return null;
  }

  void _selectNavigationTarget(Key? key, List<SettingsSearchTarget> targets) {
    for (final target in targets) {
      if (key == ValueKey<String>(target.widgetKey)) {
        _activateTarget(target);
        return;
      }
    }
  }

  void _activateTarget(SettingsSearchTarget target) {
    _searchFocus.unfocus();
    final highlight = target.isSearchResult;
    _highlightTimer?.cancel();
    setState(() {
      widget.controller.navigation.select(
        target.section,
        targetId: highlight ? target.id : null,
        moduleId: target.moduleId,
      );
      _highlightedTargetId = highlight ? target.id : null;
    });
    if (!highlight) return;
    _highlightTimer = Timer(AppMotion.settingsHighlightHold, () {
      if (!mounted || _highlightedTargetId != target.id) return;
      setState(() => _highlightedTargetId = null);
      _detailRevision.value++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_scrollTo(target.targetKey));
    });
  }

  void _updateSearch(String value) {
    setState(() {
      widget.controller.navigation.search(value);
    });
  }

  Future<void> _scrollTo(GlobalKey key) async {
    final target = key.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: AppMotion.resolve(context, AppMotion.standard),
      curve: AppMotion.enterCurve,
      alignment: 0,
    );
  }
}

/// A heading over a group of sections in settings navigation.
class _NavigationGroupHeading extends StatelessWidget {
  const _NavigationGroupHeading({
    super.key,
    required this.label,
    required this.first,
  });

  final String label;

  /// The first heading sits closer to the search field above it.
  final bool first;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppTheme.fieldContentInset,
        end: AppTheme.fieldContentInset,
        top: first ? AppSpacing.xs : AppSpacing.lg,
        bottom: AppSpacing.xs,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ).xSmall().semiBold().muted(),
    ),
  );
}
