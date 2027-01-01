import 'dart:async';
import 'dart:io';

import 'app/localization/app_language.dart';
import 'l10n/l10n.dart';

import 'platform/accessibility_display.dart';
import 'platform/lifecycle/application_restarter.dart';

import 'features/app_lock/controller/app_lock_controller.dart';
import 'features/app_lock/repository/app_lock_repository.dart';
import 'features/modules/controller/module_prompt_controller.dart';
import 'features/modules/repository/runtime_module_prompts_repository.dart';
import 'features/modules/repository/system_module_prompt_notifier.dart';
import 'features/modules/controller/modules_controller.dart';
import 'features/modules/controller/module_app_update_preparer.dart';
import 'features/modules/repository/module_update_stager.dart';
import 'features/modules/controller/module_view_services.dart';
import 'features/modules/repository/file_selector_module_file_saver.dart';
import 'features/modules/repository/module_text_delivery.dart';
import 'features/modules/repository/runtime_modules_repository.dart';
import 'features/modules/repository/file_selector_module_input_picker.dart';
import 'features/modules/repository/github_module_marketplace_repository.dart';
import 'platform/modules/module_marketplace_platform.dart';
import 'platform/modules/android_module_access.dart';
import 'platform/android/local_network_permission.dart';

import 'features/transfers/file_operations_controller.dart';
import 'features/transfers/runtime_file_operations_repository.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'app/app.dart';
import 'app/app_features.dart';
import 'app/ui_memory_controller.dart';
import 'app/resource_policy.dart';
import 'platform/lifecycle/application_visibility.dart';
import 'app/navigation/navigation.dart';
import 'app/navigation/settings_presentation_lifecycle.dart';
import 'app/shell/macos_window_header.dart';
import 'app/theme/app_appearance.dart';
import 'app/theme/app_motion.dart';
import 'app/theme/app_theme.dart';
import 'features/content_rules/controller/content_rules_controller.dart';
import 'features/content_rules/repository/runtime_content_rule_repository.dart';
import 'features/diagnostics/controller/diagnostics_controller.dart';
import 'features/diagnostics/repository/diagnostics_repository.dart';
import 'features/devices/admission_acknowledgements.dart';
import 'features/devices/devices.dart';
import 'features/notifications/notifications_controller.dart';
import 'platform/notifications/pairing_notification_port.dart';
import 'features/devices/flutter_rust_devices_gateway.dart';
import 'features/history/controller/history_controller.dart';
import 'features/history/controller/history_module_actions.dart';
import 'features/history/controller/secret_access.dart';
import 'features/history/repository/runtime_secret_access_repository.dart';
import 'features/history/controller/history_ocr_controller.dart';
import 'features/history/repository/file_selector_history_file_downloader.dart';
import 'platform/files/history_file_picker.dart';
import 'platform/files/runtime_data_directory.dart';
import 'platform/files/temporary_artifacts.dart';
import 'platform/system_accent.dart';
import 'features/history/repository/recent_searches_store.dart';
import 'features/history/repository/runtime_history_repository.dart';
import 'features/history/repository/temporary_history_image_input.dart';
import 'features/onboarding/controller/devices_onboarding_pairing.dart';
import 'features/onboarding/controller/onboarding_controller.dart';
import 'features/onboarding/controller/platform_onboarding_setup.dart';
import 'features/onboarding/view/onboarding_screen.dart';
import 'features/paste_queue/controller/paste_queue_controller.dart';
import 'features/paste_queue/controller/paste_queue_shortcuts_controller.dart';
import 'features/paste_queue/repository/paste_queue_shortcuts_store.dart';
import 'features/paste_queue/repository/runtime_paste_queue_repository.dart';
import 'features/paste_queue/repository/system_paste_queue_notifier.dart';
import 'features/quick_access/controller/quick_access_controller.dart';
import 'features/quick_paste/quick_paste_app.dart';
import 'features/quick_paste/quick_paste_controller.dart';
import 'features/quick_paste/repository/runtime_quick_paste_delivery_repository.dart';
import 'features/transforms/controller/transforms_settings_controller.dart';
import 'features/transforms/repository/runtime_transform_repository.dart';
import 'features/transforms/repository/transform_recents_store.dart';
import 'features/transforms/repository/transform_repository.dart';
import 'features/tray/controller/tray_menu_controller.dart';
import 'platform/security/device_authenticator.dart';
import 'platform/security/screenshot_protection.dart';
import 'features/settings/controller/quick_paste_settings_controller.dart';
import 'features/settings/controller/settings_navigation_state.dart';
import 'features/settings/controller/settings_controller.dart';
import 'features/settings/controller/launch_at_login_controller.dart';
import 'platform/startup/launch_at_login.dart';
import 'features/settings/repository/file_selector_settings_file_picker.dart';
import 'features/settings/repository/quick_paste_preferences_store.dart';
import 'features/settings/repository/runtime_settings_repository.dart';
import 'features/settings/controller/storage_maintenance_controller.dart';
import 'features/settings/repository/storage_maintenance_repository.dart';
import 'app/device_preferences.dart';
import 'features/update/controller/app_update_runtime_log.dart';
import 'app/window_material_controller.dart';
import 'features/update/update.dart';
import 'generated/frb_generated.dart';
import 'generated/api/runtime.dart' as runtime;
import 'generated/api/storage.dart' as runtime_storage;
import 'platform/desktop/desktop_window_bootstrap.dart';
import 'platform/desktop/desktop_window_controller.dart';
import 'platform/desktop/global_shortcut.dart';
import 'platform/android/android_quick_access_gateway.dart';
import 'platform/clipboard/linux_clipboard_binding.dart';
import 'platform/desktop/quick_paste_host.dart';
import 'platform/desktop/window_material.dart';
import 'shared/error_text.dart';
import 'shared/preference_toggle.dart';
import 'platform/pairing/pairing_presentation.dart';
import 'platform/permissions/linux_integration.dart';
import 'platform/update/app_update_platform.dart';
import 'shared/runtime_event_service.dart';
import 'shared/state_view.dart';
import 'shared/uncaught_errors.dart';
import 'shared/ignored_failure.dart';

Future<void> main([List<String> arguments = const []]) async {
  if (Platform.isLinux && arguments.contains('--copypaste-quick-paste')) {
    await quickPasteMain();
    return;
  }
  initializeWidgetsBinding();
  UncaughtErrorReporter().install();
  await AppResourcePolicy.configure();
  AppMotion.configureLibrary();
  await RustLib.init();
  final devicePreferences = DevicePreferences();
  await devicePreferences.load();
  final desktopWindow = await initializeDesktopWindow(
    startHidden:
        devicePreferences.startInBackground.value &&
        await launchedAtLogin(arguments),
  );
  final appearance = AppAppearance(
    themeMode: devicePreferences.themeMode,
    accent: devicePreferences.accent,
    systemAccent: MethodChannelSystemAccentHost(),
    accessibilityDisplay: MethodChannelAccessibilityDisplayHost(),
  );
  await appearance.start();
  final windowMaterial = _startWindowMaterial(
    devicePreferences.windowGlass,
    appearance: devicePreferences.themeMode,
  );
  final language = await _initializeLanguage();
  runApp(
    CopyPasteRoot(
      desktopWindow: desktopWindow,
      language: language,
      devicePreferences: devicePreferences,
      appearance: appearance,
      windowMaterial: windowMaterial,
      appUpdateController: AppUpdateController(
        downloadInBackground: devicePreferences.downloadUpdatesInBackground,
        onPhase: recordAppUpdatePhase,
        repository: GitHubAppUpdateRepository(
          temporaryDirectory: getTemporaryDirectory,
        ),
        platform: MethodChannelAppUpdatePlatform(),
        restart: const ApplicationRestarter().restart,
        prepareModules: ModuleAppUpdatePreparer(
          installed: RuntimeModulesRepository(),
          marketplace: (version) => GitHubModuleMarketplaceRepository(
            temporaryDirectory: getTemporaryDirectory,
            currentTarget: () =>
                ModuleMarketplacePlatform().currentTarget(appVersion: version),
          ),
          stager: RuntimeModuleUpdateStager(),
        ).prepare,
      ),
    ),
  );
}

@pragma('vm:entry-point')
Future<void> quickPasteMain() async {
  initializeWidgetsBinding();
  // Each engine has its own handlers.
  UncaughtErrorReporter().install();
  await AppResourcePolicy.configure();
  AppMotion.configureLibrary();
  await RustLib.init();
  final host = MethodChannelQuickPasteContextHost();
  if (Platform.isLinux) {
    await runtime.attachDesktopRuntime(endpoint: await host.runtimeEndpoint());
  }
  final confirmSingleDelete = DevicePreferences.confirmSingleDeletePreference();
  QuickPasteController createController() {
    final repository = RuntimeHistoryRepository();
    final modules = ModulesController(
      repository: RuntimeModulesRepository(),
      marketplace: GitHubModuleMarketplaceRepository(
        temporaryDirectory: getTemporaryDirectory,
        currentTarget: ModuleMarketplacePlatform().currentTarget,
      ),
    );
    return QuickPasteController(
      repository: repository,
      fileOperations: FileOperationsController(
        const RuntimeFileOperationsRepository(),
      ),
      disposeRepository: () async {
        modules.dispose();
        await repository.dispose();
      },
      preferencesStore: SharedPreferencesQuickPastePreferencesStore(),
      host: host,
      fileDownloader: const FileSelectorHistoryFileDownloader(),
      ocr: HistoryOcrController(
        copyText: repository.copyText,
        modules: modules,
        imageInput: TemporaryHistoryImageInput(repository: repository),
      ),
      initializeInspector: modules.initialize,
      modules: RuntimeModulesRepository(),
      moduleDelivery: const RuntimeModuleTextDelivery(),
      transforms: RuntimeTransformRepository(),
      transformRecents: SharedPreferencesTransformRecentsStore(),
      delivery: const RuntimeQuickPasteDeliveryRepository(),
      authenticator: MethodChannelDeviceAuthenticator(),
      confirmSingleDelete: confirmSingleDelete,
      createQueue: (hideWindow) {
        final queue = PasteQueueController(
          repository: RuntimePasteQueueRepository(),
          pasteHost: host,
          requestAccessibility: host.requestAccessibility,
          hideWindow: () async {
            await hideWindow();
            return true;
          },
        );
        unawaited(
          SharedPreferencesPasteQueueShortcutsStore().read().then(
            (preferences) => queue.pasteNextStyle = preferences.pasteNextStyle,
            onError: (Object _) {},
          ),
        );
        return queue;
      },
    );
  }

  final language = await _initializeLanguage();
  // Each presentation starts a new engine, so it reads the current theme.
  final themeMode = DevicePreferences.themeModePreference();
  final appearance = AppAppearance(
    themeMode: themeMode,
    accent: DevicePreferences.accentPreference(),
    systemAccent: MethodChannelSystemAccentHost(),
    accessibilityDisplay: MethodChannelAccessibilityDisplayHost(),
  );
  await Future.wait([appearance.start(), confirmSingleDelete.load()]);
  final controller = createController();
  runApp(
    QuickPasteApp(
      controller: controller,
      appLock: AppLockController(
        repository: const RuntimeAppLockRepository(),
        authenticator: MethodChannelDeviceAuthenticator(),
        visible: QuickPastePresentation(controller),
      ),
      language: language,
      appearance: appearance,
      windowMaterial: _startWindowMaterial(
        PreferenceToggle(DevicePreferences.windowGlassKey, defaultValue: true),
        appearance: themeMode,
      ),
    ),
  );
}

/// Desktop windows only; Android surfaces stay opaque.
WindowMaterialController? _startWindowMaterial(
  PreferenceToggle preference, {
  ValueListenable<ThemeMode>? appearance,
}) {
  if (!Platform.isMacOS && !Platform.isWindows && !Platform.isLinux) {
    return null;
  }
  final controller = WindowMaterialController(
    preference: preference,
    appearance: appearance,
    host: MethodChannelWindowMaterialHost(),
  );
  unawaited(controller.start());
  return controller;
}

Future<AppLanguageController> _initializeLanguage() async {
  final language = AppLanguageController(
    store: SharedPreferencesAppLanguageStore(),
    platform: const MethodChannelAppLanguagePlatform(),
  );
  await language.initialize();
  return language;
}

const _pairingLinksChannel = MethodChannel('com.copypaste.app/pairing_links');

Future<void> _startRuntimeProcess() async {
  if (Platform.isAndroid) {
    await runtime.runtimeStatus();
    return;
  }
  if (!Platform.isMacOS && !Platform.isWindows && !Platform.isLinux) return;
  final daemon = desktopDaemonExecutable();
  if (!await daemon.exists()) {
    throw StateError('The CopyPaste runtime helper is unavailable.');
  }
  final dataDir = await runtimeDataDirectory();
  await runtime.startDesktopRuntime(
    daemonExecutable: daemon.path,
    dataDir: dataDir.path,
  );
}

enum _RuntimeState { idle, starting, ready, failed }

/// Owns process-wide application state and the immutable desktop controller.
class CopyPasteRoot extends StatefulWidget {
  const CopyPasteRoot({
    super.key,
    this.desktopWindow,
    this.onboardingController,
    this.appUpdateController,
    this.runtimeEnabled = true,
    this.language,
    this.devicePreferences,
    this.appearance,
    this.windowMaterial,
  });

  final DesktopWindowController? desktopWindow;
  final DevicePreferences? devicePreferences;

  /// The theme mode and accent; the defaults without one.
  final AppAppearance? appearance;
  final WindowMaterialController? windowMaterial;
  final AppLanguageController? language;
  final OnboardingController? onboardingController;
  final AppUpdateController? appUpdateController;
  final bool runtimeEnabled;

  @override
  State<CopyPasteRoot> createState() => _CopyPasteRootState();
}

class _CopyPasteRootState extends State<CopyPasteRoot> {
  final _startupGateway = platformLaunchAtLoginGateway();
  late final _launchAtLogin = LaunchAtLoginController(_startupGateway);
  late final AppNavigationController _navigation = AppNavigationController();
  late final DesktopWindowController? _desktopWindow = widget.desktopWindow;
  late final AppUpdateController? _appUpdateController =
      widget.appUpdateController;
  RuntimeHistoryRepository? _historyRepository;
  HistoryController? _historyController;
  FlutterRustDevicesGateway? _devicesGateway;
  DevicesController? _devicesController;
  NotificationsController? _notifications;
  QuickPasteSettingsController? _quickPasteSettings;
  int? _captureRevision;
  MethodChannelQuickPasteWindowHost? _quickPasteHost;
  DesktopShortcutRegistrar? _shortcutRegistrar;
  AppFeatures? _features;
  SettingsController? _settingsController;
  StorageMaintenanceController? _storage;
  AppLockController? _appLock;
  ModulesController? _modulesController;

  /// What module views in this window use from the app.
  late final _moduleServices = ModuleViewServices(
    authenticator: MethodChannelDeviceAuthenticator(),
    fileSaver: const FileSelectorModuleFileSaver(),
    delivery: const RuntimeModuleTextDelivery(),
  );
  ModulePromptController? _modulePrompts;
  OnboardingController? _onboarding;
  bool _ownsOnboarding = false;
  bool _onboardingReady = false;
  _RuntimeState _runtimeState = _RuntimeState.idle;
  String? _runtimeFailureMessage;
  String? _pendingPairingUri;
  final _rootNavigatorKey = GlobalKey<NavigatorState>();
  final _temporaryArtifacts = TemporaryArtifactCleanup();
  late final ApplicationVisibility _visibility;
  late final SettingsPresentationLifecycle _settingsPresentation;
  late final UiMemoryController _uiMemory;

  @override
  void initState() {
    super.initState();
    widget.language?.addListener(_languageChanged);
    unawaited(_launchAtLogin.refresh());
    if (widget.runtimeEnabled) unawaited(_temporaryArtifacts.run());
    _visibility = ApplicationVisibility(
      windowVisible: _desktopWindow?.isVisible,
    );
    _visibility.addListener(_presentationVisibilityChanged);
    _settingsPresentation = SettingsPresentationLifecycle(
      navigation: _navigation,
      visible: _visibility,
      setActive: (active) => _settingsController?.setPresentationActive(active),
    );
    _uiMemory = UiMemoryController(
      visible: _visibility,
      canSuspend: _canSuspendPresentation,
      beforeSuspend: _navigation.dismissPassiveOverlays,
      startHidden: _desktopWindow?.startHidden ?? false,
    )..addListener(_memoryStateChanged);
    _pairingLinksChannel.setMethodCallHandler(_handlePairingLinkCall);
    unawaited(_takePendingPairingLink());
    if (!Platform.isMacOS) {
      _desktopWindow?.setBeforeQuit(_prepareForTermination);
    }
    if (widget.runtimeEnabled) {
      _desktopWindow?.setReleaseRuntime(_releaseDesktopRuntime);
    }
    _desktopWindow?.setOpenSettings(() {
      _navigation.selectDestination(AppDestination.settings);
    });
    _configureOnboarding();
    unawaited(_appUpdateController?.initialize());
    if (widget.runtimeEnabled) {
      unawaited(_startRuntime());
    } else {
      _runtimeState = _RuntimeState.ready;
    }
  }

  @override
  void didUpdateWidget(covariant CopyPasteRoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(
      oldWidget.desktopWindow == widget.desktopWindow,
      'CopyPasteRoot cannot replace its process-wide desktop window controller.',
    );
    assert(
      oldWidget.onboardingController == widget.onboardingController,
      'CopyPasteRoot cannot replace its onboarding controller.',
    );
    assert(
      oldWidget.appUpdateController == widget.appUpdateController,
      'CopyPasteRoot cannot replace its process-wide update controller.',
    );
  }

  @override
  void dispose() {
    widget.language?.removeListener(_languageChanged);
    _uiMemory.removeListener(_memoryStateChanged);
    _uiMemory.dispose();
    _visibility.removeListener(_presentationVisibilityChanged);
    _settingsPresentation.dispose();
    _visibility.dispose();
    _launchAtLogin.dispose();
    _pairingLinksChannel.setMethodCallHandler(null);
    _desktopWindow?.setOpenSettings(null);
    _desktopWindow?.setReleaseRuntime(null);
    if (_ownsOnboarding) _onboarding?.dispose();
    _navigation.dispose();
    _appUpdateController?.dispose();
    unawaited(_prepareForTermination());
    _disposeDesktopWindow(_desktopWindow);
    super.dispose();
  }

  bool _canSuspendPresentation() =>
      _runtimeState == _RuntimeState.ready &&
      _onboardingReady &&
      (_onboarding?.complete ?? true) &&
      (_historyController?.canSuspend ?? true) &&
      !(_features?.busy ?? false) &&
      _devicesController?.pairingEntryMode == null &&
      !(_devicesController?.systemScanInFlight ?? false) &&
      !(_devicesController?.actionInFlight ?? false) &&
      !(_settingsController?.busy ?? false) &&
      !(_storage?.busy ?? false) &&
      !(_modulesController?.busy ?? false) &&
      !(_appUpdateController?.busy ?? false) &&
      _navigation.overlaysPassive &&
      !(_rootNavigatorKey.currentState?.canPop() ?? false);

  void _presentationVisibilityChanged() {
    _devicesController?.setPresentationActive(_visibility.value);
    if (_visibility.value) unawaited(_appUpdateController?.checkIfDue());
    if (widget.runtimeEnabled && _visibility.value) {
      unawaited(_temporaryArtifacts.run());
    }
  }

  void _languageChanged() {
    if (mounted) setState(() {});
  }

  void _memoryStateChanged() {
    if (!mounted) return;
    if (_uiMemory.suspended) {
      _historyController?.suspend();
    } else {
      unawaited(AppResourcePolicy.resumePresentation());
    }
    setState(() {});
    if (_uiMemory.suspended) {
      // Dispose image listeners before releasing the shared caches.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _uiMemory.suspended) {
          unawaited(AppResourcePolicy.suspendPresentation());
        }
      });
      // Hidden/paused lifecycle states disable ordinary frames. One warm-up
      // frame disposes presentation now instead of retaining it until reopening.
      WidgetsBinding.instance.scheduleWarmUpFrame();
    }
  }

  Future<void> _startRuntime() async {
    if (!widget.runtimeEnabled || _runtimeState == _RuntimeState.starting) {
      return;
    }
    setState(() {
      _runtimeState = _RuntimeState.starting;
      _runtimeFailureMessage = null;
    });
    try {
      await _startRuntimeProcess();
      if (Platform.isLinux && mounted) {
        final endpoint = await runtime.desktopRuntimeEndpoint();
        await MethodChannelLinuxIntegrationPort().publishRuntimeEndpoint(
          endpoint,
        );
      }
      if (!mounted) {
        if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
          await runtime.stopDesktopRuntime();
        }
        return;
      }
      setState(() {
        _historyRepository = RuntimeHistoryRepository();
        _devicesGateway = FlutterRustDevicesGateway();
        _devicesController = DevicesController(
          gateway: _devicesGateway!,
          captureProtection: MethodChannelPairingCaptureProtection(),
          admissionAcknowledgements:
              SharedPreferencesAdmissionAcknowledgementStore(),
          localNetwork: LocalNetworkPermission.forPlatform(),
        )..setPresentationActive(_visibility.value);
        _onboarding?.attachPairing(
          DevicesOnboardingPairing(_devicesController!),
        );
        _modulesController = ModulesController(
          access: Platform.isAndroid ? const AndroidModuleAccess() : null,
          repository: RuntimeModulesRepository(),
          marketplace: GitHubModuleMarketplaceRepository(
            temporaryDirectory: getTemporaryDirectory,
            currentTarget: ModuleMarketplacePlatform().currentTarget,
          ),
          inputPicker: const FileSelectorModuleInputPicker(),
          packagePicker: const FileSelectorModulePackagePicker(),
          devices: const RuntimeModuleDeviceCatalog(),
          reconnects: RuntimeEventService.instance.eventsOf(const {}),
          restart: () async {
            if (Platform.isAndroid) {
              await _prepareForTermination();
              await const ApplicationRestarter().restart();
            } else {
              await _stopRuntime();
              await _startRuntime();
            }
          },
        );
        final modules = _modulesController!;
        // Before the first list, so its summaries are already localized.
        modules.useLocale(AppStrings.locale.toLanguageTag());
        _modulePrompts = ModulePromptController(
          repository: RuntimeModulePromptsRepository(),
          moduleTitle: (id) => modules.installedModule(id)?.title,
          notifier: SystemModulePromptNotifier(),
          visible: _visibility,
          showApp: () => unawaited(_desktopWindow?.showFromTrayOrDock()),
        );
        _historyController = HistoryController(
          _historyRepository!,
          includeGroupCounts: true,
          recentSearches: SharedPreferencesRecentSearchesStore(),
          fileOperations: FileOperationsController(
            const RuntimeFileOperationsRepository(),
          ),
          fileDownloader: const FileSelectorHistoryFileDownloader(),
          filePicker: const SystemHistoryFilePicker(),
          confirmSingleDelete: widget.devicePreferences?.confirmSingleDelete,
          captureProtection: const MethodChannelScreenshotProtection(),
          moduleActions: HistoryModuleActions(
            modules: _modulesController!,
            services: _moduleServices,
          ),
          ocr: HistoryOcrController(
            copyText: _historyRepository!.copyText,
            modules: _modulesController!,
            imageInput: TemporaryHistoryImageInput(
              repository: _historyRepository!,
            ),
          ),
        );
        _settingsController = SettingsController(
          repository: RuntimeSettingsRepository(),
          filePicker: const FileSelectorSettingsFilePicker(),
          secretAccess: SecretAccess(
            authenticator: MethodChannelDeviceAuthenticator(),
            repository: const RuntimeSecretAccessRepository(),
          ),
          backgroundCaptureStatusRequired: _desktopWindow != null,
        );
        _storage = StorageMaintenanceController(
          repository: RuntimeStorageMaintenanceRepository(),
        );
        _appLock = AppLockController(
          repository: const RuntimeAppLockRepository(),
          authenticator: MethodChannelDeviceAuthenticator(),
          visible: _visibility,
        );
        _createQuickPaste();
        _features = _createFeatures();
      });
      final settingsController = _settingsController!;
      final features = _features!;
      _presentationVisibilityChanged();
      _settingsPresentation.refresh();
      settingsController.addListener(_syncCaptureControls);
      _desktopWindow?.setCaptureToggle(() async {
        await settingsController.toggleCapture();
      });
      await Future.wait([
        _quickPasteSettings?.initialize() ?? Future<void>.value(),
        settingsController.initialize(),
        _modulesController!.initialize(),
      ]);
      _syncCaptureControls();
      if (!mounted) return;
      // After Quick Paste, which registers its shortcut first.
      unawaited(features.start().ignoreFailure('starting app features'));
      _notifications = NotificationsController(
        devices: _devicesController!,
        platform: PlatformPairingNotificationPort(),
        visible: _visibility,
        openPairing: _openPairingFromNotification,
      );
      setState(() => _runtimeState = _RuntimeState.ready);
      // The desktop daemon restores at its own start; Android needs focus.
      if (Platform.isAndroid) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => unawaited(runtime_storage.restoreClipboardOnStart()),
        );
      }
      if (_visibility.value) {
        unawaited(_notifications!.enableSystemNotifications());
      }
      unawaited(_devicesController!.start());
      unawaited(_activatePendingPairingLink());
    } catch (error) {
      if (!mounted) {
        if (Platform.isMacOS || Platform.isWindows || Platform.isLinux) {
          await runtime.stopDesktopRuntime();
        }
        return;
      }
      setState(() {
        _runtimeState = _RuntimeState.failed;
        _runtimeFailureMessage =
            ErrorText.reason(error) ?? AppStrings.current.appRuntimeStartFailed;
      });
    }
  }

  Future<Object?> _handlePairingLinkCall(MethodCall call) async {
    if (call.method != 'openPairingUri') {
      throw MissingPluginException(
        'Unsupported pairing link method: ${call.method}',
      );
    }
    final uri = call.arguments as String?;
    if (uri == null || uri.isEmpty) return false;
    _pendingPairingUri = uri;
    await _activatePendingPairingLink();
    return true;
  }

  Future<void> _takePendingPairingLink() async {
    try {
      final uri = await _pairingLinksChannel.invokeMethod<String>(
        'takePendingUri',
      );
      if (uri == null || uri.isEmpty) return;
      _pendingPairingUri = uri;
      await _activatePendingPairingLink();
    } on MissingPluginException {
      // Tests and unsupported hosts have no native URI registration.
    } on PlatformException {
      // Native validation keeps an invalid URI out of the pairing controller.
    }
  }

  Future<void> _activatePendingPairingLink() async {
    final controller = _devicesController;
    final uri = _pendingPairingUri;
    if (controller == null ||
        uri == null ||
        _runtimeState != _RuntimeState.ready ||
        !(_onboarding?.complete ?? true)) {
      return;
    }
    _pendingPairingUri = null;
    if (uri.startsWith('copypaste://relay/')) {
      // Shown for confirmation on the Sync page; nothing is saved yet.
      _settingsController?.relaySetup.openLink(uri);
      _openSettings(SettingsSectionId.sync);
      return;
    }
    _navigation.selectDestination(AppDestination.devices);
    await controller.joinPairingUri(uri);
  }

  void _openPairingFromNotification() {
    if (!mounted || _runtimeState != _RuntimeState.ready) return;
    _navigation.selectDestination(AppDestination.devices);
    if (!_visibility.value) unawaited(_desktopWindow?.showFromTrayOrDock());
  }

  Future<void> _retryRuntime() async {
    await _stopRuntime();
    await _startRuntime();
  }

  /// Releases feature state during widget disposal and before Windows Quit.
  /// macOS committed process exit closes the owned daemon's app-parent pipe.
  Future<void> _prepareForTermination() async {
    final connections = _releaseFeatureState();
    await _stopDesktopRuntime();
    unawaited(
      connections.history?.dispose().ignoreFailure('disposing history'),
    );
    unawaited(
      connections.devices?.dispose().ignoreFailure('disposing devices'),
    );
  }

  Future<void> _stopRuntime() async {
    // A stop is always followed by a start, so the shell keeps loading.
    if (mounted) setState(() => _runtimeState = _RuntimeState.idle);
    final connections = _releaseFeatureState();
    await connections.history?.dispose();
    await connections.devices?.dispose();
    await _stopDesktopRuntime();
  }

  /// Disposes feature controllers and hands back the runtime connections,
  /// which each teardown path closes in its own order.
  ({RuntimeHistoryRepository? history, FlutterRustDevicesGateway? devices})
  _releaseFeatureState() {
    final historyController = _historyController;
    final devicesController = _devicesController;
    final historyRepository = _historyRepository;
    final devicesGateway = _devicesGateway;
    final quickPasteSettings = _quickPasteSettings;
    final settingsController = _settingsController;
    final features = _features;
    _historyController = null;
    _onboarding?.attachPairing(null);
    _devicesController = null;
    _historyRepository = null;
    _devicesGateway = null;
    _quickPasteSettings = null;
    _quickPasteHost = null;
    _shortcutRegistrar = null;
    _features = null;
    _settingsController = null;
    unawaited(features?.dispose().ignoreFailure('disposing app features'));
    historyController?.dispose();
    _modulePrompts?.dispose();
    _modulePrompts = null;
    _modulesController?.dispose();
    _modulesController = null;
    _notifications?.dispose();
    _notifications = null;
    devicesController?.dispose();
    quickPasteSettings?.removeListener(_syncTrayShortcut);
    quickPasteSettings?.dispose();
    settingsController?.removeListener(_syncCaptureControls);
    settingsController?.dispose();
    _storage?.dispose();
    _storage = null;
    _appLock?.dispose();
    _appLock = null;
    _desktopWindow?.setCaptureToggle(null);
    unawaited(
      _desktopWindow?.updateCaptureState(
        state: CaptureControlState.unavailable,
      ),
    );
    return (history: historyRepository, devices: devicesGateway);
  }

  /// Hands the daemon its own lifetime; the next start replaces it.
  Future<bool> _releaseDesktopRuntime() async {
    if (_runtimeState != _RuntimeState.ready ||
        !(Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
      return false;
    }
    try {
      await runtime.releaseDesktopRuntime();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _stopDesktopRuntime() async {
    if (widget.runtimeEnabled &&
        (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
      await runtime.stopDesktopRuntime();
    }
  }

  void _disposeDesktopWindow(DesktopWindowController? desktopWindow) {
    if (desktopWindow == null) return;
    unawaited(desktopWindow.dispose().ignoreFailure('disposing the window'));
  }

  void _configureOnboarding() {
    final injected = widget.onboardingController;
    if (injected != null) {
      _onboarding = injected;
    } else if (platformOnboardingSetup(startup: _startupGateway)
        case final setup?) {
      _onboarding = OnboardingController(
        setup: setup,
        offersSpace: widget.runtimeEnabled,
        runtimeChanges: RuntimeEventService.instance.eventsOf(const {
          RuntimeEventKind.capture,
        }),
      );
      _ownsOnboarding = true;
    }
    final controller = _onboarding;
    if (controller == null) {
      _onboardingReady = true;
      return;
    }
    unawaited(_initializeOnboarding(controller));
  }

  Future<void> _initializeOnboarding(OnboardingController controller) async {
    await controller.initialize();
    if (mounted) setState(() => _onboardingReady = true);
  }

  /// Falls back to the Devices screen when the tour could not pair inline.
  void _openPairingCodeEntry() {
    final devices = _devicesController;
    if (devices == null) return;
    _navigation.selectDestination(AppDestination.devices);
    unawaited(devices.openCodeEntry());
  }

  Future<void> _finishOnboarding() async {
    await _launchAtLogin.refresh();
    if (!mounted) return;
    _navigation.selectDestination(AppDestination.history);
    setState(() {});
    await _activatePendingPairingLink();
  }

  Future<void> _replayOnboarding() async {
    final controller = _onboarding;
    if (controller == null || !controller.replay()) return;
    if (mounted) setState(() {});
  }

  Future<void> _reopenOnboardingSetup() async {
    final controller = _onboarding;
    if (controller == null || !await controller.reopenSetup()) return;
    if (mounted) setState(() {});
  }

  void _openSettings(SettingsSectionId section, {String? moduleId}) {
    _settingsController?.showSection(section, moduleId: moduleId);
    _navigation.selectDestination(AppDestination.settings);
  }

  /// Creates the Quick Paste window host and the shortcut registrar the
  /// paste queue shares; the caller initializes the settings controller.
  void _createQuickPaste() {
    if (!Platform.isMacOS && !Platform.isWindows && !Platform.isLinux) return;
    final host = _quickPasteHost = MethodChannelQuickPasteWindowHost();
    host.setFindInHistoryHandler(_navigation.findInHistory);
    host.setOpenMainHandler(() {
      _navigation.selectDestination(AppDestination.history);
    });
    host.setOpenSettingsHandler(() {
      _openSettings(SettingsSectionId.quickPaste);
    });
    host.setEngineStoppedHandler(() {
      unawaited(AppResourcePolicy.releaseRetiredEngine());
    });
    // One registrar binds every Linux portal shortcut in one session.
    final registrar = _shortcutRegistrar = Platform.isLinux
        ? LinuxPortalDesktopShortcutRegistrar()
        : HotKeyManagerDesktopShortcutRegistrar();
    _quickPasteSettings = QuickPasteSettingsController(
      store: SharedPreferencesQuickPastePreferencesStore(),
      registrar: registrar,
      windowHost: host,
      linuxIntegration: Platform.isLinux
          ? MethodChannelLinuxIntegrationPort()
          : null,
    )..addListener(_syncTrayShortcut);
  }

  AppFeatures _createFeatures() {
    final desktop = Platform.isMacOS || Platform.isWindows || Platform.isLinux;
    final authenticator = MethodChannelDeviceAuthenticator();
    final host = _quickPasteHost;
    final registrar = _shortcutRegistrar;
    final desktopWindow = _desktopWindow;
    // Deliveries from this window hide it and paste into the application
    // that was in front before; Android has no such target and only copies.
    final pasteQueue = PasteQueueController(
      repository: RuntimePasteQueueRepository(),
      pasteHost: host ?? const _ClipboardOnlyPasteHost(),
      notifier: desktop ? SystemPasteQueueNotifier() : null,
      requestAccessibility: host?.requestAccessibility,
      hideWindow: host == null || desktopWindow == null
          ? null
          : () async {
              if (!await desktopWindow.hideToTray()) return false;
              await host.activatePreviousApp();
              return true;
            },
    );
    return AppFeatures(
      pasteQueue: pasteQueue,
      pasteQueueShortcuts: registrar == null
          ? null
          : PasteQueueShortcutsController(
              queue: pasteQueue,
              registrar: registrar,
            ),
      transforms: TransformsSettingsController(
        repository: RuntimeTransformRepository(),
        platform: TransformPreferenceKey.platformName(defaultTargetPlatform),
      ),
      contentRules: ContentRulesController(
        repository: RuntimeContentRuleRepository(),
      ),
      diagnostics: DiagnosticsController(
        repository: const RuntimeDiagnosticsRepository(),
      ),
      quickAccess: Platform.isAndroid
          ? QuickAccessController(
              const MethodChannelAndroidQuickAccessGateway(),
            )
          : null,
      tray: desktopWindow == null
          ? null
          : TrayMenuController(
              surface: desktopWindow,
              authenticator: authenticator,
            ),
      openSettings: _openSettings,
      modules: _modulesController,
      moduleServices: _moduleServices,
      openModuleSettings: (moduleId) =>
          _openSettings(SettingsSectionId.module, moduleId: moduleId),
      capturePaused: () => _settingsController?.capture?.paused ?? false,
    );
  }

  void _syncTrayShortcut() {
    final settings = _quickPasteSettings;
    _features?.showQuickPasteShortcut(
      settings?.registeredShortcut,
      description: settings?.registeredShortcutDescription,
    );
  }

  void _syncCaptureControls() {
    final capture = _settingsController?.capture;
    unawaited(
      _desktopWindow?.updateCaptureState(
        state: capture?.controlState ?? CaptureControlState.unavailable,
      ),
    );
    // On Linux the integration status names what holds capture back.
    if (capture?.captureRevision != _captureRevision) {
      _captureRevision = capture?.captureRevision;
      unawaited(_quickPasteSettings?.refreshLinuxIntegration());
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktopWindow = _desktopWindow;
    if (desktopWindow == null) {
      return _buildApplication(windowReady: false);
    }
    return ValueListenableBuilder<bool>(
      valueListenable: desktopWindow.isUnifiedTitleBarReady,
      builder: (context, windowReady, child) =>
          _buildApplication(windowReady: windowReady),
    );
  }

  Widget _buildApplication({required bool windowReady}) {
    // Keep the native accessibility root stable while releasing presentation.
    // Replacing the entire semantics tree with an empty render object leaves
    // macOS accessibility clients with references to the retired subtree.
    return Semantics(
      key: const ValueKey('application-semantics'),
      container: true,
      explicitChildNodes: true,
      label: 'CopyPaste',
      textDirection: TextDirection.ltr,
      // Until the engine reports the application hidden, a hidden window
      // still renders every frame its animations ask for.
      child: ValueListenableBuilder<bool>(
        valueListenable: _visibility,
        builder: (context, visible, child) =>
            TickerMode(enabled: visible, child: child!),
        child: _buildPresentation(windowReady: windowReady),
      ),
    );
  }

  Widget _buildPresentation({required bool windowReady}) {
    if (_uiMemory.suspended) return const SizedBox.expand();
    final unifiedTitleBar = usesUnifiedMacosTitleBar(
      _desktopWindow,
      windowReady: windowReady,
    );
    if (!_onboardingReady) {
      return AppTheme.withAppearance(
        widget.appearance,
        (themeMode, light, dark) => ShadcnApp(
          title: 'CopyPaste',
          debugShowCheckedModeBanner: false,
          theme: light,
          darkTheme: dark,
          themeMode: themeMode,
          builder: AppTheme.builder,
          locale: widget.language?.locale,
          localizationsDelegates: AppLocalization.delegates,
          supportedLocales: AppLocalization.supportedLocales,
          localeListResolutionCallback: AppLocalization.resolve,
          home: AppStringsLocale(
            child: Scaffold(
              headers: unifiedTitleBar
                  ? const [MacosWindowHeader(title: Text('CopyPaste'))]
                  : const [AppBar(title: Text('CopyPaste')), Divider()],
              child: const StateView.loading(),
            ),
          ),
        ),
      );
    }
    final onboarding = _onboarding;
    if (onboarding != null && !onboarding.complete) {
      return AppTheme.withAppearance(
        widget.appearance,
        (themeMode, light, dark) => ShadcnApp(
          onGenerateTitle: (context) => context.l10n.onboardingTitle,
          debugShowCheckedModeBanner: false,
          theme: light,
          darkTheme: dark,
          themeMode: themeMode,
          builder: AppTheme.builder,
          locale: widget.language?.locale,
          localizationsDelegates: AppLocalization.delegates,
          supportedLocales: AppLocalization.supportedLocales,
          localeListResolutionCallback: AppLocalization.resolve,
          home: AppStringsLocale(
            child: OnboardingScreen(
              controller: onboarding,
              onFinished: _finishOnboarding,
              onPairingHandOff: _openPairingCodeEntry,
              devices: _devicesController,
              unifiedTitleBar: unifiedTitleBar,
            ),
          ),
        ),
      );
    }
    return CopyPasteApp(
      navigatorKey: _rootNavigatorKey,
      navigation: _navigation,
      language: widget.language,
      historyController: _historyController,
      devicesController: _devicesController,
      features: _features,
      notifications: _notifications,
      quickPasteSettings: _quickPasteSettings,
      settingsController: _settingsController,
      storage: _storage,
      devicePreferences: widget.devicePreferences,
      appearance: widget.appearance,
      windowMaterial: widget.windowMaterial,
      launchAtLogin: _launchAtLogin,
      modulesController: _modulesController,
      modulePrompts: _modulePrompts,
      appUpdateController: _appUpdateController,
      desktopWindow: _desktopWindow,
      appLock: _appLock,
      runtimeStarting:
          _runtimeState == _RuntimeState.starting ||
          _runtimeState == _RuntimeState.idle,
      runtimeFailureMessage: _runtimeState == _RuntimeState.failed
          ? _runtimeFailureMessage
          : null,
      onRetryRuntime: _runtimeState == _RuntimeState.failed
          ? _retryRuntime
          : null,
      onOpenAndroidCaptureSetup: _onboarding?.setup.reopenable == true
          ? _reopenOnboardingSetup
          : null,
      onShowWelcomeTour: _onboarding == null ? null : _replayOnboarding,
      onOpenQuickPaste: _quickPasteHost?.open,
    );
  }
}

/// Android puts queue entries on the clipboard; its keyboard inserts them.
class _ClipboardOnlyPasteHost implements ForegroundPasteHost {
  const _ClipboardOnlyPasteHost();

  @override
  Future<PasteOutcome> pasteForeground({bool plainText = false}) async =>
      PasteOutcome.unsupported;

  @override
  Future<bool> moveCaretLeft(int count) async => false;

  @override
  Future<bool> accessibilityGranted() async => false;

  @override
  Future<bool?> secureFieldFocused() async => null;
}
