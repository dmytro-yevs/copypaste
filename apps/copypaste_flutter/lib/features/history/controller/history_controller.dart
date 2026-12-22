import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../platform/security/device_authenticator.dart';
import '../../../platform/security/screenshot_protection.dart';
import '../../../platform/share/platform_share_gateway.dart';
import '../../transfers/file_operations_controller.dart';
import '../models/history_models.dart';
import '../repository/history_file_downloader.dart';
import '../repository/history_file_importer.dart';
import '../repository/history_file_transfer.dart';
import '../repository/history_repository.dart';
import '../repository/recent_searches_store.dart';
import 'history_bulk_controller.dart';
import 'history_capabilities.dart';
import 'history_errors.dart';
import 'history_group_counts_controller.dart';
import 'history_media_cache.dart';
import 'history_mutation_controller.dart';
import 'history_pending_deletes.dart';
import 'history_module_actions.dart';
import 'history_ocr_controller.dart';
import 'history_pinned_order_controller.dart';
import 'history_refresh_coordinator.dart';
import 'history_scope.dart';
import 'history_search_suggestions.dart';
import 'history_secret_gate.dart';
import 'history_selection_controller.dart';
import 'history_spoiler_controller.dart';
import 'history_tags_controller.dart';
import 'history_transfer_controller.dart';
import 'history_window_controller.dart';
import 'secret_access.dart';
import 'secret_capture_protection.dart';
import '../../../shared/ignored_failure.dart';

/// Composes the History owners, notifies their shared listeners, and owns the
/// repository watch and the suspend/resume lifecycle.
class HistoryController extends ChangeNotifier {
  HistoryController(
    this._repository, {
    int pageSize = 50,
    bool includeFacets = true,
    bool includeGroupCounts = false,
    bool separatePinnedWindow = false,
    Duration? searchDebounce,
    HistoryFileDownloader? fileDownloader,
    this.ocr,
    this.moduleActions,
    HistoryFilePicker? filePicker,
    HistoryFileTransfer? fileTransfer,
    FileOperationsController? fileOperations,
    PlatformShareGateway share = const PlatformShareGateway(),
    RecentSearchesStore? recentSearches,
    ValueListenable<bool>? confirmSingleDelete,
    DeviceAuthenticator? authenticator,
    TemporaryScreenshotProtection? captureProtection,
  }) : _confirmSingleDelete = confirmSingleDelete,
       _authenticator = authenticator,
       searchSuggestions = HistorySearchSuggestionsController(
         recentSearches ?? MemoryRecentSearchesStore(),
       ) {
    window = HistoryWindowController(
      _scope,
      this,
      errors: errors,
      spoilers: spoilers,
      tags: tags,
      media: media,
      groupCounts: HistoryGroupCountsController(
        _scope,
        enabled: includeGroupCounts,
      ),
      refresh: refresh,
      ensureWatch: _ensureWatch,
      pageSize: pageSize,
      includeFacets: includeFacets,
      separatePinnedWindow: separatePinnedWindow,
      searchDebounce: searchDebounce ?? const Duration(milliseconds: 250),
    );
    transfers = HistoryTransferController(
      _scope,
      errors,
      refresh,
      selection: selection,
      fileTransfer: fileTransfer ?? HistoryFileTransfer(_repository),
      fileDownloader: fileDownloader,
      filePicker: filePicker,
      fileOperations: fileOperations,
      share: share,
      secrets: secrets,
    );
    tags.addListener(notifyListeners);
    spoilers.addListener(notifyListeners);
    ocr?.addListener(notifyListeners);
    moduleActions?.addListener(notifyListeners);
    if (captureProtection != null) {
      _secretCapture = SecretCaptureProtection(spoilers, captureProtection);
    }
  }

  final HistoryRepository _repository;
  final ValueListenable<bool>? _confirmSingleDelete;

  /// Whether deleting one clip asks first; bulk deletes always ask.
  bool get confirmsSingleDelete => _confirmSingleDelete?.value ?? true;
  late final _scope = HistoryScope(_repository, notifyListeners);
  final errors = HistoryErrors();
  late final HistoryWindowController window;
  final HistorySearchSuggestionsController searchSuggestions;
  late final HistorySelectionController selection = HistorySelectionController(
    _scope,
    this,
    errors: errors,
    spoilers: spoilers,
  );
  late final HistoryBulkController bulk = HistoryBulkController(
    _scope,
    this,
    errors: errors,
    media: media,
    refresh: refresh,
  );
  late final HistoryMutationController mutations = HistoryMutationController(
    _scope,
    this,
    errors: errors,
    spoilers: spoilers,
    media: media,
  );

  /// Deletes the view can still undo.
  late final HistoryPendingDeletes deletions = HistoryPendingDeletes(
    _scope,
    this,
    errors: errors,
  );
  late final HistoryPinnedOrderController pinnedOrder =
      HistoryPinnedOrderController(
        _scope,
        this,
        errors: errors,
        refresh: refresh,
      );
  late final HistoryTransferController transfers;

  /// Editing, queue, transform and annotation actions the repository offers.
  late final HistoryCapabilities capabilities = HistoryCapabilities(
    _scope,
    this,
  );
  late final HistoryRefreshCoordinator refresh = HistoryRefreshCoordinator(
    _scope,
    refresh: () => window.refreshVisible(),
    invalidate: () => window.invalidate(),
    held: () =>
        bulk.isBulkMutating ||
        bulk.isBulkDragSelecting ||
        transfers.isImportingFiles ||
        pinnedOrder.isInteracting,
    interrupted: () => bulk.isBulkDragSelecting || pinnedOrder.isInteracting,
  );
  late final HistoryMediaCache media = HistoryMediaCache(
    _scope,
    queryEpoch: () => window.queryEpoch,
    retainedSourceIconIds: () => {
      for (final clip in window.rows) ?clip.sourceAppIconId,
      ?selection.selectedClip?.sourceAppIconId,
      for (final app in window.facets.sourceApps) ?app.iconId,
    },
  );

  late final tags = HistoryTagsController(
    _repository is HistoryTagsRepository
        ? _repository as HistoryTagsRepository
        : null,
  );

  final _organizationChanges = ValueNotifier<int>(0);
  HistoryTagsController createTagsController() => HistoryTagsController(
    _repository is HistoryTagsRepository
        ? _repository as HistoryTagsRepository
        : null,
    changes: _organizationChanges,
  );

  final HistoryOcrController? ocr;

  /// Item actions of enabled modules for text clips.
  final HistoryModuleActions? moduleActions;
  late final spoilers = HistorySpoilerController(
    _repository is HistorySpoilerRepository
        ? _repository as HistorySpoilerRepository
        : null,
  );

  final DeviceAuthenticator? _authenticator;
  SecretCaptureProtection? _secretCapture;

  /// Runs [shown], which presents [clip] outside its spoiler, with screen
  /// capture blocked as for a revealed secret.
  Future<T> showingSecret<T>(HistoryClip clip, Future<T> Function() shown) {
    final capture = _secretCapture;
    return capture == null || !clip.masked ? shown() : capture.hold(shown);
  }

  /// Asks the device owner before a masked clip is revealed or handed out.
  late final secrets = HistorySecretGate(
    switch (_repository) {
      final SecretAccessRepository repository => SecretAccess(
        authenticator: _authenticator ?? MethodChannelDeviceAuthenticator(),
        repository: repository,
      ),
      _ => null,
    },
    spoilers,
    clip: (id) async {
      final selected = selection.selectedClip;
      return window.clipById(id) ??
          (selected?.id == id ? selected! : await _repository.get(id));
    },
  );

  // Cancelled through a local copy in _cancelWatch, which the lint misses.
  // ignore: cancel_subscriptions
  StreamSubscription<HistoryRuntimeEvent>? _watchSubscription;
  Future<void>? _watchCancellation;
  int _watchGeneration = 0;

  int _moduleActionsInFlight = 0;

  /// Runs a module action's request, deferring suspension until it settles
  /// so its result still has a presentation to land in.
  Future<T> runModuleAction<T>(Future<T> Function() request) async {
    _moduleActionsInFlight++;
    try {
      return await request();
    } finally {
      _moduleActionsInFlight--;
    }
  }

  bool get canSuspend =>
      _moduleActionsInFlight == 0 &&
      !bulk.isBulkDragSelecting &&
      !bulk.isBulkMutating &&
      !transfers.isImportingFiles &&
      !pinnedOrder.isInteracting &&
      !mutations.isDeletingAll &&
      !mutations.hasPending &&
      !capabilities.hasPending &&
      !transfers.hasPendingDownloads &&
      !(ocr?.busy ?? false);

  /// Releases loaded payloads while retaining the query, section state, and
  /// selection identity.
  void suspend() {
    if (_scope.disposed || _scope.suspended) return;
    unawaited(deletions.flush());
    _scope.suspended = true;
    unawaited(spoilers.setRevealed(null, false));
    bulk.suspend();
    _scope.generation++;
    window.suspend();
    tags.clear();
    selection.suspend();
    refresh.reset();
    media.clear();
    _cancelWatch();
  }

  Future<void> initialize() async {
    unawaited(transfers.fileOperations?.initialize());
    if (_scope.disposed) return;
    _scope.suspended = false;
    spoilers.disconnected();
    await _ensureWatch();
    await window.reloadWithFacets();
    await spoilers.refresh();
    await selection.awaitCurrentDetail();
  }

  /// The repository watch reconnects itself (RuntimeEventService owns the
  /// policy). Errors only mark History stale until the next change event.
  Future<void> _ensureWatch() async {
    await _watchCancellation;
    if (_scope.disposed || _scope.suspended) return;
    if (_watchSubscription != null) return;
    final generation = ++_watchGeneration;
    try {
      _watchSubscription = _repository.watch().listen(
        _onWatchEvent,
        onError: (Object error, StackTrace stackTrace) =>
            _watchErrored(generation),
        onDone: () => _watchEnded(generation),
      );
    } catch (_) {
      _watchEnded(generation);
    }
  }

  void _onWatchEvent(HistoryRuntimeEvent event) {
    if (_scope.suspended || _scope.disposed) return;
    if (event == HistoryRuntimeEvent.unavailable) {
      _watchErrored(_watchGeneration);
      return;
    }
    _organizationChanges.value++;
    unawaited(spoilers.refresh());
    if (refresh.hold()) {
      if (!bulk.isBulkMutating && !bulk.isBulkDragSelecting) {
        selection.reloadDetail();
      }
      return;
    }
    unawaited(refresh.run());
  }

  void _watchEnded(int generation) {
    if (generation != _watchGeneration) return;
    _watchSubscription = null;
    _watchUnavailable();
  }

  void _watchErrored(int generation) {
    if (generation != _watchGeneration) return;
    _watchUnavailable();
  }

  void _watchUnavailable() {
    if (_scope.disposed || _scope.suspended) return;
    spoilers.disconnected();
    errors.message = HistoryErrors.watchUnavailable;
    notifyListeners();
  }

  void _cancelWatch() {
    _watchGeneration++;
    final subscription = _watchSubscription;
    _watchSubscription = null;
    if (subscription == null) return;
    late final Future<void> cancellation;
    cancellation = subscription
        .cancel()
        .ignoreFailure('cancelling the history watch')
        .whenComplete(() {
          if (identical(_watchCancellation, cancellation)) {
            _watchCancellation = null;
          }
        });
    _watchCancellation = cancellation;
    unawaited(cancellation);
  }

  @override
  void dispose() {
    unawaited(deletions.flush());
    _scope.disposed = true;
    transfers.dispose();
    media.dispose();
    spoilers.removeListener(notifyListeners);
    tags.removeListener(notifyListeners);
    tags.dispose();
    _organizationChanges.dispose();
    _secretCapture?.dispose();
    spoilers.dispose();
    ocr?.removeListener(notifyListeners);
    ocr?.dispose();
    moduleActions?.removeListener(notifyListeners);
    moduleActions?.dispose();
    window.dispose();
    searchSuggestions.dispose();
    _cancelWatch();
    super.dispose();
  }
}
