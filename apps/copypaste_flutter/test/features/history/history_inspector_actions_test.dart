import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_motion.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_toast.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/features/content_rules/models/content_rule_models.dart';
import 'package:copypaste_flutter/features/history/controller/history_controller.dart';
import 'package:copypaste_flutter/features/history/controller/history_module_actions.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/presentation/history_expiry_text.dart';
import 'package:copypaste_flutter/features/history/repository/history_file_importer.dart';
import 'package:copypaste_flutter/features/history/repository/history_file_transfer.dart';
import 'package:copypaste_flutter/features/history/repository/history_repository.dart';
import 'package:copypaste_flutter/features/history/repository/runtime_history_repository.dart';
import 'package:copypaste_flutter/features/history/view/history_clip_menu.dart';
import 'package:copypaste_flutter/features/history/view/history_inspector.dart';
import 'package:copypaste_flutter/features/history/view/history_selectable_text.dart';
import 'package:copypaste_flutter/features/history/view/history_screen.dart';
import 'package:copypaste_flutter/features/history/repository/clip_edit_preferences.dart';
import 'package:copypaste_flutter/features/history/repository/clip_edit_repository.dart';
import 'package:copypaste_flutter/features/modules/controller/modules_controller.dart';
import 'package:copypaste_flutter/features/modules/models/module_models.dart';
import 'package:copypaste_flutter/features/transforms/repository/transform_recents_store.dart';
import 'package:copypaste_flutter/features/transforms/repository/transform_repository.dart';
import 'package:copypaste_flutter/generated/api/devices.dart' as runtime;
import 'package:copypaste_flutter/generated/api/clips.dart' as clip_api;
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:copypaste_flutter/platform/share/platform_share_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../modules/modules_test_support.dart';

void main() {
  final now = DateTime.now();

  HistoryClip textClip(String id, {HistoryClipAnnotations? annotations}) =>
      HistoryClip(
        id: id,
        contentType: 'text/plain',
        preview: 'Clip $id',
        createdAt: now,
        pinned: false,
        sourceApp: 'Editor',
        annotations: annotations ?? HistoryClipAnnotations.none,
      );

  Future<HistoryController> pumpScreen(
    WidgetTester tester,
    _FeatureRepository repository, {
    Size size = const Size(1200, 800),
    PlatformShareGateway share = const PlatformShareGateway(),
    HistoryFileTransfer? fileTransfer,
  }) async {
    final controller = HistoryController(
      repository,
      share: share,
      fileTransfer: fileTransfer,
    );
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Scaffold(child: HistoryScreen(controller: controller)),
      ),
    );
    await _settle(tester);
    return controller;
  }

  testWidgets('the inspector and the row menu offer the same actions', (
    tester,
  ) async {
    final clip = textClip(
      'a',
      annotations: HistoryClipAnnotations(
        expiresAt: now.add(const Duration(minutes: 5)),
      ),
    );
    final repository = _FeatureRepository([clip]);
    final controller = await pumpScreen(tester, repository);
    await controller.selection.select('a');
    await _settle(tester);

    final rowMenu = <String>{};
    final rowContext = tester.element(
      find.byKey(const ValueKey<String>('history-clip-a')),
    );
    for (final item in historyClipMenuItems(
      rowContext,
      controller: controller,
      clip: clip,
    )) {
      final key = item.key;
      if (key is ValueKey<String>) rowMenu.add(key.value);
    }

    final inspector = <HistoryClipAction>{
      if (find
          .byKey(const ValueKey('history-detail-action-transform'))
          .evaluate()
          .isNotEmpty)
        HistoryClipAction.transform,
    };
    await tester.tap(find.byKey(const ValueKey('history-detail-more')));
    await _settle(tester);
    for (final action in HistoryClipAction.values) {
      // A footer button that does not fit moves into the More menu.
      if (find
              .byKey(ValueKey('history-detail-action-${action.id}-a'))
              .evaluate()
              .isNotEmpty ||
          find
              .byKey(ValueKey('history-detail-menu-${action.name}'))
              .evaluate()
              .isNotEmpty) {
        inspector.add(action);
      }
    }

    // Hiding from integrations waits for a module that reads history.
    final offered = HistoryClipAction.values.toSet()
      ..remove(HistoryClipAction.integrations);
    expect(inspector, offered);
    expect(rowMenu, {
      for (final action in offered) 'history-menu-${action.id}-a',
      'history-menu-share-a',
      'history-menu-secret-a',
      'history-menu-delete-a',
    });
    // Plain text copy is offered only when the clip has rich formatting,
    // as its own type or as one of its other forms.
    for (final (contentType, formats) in [
      ('text/html', const <String>[]),
      ('text/plain', const ['text/html']),
    ]) {
      final richMenu = [
        for (final item in historyClipMenuItems(
          rowContext,
          controller: controller,
          clip: HistoryClip(
            id: 'a',
            contentType: contentType,
            preview: clip.preview,
            createdAt: now,
            pinned: false,
            formats: formats,
          ),
        ))
          item.key,
      ];
      expect(
        richMenu,
        contains(const ValueKey<String>('history-menu-copy-plain-a')),
      );
    }
  });

  testWidgets('Share passes the full text to the share sheet at the button', (
    tester,
  ) async {
    final share = _RecordingShare();
    final repository = _FeatureRepository([
      HistoryClip(
        id: 'a',
        contentType: 'text/plain',
        preview: 'Clip a',
        body: 'Clip a and the rest of its text',
        createdAt: now,
        pinned: false,
      ),
    ]);
    final controller = await pumpScreen(tester, repository, share: share);
    await controller.selection.select('a');
    await _settle(tester);

    final button = find.byKey(const ValueKey('history-detail-share'));
    await tester.tap(button);
    await _settle(tester);
    expect(share.texts, [
      ('Clip a and the rest of its text', tester.getRect(button)),
    ]);
  });

  testWidgets('actions need their capability and a suitable clip', (
    tester,
  ) async {
    final repository = _FeatureRepository([textClip('a')]);
    final controller = await pumpScreen(tester, repository);
    final image = HistoryClip(
      id: 'image',
      contentType: 'image/png',
      preview: '',
      createdAt: now,
      pinned: false,
      kind: HistoryClipKind.image,
    );
    expect(historyClipActions(controller, image), [
      HistoryClipAction.addToQueue,
      HistoryClipAction.sendTo,
      HistoryClipAction.explain,
    ]);
    // Keep appears only while a deletion is scheduled.
    expect(
      historyClipActions(controller, textClip('a')),
      isNot(contains(HistoryClipAction.keep)),
    );

    final plain = HistoryController(_PlainRepository());
    addTearDown(plain.dispose);
    expect(historyClipActions(plain, textClip('a')), isEmpty);
  });

  testWidgets('the drawer footer stays fixed while the clip body scrolls', (
    tester,
  ) async {
    final repository = _FeatureRepository([
      HistoryClip(
        id: 'long',
        contentType: 'text/plain',
        preview: 'Long clip',
        body: List<String>.filled(80, 'Scrollable detail').join('\n'),
        createdAt: now,
        pinned: false,
      ),
    ]);
    await pumpScreen(tester, repository, size: const Size(480, 800));
    await tester.tap(find.text('Long clip'));
    await _settle(tester);

    final scroll = find.byKey(
      const ValueKey<String>('history-detail-scroll-content'),
    );
    final footer = find.byKey(const ValueKey<String>('history-detail-actions'));
    expect(find.descendant(of: scroll, matching: footer), findsNothing);
    final more = find.byKey(const ValueKey('history-detail-more'));
    expect(find.descendant(of: footer, matching: more), findsOneWidget);
    final top = tester.getTopLeft(footer).dy;
    await tester.drag(scroll, const Offset(0, -300));
    await tester.pump();
    expect(tester.getTopLeft(footer).dy, top);
    expect(more.hitTestable(), findsOneWidget);
  });

  testWidgets('labels collapse to icons once capability icons do not fit', (
    tester,
  ) async {
    // An image clip shows exactly the budgeted actions.
    final image = HistoryClip(
      id: 'image',
      contentType: 'image/png',
      preview: '',
      createdAt: now,
      pinned: false,
      kind: HistoryClipKind.image,
    );
    Future<double> threshold(HistoryRepository repository) async {
      final controller = HistoryController(repository);
      addTearDown(controller.dispose);
      await controller.selection.select('image');
      Future<bool> labeled(double width) async {
        await tester.pumpWidget(
          ShadcnApp(
            theme: AppTheme.light,
            home: Scaffold(
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  height: 600,
                  child: HistoryInspector(
                    controller: controller,
                    inDrawer: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        return find
            .descendant(
              of: find.byKey(const ValueKey('history-detail-delete')),
              matching: find.text('Delete'),
            )
            .evaluate()
            .isNotEmpty;
      }

      var low = 200.0;
      var high = 1200.0;
      while (high - low > 1) {
        final middle = (low + high) / 2;
        if (await labeled(middle)) {
          high = middle;
        } else {
          low = middle;
        }
      }
      await labeled(high);
      return high;
    }

    final plain = await threshold(_PlainRepository([image]));
    final featured = await threshold(_FeatureRepository([image]));
    // Capability buttons join the label budget.
    expect(featured - plain, greaterThan(AppControlSize.compact));
    expect(
      find.byKey(
        ValueKey('history-detail-action-${HistoryClipAction.sendTo.id}'),
      ),
      findsOneWidget,
    );
  });

  test('module actions notify only when the active modules change', () async {
    final modules = ModulesController(
      repository: MemoryModulesRepository()..modules = [testModule],
      marketplace: MemoryModuleMarketplace(),
    );
    addTearDown(modules.dispose);
    await modules.initialize();
    final actions = HistoryModuleActions(modules: modules);
    addTearDown(actions.dispose);
    var notifications = 0;
    actions.addListener(() => notifications++);

    modules.search('text');
    expect(notifications, 0);

    await modules.setEnabled(testModule.id, false);
    expect(notifications, 1);
    expect(actions.actionsFor(textClip('a')), isEmpty);
  });

  testWidgets('a module that reads history offers hiding a clip from it', (
    tester,
  ) async {
    final modules = ModulesController(
      repository: MemoryModulesRepository()
        ..modules = [
          InstalledModule(
            id: testModule.id,
            title: testModule.title,
            description: testModule.description,
            version: testModule.version,
            enabled: true,
            sizeBytes: testModule.sizeBytes,
            commands: const [],
            preferenceFields: const [],
            preferences: const {},
            capabilities: const [ModuleCapability.historyRead],
          ),
        ],
      marketplace: MemoryModuleMarketplace(),
    );
    addTearDown(modules.dispose);
    final repository = _FeatureRepository([textClip('a')]);
    final controller = HistoryController(
      repository,
      moduleActions: HistoryModuleActions(modules: modules),
    );
    addTearDown(controller.dispose);
    expect(
      historyClipActions(controller, textClip('a')),
      isNot(contains(HistoryClipAction.integrations)),
    );

    await modules.initialize();
    final clip = repository.clips.single;
    expect(
      historyClipActions(controller, clip),
      contains(HistoryClipAction.integrations),
    );
    expect(
      await controller.capabilities.setHiddenFromIntegrations(
        clip,
        hidden: true,
      ),
      isTrue,
    );
    expect(repository.hidden, ['a']);
    expect(repository.clips.single.annotations.hiddenFromIntegrations, isTrue);
  });

  testWidgets('keeping updates the selected clip', (tester) async {
    final repository = _FeatureRepository([
      textClip(
        'a',
        annotations: HistoryClipAnnotations(
          expiresAt: now.add(const Duration(minutes: 5)),
        ),
      ),
    ]);
    final controller = await pumpScreen(tester, repository);
    await controller.selection.select('a');
    await _settle(tester);
    final l10n = AppStrings.current;
    expect(find.text(l10n.historyDeletesInMinutes(5)), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('history-detail-more')));
    await _settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('history-detail-action-keep-a')),
    );
    await _settle(tester);
    expect(repository.kept, ['a']);
    expect(find.text(l10n.historyDeletesInMinutes(5)), findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('rows mark provenance, rule tags and the deletion countdown', (
    tester,
  ) async {
    final repository = _FeatureRepository([
      textClip(
        'a',
        annotations: HistoryClipAnnotations(
          provenance: HistoryProvenance.edited,
          ruleTagIds: const ['t-code'],
          expiresAt: now.add(const Duration(minutes: 90)),
        ),
      ),
    ]);
    await pumpScreen(tester, repository);
    final meta = tester.widget<RichText>(
      find
          .descendant(
            of: find.byKey(const ValueKey('history-clip-meta-a')),
            matching: find.byType(RichText),
          )
          .first,
    );
    final text = meta.text.toPlainText();
    final l10n = AppStrings.current;
    expect(text, contains('(${l10n.historyProvenanceEdited})'));
    expect(text, contains(l10n.historyRuleTag('code')));
    expect(find.text(l10n.historyDeletesInHours(2)), findsOneWidget);
  });

  testWidgets('a formatted clip names its forms and shows its styled text', (
    tester,
  ) async {
    final clip = HistoryClip(
      id: 'f',
      contentType: 'text',
      preview: 'Hello world',
      body: 'Hello world',
      createdAt: now,
      pinned: false,
      formats: const ['text/html', 'image/png'],
      richPreview: const [
        HistoryRichRun('Hello', bold: true),
        HistoryRichRun(' world'),
      ],
    );
    final controller = await pumpScreen(tester, _FeatureRepository([clip]));
    await controller.selection.select('f');
    await _settle(tester);

    final formats = 'HTML · ${AppStrings.current.historyKindImage}';
    final meta = tester.widget<RichText>(
      find
          .descendant(
            of: find.byKey(const ValueKey('history-clip-meta-f')),
            matching: find.byType(RichText),
          )
          .first,
    );
    expect(meta.text.toPlainText(), contains(formats));
    expect(find.text(formats), findsWidgets);
    final body = tester.widget<HistorySelectableText>(
      find.byWidgetPredicate(
        (widget) => widget is HistorySelectableText && widget.span != null,
      ),
    );
    expect(body.span!.toPlainText(), 'Hello world');
    final bold = body.span!.children!.first as TextSpan;
    expect(bold.style?.fontWeight, AppTheme.light.typography.bold.fontWeight);
  });

  testWidgets('Send to sends the clip to the chosen devices', (tester) async {
    final repository = _FeatureRepository([textClip('a')]);
    final controller = await pumpScreen(tester, repository);
    final rowContext = tester.element(
      find.byKey(const ValueKey<String>('history-clip-a')),
    );
    final sending = runHistoryClipAction(
      rowContext,
      controller: controller,
      clip: textClip('a'),
      action: HistoryClipAction.sendTo,
    );
    await _settle(tester);
    final l10n = AppStrings.current;
    expect(find.text(l10n.historySendDescription), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('history-send-target-tablet')),
    );
    await _settle(tester);
    await tester.tap(find.text(l10n.historySendAction));
    await _settle(tester);
    await sending;
    expect(repository.sent.single.$1, ['a']);
    expect(repository.sent.single.$2, ['tablet']);
    final toast = find.byType(AppToast);
    expect(
      find.descendant(of: toast, matching: find.text(l10n.historySentTitle)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: toast, matching: find.text('Tablet')),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('bulk Add to Paste Queue keeps the selection order', (
    tester,
  ) async {
    final repository = _FeatureRepository([
      textClip('x'),
      textClip('y'),
      textClip('z'),
    ]);
    final controller = await pumpScreen(tester, repository);
    controller.bulk.beginBulkSelection('x');
    controller.bulk.toggleBulkSelection('z');
    controller.bulk.toggleBulkSelection('y');
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('history-bulk-queue')));
    await _settle(tester);
    expect(repository.queued, [
      ['x', 'z', 'y'],
    ]);
    expect(
      find.text(AppStrings.current.historyQueueAddedInOrder(3)),
      findsOneWidget,
    );

    // A range is added top to bottom as displayed.
    controller.bulk.endBulkSelection();
    controller.bulk.beginBulkSelection('z');
    controller.bulk.selectBulkClip(
      'x',
      orderedIds: const ['x', 'y', 'z'],
      range: true,
    );
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('history-bulk-queue')));
    await _settle(tester);
    expect(repository.queued.last, ['x', 'y', 'z']);
    // Let the confirmation toasts expire.
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('bulk Share sends the selection in order in one sheet', (
    tester,
  ) async {
    HistoryClip text(String id, String body) => HistoryClip(
      id: id,
      contentType: 'text/plain',
      preview: id,
      body: body,
      createdAt: now,
      pinned: false,
    );
    final semantics = tester.ensureSemantics();
    final share = _RecordingShare();
    final repository = _FeatureRepository([
      text('a', 'Alpha'),
      HistoryClip(
        id: 'f',
        contentType: 'application/pdf',
        preview: 'report.pdf',
        createdAt: now,
        pinned: false,
        kind: HistoryClipKind.file,
        file: const HistoryFileDetails(name: 'report.pdf'),
      ),
      text('b', 'Beta'),
    ])..separator = ', ';
    final files = _PreparedFiles(repository);
    final controller = await pumpScreen(
      tester,
      repository,
      share: share,
      fileTransfer: files,
    );
    controller.bulk.beginBulkSelection('b');
    controller.bulk.toggleBulkSelection('a');
    await _settle(tester);
    final button = find.byKey(const ValueKey('history-bulk-share'));
    await tester.tap(button);
    await _settle(tester);
    // Text joins the way Paste all joins it, in the selection order.
    expect(share.texts, [('Beta, Alpha', tester.getRect(button))]);

    // A file not on this device downloads first, with its progress shown.
    controller.bulk.toggleBulkSelection('f');
    await _settle(tester);
    await tester.tap(button);
    await tester.pump();
    files.progress(0.5);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      find.bySemanticsLabel(AppStrings.current.historyDownloadingPercent(50)),
      findsOneWidget,
    );
    files.finish('/staged/report.pdf');
    await _settle(tester);
    expect(share.files.single.$1, ['/staged/report.pdf']);
    expect(share.files.single.$2, 'Beta, Alpha');
    // Where the sheet takes only the files, a toast says the text was left.
    expect(
      find.text(AppStrings.current.historyBulkShareFilesOnlyTitle),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 6));
    semantics.dispose();
  });

  test('maps runtime annotations onto History clips', () {
    final clip = RuntimeHistoryRepository.mapListClip(
      clip_api.Clip(
        secret: false,
        transient: false,
        id: 'a',
        content: 'text',
        contentType: 'text/plain',
        contentClass: clip_api.ClipContentClass.text,
        createdAtMs: 0,
        pinned: false,
        tagIds: const [],
        originDeviceClass: runtime.DeviceClass.unknown,
        truncated: false,
        tooLargeToSync: false,
        formats: const [],
        annotations: clip_api.ClipAnnotationState(
          expiresAtMs: 60000,
          ruleSecret: true,
          provenance: const clip_api.ClipProvenance(
            kind: clip_api.ClipProvenanceKind.transformed,
            transformSnapshot: [],
          ),
          ruleTagIds: const ['t'],
          keep: false,
          hiddenFromIntegrations: false,
        ),
      ),
    );
    expect(clip.annotations.expiresAt, DateTime.utc(1970, 1, 1, 0, 1));
    expect(clip.annotations.provenance, HistoryProvenance.transformed);
    expect(clip.annotations.ruleTagIds, ['t']);
    expect(clip.masked, isTrue);
    expect(clip.secret, isFalse);
  });

  test('the countdown rounds up and changes only at unit boundaries', () {
    final l10n = AppStrings.current;
    final (minutes, untilFour) = HistoryExpiryText.describe(
      l10n,
      const Duration(minutes: 4, seconds: 30),
    );
    expect(minutes, l10n.historyDeletesInMinutes(5));
    expect(untilFour, const Duration(seconds: 30));
    expect(
      HistoryExpiryText.describe(l10n, const Duration(hours: 3)).$1,
      l10n.historyDeletesInHours(3),
    );
    expect(
      HistoryExpiryText.describe(l10n, const Duration(days: 3)).$1,
      l10n.historyDeletesInDays(3),
    );
    expect(HistoryExpiryText.describe(l10n, Duration.zero), (
      l10n.historyDeletesSoon,
      null,
    ));
  });
}

Future<void> _settle(WidgetTester tester) async {
  // Tooltip anchors keep a ticker alive, so pumpAndSettle cannot finish.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(AppMotion.standard);
}

class _PlainRepository implements HistoryRepository {
  _PlainRepository([List<HistoryClip> clips = const []])
    : clips = List.of(clips);

  final List<HistoryClip> clips;

  @override
  Stream<HistoryRuntimeEvent> watch() =>
      Stream<HistoryRuntimeEvent>.multi((_) {});

  @override
  Future<HistoryFacets> facets() async => const HistoryFacets(
    tags: [HistoryTag(id: 't-code', name: 'code')],
  );

  @override
  Future<HistoryClipPage> query({
    required HistoryQuery query,
    required int limit,
    String? cursor,
  }) async => HistoryClipPage(items: List.of(clips));

  @override
  Future<HistoryClip> get(String id) async =>
      clips.firstWhere((clip) => clip.id == id);

  @override
  Future<HistoryImagePreview?> imagePreview(
    String id, {
    int? maxEdge,
    HistoryImagePreviewBounds? bounds,
  }) async => null;

  @override
  Future<HistorySourceAppIcon?> sourceAppIcon(String id) async => null;

  @override
  Future<void> copy(String id) async {}

  @override
  Future<void> copyPlainText(String id) async {}

  @override
  Future<void> copyText(String id, String text) async {}

  @override
  Future<void> saveFile(String id, String destinationPath) async {}

  @override
  Future<void> importFile(HistoryImportFile file) async {}

  @override
  Future<HistoryClip> setSecret(String id, bool secret) =>
      throw UnimplementedError();

  @override
  Future<void> setPinned(String id, bool pinned) async {}

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> deleteAll() async {}

  @override
  Future<void> reorderPinned(List<String> ids) async {}
}

class _FeatureRepository extends _PlainRepository
    implements
        HistoryEditRepository,
        HistoryQueueRepository,
        HistorySendRepository,
        HistoryTransformRepository,
        HistoryAnnotationsRepository {
  _FeatureRepository(super.clips);

  final kept = <String>[];
  final hidden = <String>[];
  final queued = <List<String>>[];
  String separator = '\n';
  final sent = <(List<String>, List<String>)>[];

  @override
  Future<List<HistorySendTarget>> sendTargets() async => const [
    HistorySendTarget(id: 'phone', name: 'Phone'),
    HistorySendTarget(id: 'tablet', name: 'Tablet'),
  ];

  @override
  Future<List<HistorySendResult>> sendClips(
    List<String> clipIds,
    List<String> targetIds,
  ) async {
    sent.add((List.of(clipIds), List.of(targetIds)));
    return [
      for (final id in targetIds)
        HistorySendResult(name: id == 'phone' ? 'Phone' : 'Tablet', sent: 1),
    ];
  }

  @override
  ClipEditRepository get clipEdits => _UnusedEdits();

  @override
  ClipEditPreferences get clipEditPreferences => MemoryClipEditPreferences();

  @override
  TransformRepository get transforms => _UnusedTransforms();

  @override
  TransformRecentsStore get transformRecents => MemoryTransformRecentsStore();

  @override
  Future<int> addToQueue(List<String> clipIds) async {
    queued.add(List.of(clipIds));
    return clipIds.length;
  }

  void _update(
    String id,
    HistoryClipAnnotations Function(HistoryClipAnnotations) change,
  ) {
    final index = clips.indexWhere((clip) => clip.id == id);
    clips[index] = clips[index].copyWith(
      annotations: change(clips[index].annotations),
    );
  }

  @override
  Future<String> pasteAllSeparator() async => separator;

  @override
  Future<HistoryClipAnnotations> keep(String clipId) async {
    kept.add(clipId);
    _update(clipId, (current) => const HistoryClipAnnotations(keep: true));
    return (await get(clipId)).annotations;
  }

  @override
  Future<HistoryClipAnnotations> setHiddenFromIntegrations(
    String clipId, {
    required bool hidden,
  }) async {
    if (hidden) this.hidden.add(clipId);
    _update(
      clipId,
      (current) => HistoryClipAnnotations(hiddenFromIntegrations: hidden),
    );
    return (await get(clipId)).annotations;
  }

  @override
  Future<RuleTrace> ruleTrace(String clipId) async => const RuleTrace();

  @override
  Future<RuleOptions> ruleOptions() async => const RuleOptions();
}

/// Ports the tests never reach; any call fails the test.
class _UnusedEdits implements ClipEditRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _UnusedTransforms implements TransformRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _RecordingShare implements PlatformShareGateway {
  final texts = <(String, Rect?)>[];
  final files = <(List<String>, String?)>[];

  /// Like the macOS picker, which drops text given with files.
  @override
  bool get sharesTextWithFiles => false;

  @override
  Future<void> shareText(String text, {Rect? origin}) async =>
      texts.add((text, origin));

  @override
  Future<void> shareFile(String path, {String? mimeType, Rect? origin}) =>
      throw UnimplementedError();

  @override
  Future<void> shareFiles(
    List<String> paths, {
    String? text,
    Rect? origin,
  }) async => files.add((List.of(paths), text));
}

/// File preparation the test advances by hand.
class _PreparedFiles extends HistoryFileTransfer {
  _PreparedFiles(super.repository);

  final _done = Completer<String>();
  void Function(double)? _onProgress;

  void progress(double value) => _onProgress?.call(value);

  void finish(String path) => _done.complete(path);

  @override
  Future<String> prepare(
    HistoryClip clip, {
    required void Function(double) onProgress,
  }) {
    _onProgress = onProgress;
    return _done.future;
  }
}
