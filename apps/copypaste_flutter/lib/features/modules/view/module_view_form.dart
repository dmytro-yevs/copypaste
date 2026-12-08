import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/forms/dynamic_form_draft.dart';
import '../../../shared/forms/dynamic_form_fields.dart';
import '../../../shared/forms/placeholder_text_controller.dart';
import '../models/module_view.dart';

/// A module form: its fields, the module's field errors, the preview its
/// preview action renders after edits, and the submit button. Key it by the
/// form, so a new form from the module starts from its values.
class ModuleViewFormCard extends StatefulWidget {
  const ModuleViewFormCard({
    super.key,
    required this.form,
    required this.onSubmit,
    this.onPreview,
    this.createDraft,
    this.fieldBuilder,
    this.enabled = true,
    this.autofocus = false,
    this.submitSlot,
  });

  final ModuleViewForm form;

  /// Shows the submit button there, such as a drawer's fixed footer, instead
  /// of below the fields.
  final ModuleFormSubmitSlot? submitSlot;

  /// Receives the submit action with the field values as `values`.
  final ValueChanged<ModuleViewAction> onSubmit;

  /// Runs the preview action with the field values; resolves to its text.
  final Future<String?> Function(ModuleViewAction preview)? onPreview;
  final DynamicFormDraft Function(
    List<DynamicFormField> fields,
    Map<String, Object> values,
  )?
  createDraft;
  final Widget? Function(DynamicFormDraft draft, DynamicFormField field)?
  fieldBuilder;
  final bool enabled;
  final bool autofocus;

  @override
  State<ModuleViewFormCard> createState() => _ModuleViewFormCardState();
}

class _ModuleViewFormCardState extends State<ModuleViewFormCard> {
  static const _previewDelay = Duration(milliseconds: 300);

  late final DynamicFormDraft _draft =
      widget.createDraft?.call(widget.form.fields, widget.form.values) ??
      DynamicFormDraft(fields: widget.form.fields, initial: widget.form.values);
  late final Map<String, TextEditingController> _texts = {
    for (final field in widget.form.fields)
      if (field.template)
        field.id: PlaceholderTextController(
          text: _draft.values[field.id] as String? ?? '',
        ),
  };
  late final Map<String, FocusNode> _focus = {
    for (final field in widget.form.fields)
      field.id: FocusNode(debugLabel: 'module-form-${field.id}'),
  };
  Timer? _previewTimer;
  String? _preview;
  int _previewRequest = 0;

  bool get _ready => widget.enabled && _draft.valid && !_draft.busy;

  @override
  void initState() {
    super.initState();
    _draft.addListener(_changed);
    widget.submitSlot?._attach(this);
    if (widget.form.preview != null) unawaited(_renderPreview());
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.values.firstOrNull?.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(ModuleViewFormCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.submitSlot != widget.submitSlot) {
      oldWidget.submitSlot?._detach(this);
      widget.submitSlot?._attach(this);
    } else if (oldWidget.enabled != widget.enabled) {
      widget.submitSlot?._changed();
    }
  }

  void _changed() {
    widget.submitSlot?._changed();
    if (widget.form.preview == null) return;
    _previewTimer?.cancel();
    _previewTimer = Timer(_previewDelay, () => unawaited(_renderPreview()));
  }

  Future<void> _renderPreview() async {
    final preview = widget.form.preview;
    final render = widget.onPreview;
    if (preview == null || render == null) return;
    final request = ++_previewRequest;
    final text = await render(preview.withArguments({'values': _draft.values}));
    if (mounted && request == _previewRequest) setState(() => _preview = text);
  }

  void _submit() {
    if (!_ready) return;
    widget.onSubmit(
      widget.form.submit.withArguments({'values': _draft.values}),
    );
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    widget.submitSlot?._detach(this);
    _draft.removeListener(_changed);
    unawaited(_draft.close());
    for (final controller in _texts.values) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mod = defaultTargetPlatform == TargetPlatform.macOS;
    final last = widget.form.fields.lastOrNull?.id;
    return CallbackShortcuts(
      bindings: {
        SingleActivator(LogicalKeyboardKey.enter, meta: mod, control: !mod):
            _submit,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DynamicFormFields(
            draft: _draft,
            enabled: widget.enabled,
            focusNodes: _focus,
            textControllers: _texts,
            errors: widget.form.errors,
            onSubmitted: (_) {
              if (_focus[last]?.hasFocus ?? false) {
                _submit();
              } else {
                FocusManager.instance.primaryFocus?.nextFocus();
              }
            },
            fieldBuilder: widget.fieldBuilder == null
                ? null
                : (context, field) => widget.fieldBuilder!(_draft, field),
          ),
          if (_preview case final preview? when preview.isNotEmpty) ...[
            Card(
              theme: AppTheme.settingsGroupCardTheme,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  preview,
                  key: const ValueKey('module-form-preview'),
                ),
              ),
            ),
            const Gap(AppSpacing.md),
          ],
          if (widget.submitSlot == null)
            ListenableBuilder(
              listenable: _draft,
              builder: (context, _) =>
                  _submitButton(widget.form.submit, _ready ? _submit : null),
            ),
        ],
      ),
    );
  }
}

Widget _submitButton(ModuleViewAction action, VoidCallback? onPressed) =>
    Button.primary(
      key: ValueKey('module-form-submit-${action.command}'),
      style: AppTheme.actionButtonStyle(const ButtonStyle.primary()),
      alignment: AppTheme.moduleSettingsActionAlignment,
      onPressed: onPressed,
      child: Text(action.title, textAlign: TextAlign.center),
    );

/// Where the shown [ModuleViewFormCard] given this slot puts its submit
/// button; [ModuleFormSubmitFooter] renders it.
class ModuleFormSubmitSlot extends ChangeNotifier {
  _ModuleViewFormCardState? _form;
  bool _disposed = false;

  void _attach(_ModuleViewFormCardState form) {
    _form = form;
    _changed();
  }

  void _detach(_ModuleViewFormCardState form) {
    if (!identical(_form, form)) return;
    _form = null;
    _changed();
  }

  /// A form attaches and detaches while the tree builds, when listeners
  /// cannot rebuild yet.
  void _changed() {
    if (_disposed) return;
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      notifyListeners();
      return;
    }
    scheduler.addPostFrameCallback((_) {
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// A drawer footer holding the submit button of the form in [slot], and
/// nothing while no form is shown.
class ModuleFormSubmitFooter extends StatelessWidget {
  const ModuleFormSubmitFooter({super.key, required this.slot});

  final ModuleFormSubmitSlot slot;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: slot,
    builder: (context, _) {
      final form = slot._form;
      if (form == null) return const SizedBox.shrink();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: _submitButton(
              form.widget.form.submit,
              form._ready ? form._submit : null,
            ),
          ),
        ],
      );
    },
  );
}
