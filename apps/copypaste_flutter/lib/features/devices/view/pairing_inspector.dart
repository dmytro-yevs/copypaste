import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../platform/camera/pairing_camera_scanner.dart';
import '../../../platform/camera/qr_scanner.dart';
import '../../../shared/state_view.dart';
import '../device_presentation.dart';
import '../devices_controller.dart';
import '../devices_gateway.dart';
import '../pairing_decisions.dart';
import '../pairing_progress.dart';

/// The pairing ceremony for the open [DevicesController.pairingEntryMode]:
/// invitation, code entry, QR scan, verification and outcome.
class PairingInspector extends StatefulWidget {
  const PairingInspector({
    super.key,
    required this.controller,
    required this.inDrawer,
    required this.onClose,
    this.fillsHeight = true,
  });

  final DevicesController controller;
  final bool inDrawer;
  final Future<void> Function() onClose;

  /// False inside a surface that already scrolls, where the content takes
  /// its natural height instead of scrolling above pinned actions.
  final bool fillsHeight;

  /// Whether pairing that could not start shows its failure in place of its
  /// content. Every other failure is left to a toast of the host.
  static bool showsFailure(DevicesController controller) {
    final mode = controller.pairingEntryMode;
    if (mode == null ||
        controller.pairing != null ||
        controller.pairingInFlight) {
      return false;
    }
    return switch (mode) {
      PairingEntryMode.invite || PairingEntryMode.nearby => true,
      PairingEntryMode.scanQr => controller.usesSystemScanner,
      PairingEntryMode.enterCode => false,
    };
  }

  @override
  State<PairingInspector> createState() => _PairingInspectorState();
}

class _PairingInspectorState extends State<PairingInspector> {
  static const int _pairingCodeLength = 8;

  late final TextEditingController _addressController = TextEditingController(
    text: widget.controller.pendingAddress,
  );
  final FocusNode _codeFocusNode = FocusNode();
  String _pairingCode = '';
  String? _validationMessage;
  PairingCameraScanner? _scanner;
  PairingInvitation? _invitation;
  final GlobalKey _actionsKey = GlobalKey();
  bool _awaitingConfirmation = false;

  @override
  void initState() {
    super.initState();
    _codeFocusNode.addListener(_enterCodeCell);
    FocusManager.instance.addListener(_revealCodeCell);
    widget.controller.addListener(_releaseUnused);
    widget.controller.addListener(_revealDecision);
    _invitation = widget.controller.invitation;
  }

  @override
  void didUpdateWidget(covariant PairingInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_releaseUnused);
      oldWidget.controller.removeListener(_revealDecision);
      widget.controller.addListener(_releaseUnused);
      widget.controller.addListener(_revealDecision);
      _releaseUnused();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_releaseUnused);
    widget.controller.removeListener(_revealDecision);
    FocusManager.instance.removeListener(_revealCodeCell);
    _codeFocusNode.dispose();
    _addressController.dispose();
    final scanner = _scanner;
    if (scanner != null) unawaited(scanner.dispose());
    _evictInvitation();
    super.dispose();
  }

  /// A started ceremony replaces the camera preview, and a replaced invitation
  /// must not stay decoded in the shared image cache.
  void _releaseUnused() {
    final scanner = _scanner;
    if (scanner != null && widget.controller.pairing != null) {
      _scanner = null;
      unawaited(scanner.dispose());
    }
    if (!identical(widget.controller.invitation, _invitation)) {
      _evictInvitation();
      _invitation = widget.controller.invitation;
    }
  }

  /// Without pinned actions, the decision could open below the visible part
  /// of the surface that scrolls around it.
  void _revealDecision() {
    final awaiting =
        widget.controller.pairing?.state == PairingState.awaitingConfirmation;
    if (awaiting == _awaitingConfirmation) return;
    _awaitingConfirmation = awaiting;
    if (!awaiting || widget.fillsHeight) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final actions = _actionsKey.currentContext;
      if (actions == null) return;
      Scrollable.ensureVisible(
        actions,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _evictInvitation() {
    final invitation = _invitation;
    _invitation = null;
    if (invitation == null) return;
    PaintingBinding.instance.imageCache.evict(MemoryImage(invitation.qrPng));
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.controller.pairingEntryMode;
    // Closing clears the mode before its listeners take this surface away.
    if (mode == null) return const SizedBox.shrink();
    final body = _withStepIndicator(switch (mode) {
      PairingEntryMode.invite => _invitationContent(),
      PairingEntryMode.nearby =>
        widget.controller.pairing != null
            ? _pairingProgress(widget.controller.pairing!)
            : widget.controller.pairingInFlight
            ? StateView.loading(message: context.l10n.pairingSendingRequest)
            : _pairingError(),
      PairingEntryMode.scanQr => _scannerContent(),
      PairingEntryMode.enterCode => _codeContent(),
    });
    final content = FocusTraversalGroup(
      child: Card(
        key: ValueKey<String>(
          widget.inDrawer
              ? 'devices-pairing-drawer-card'
              : 'devices-pairing-inspector',
        ),
        child: Column(
          mainAxisSize: widget.fillsHeight
              ? MainAxisSize.max
              : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIconFrame(
                  child: Icon(DevicePresentation.pairingEntryIcon(mode)),
                ),
                const Gap(AppSpacing.md),
                Expanded(
                  child: Text(
                    _modeTitle(mode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ).h3(),
                ),
                Semantics(
                  label: context.l10n.pairingClose,
                  button: true,
                  child: Button.ghost(
                    key: const ValueKey<String>('close-pairing-inspector'),
                    style: AppTheme.controlButtonStyle(
                      const ButtonStyle.ghostIcon(),
                    ),
                    onPressed: widget.controller.canClosePairing
                        ? widget.onClose
                        : null,
                    child: const AppIconFrame(child: Icon(LucideIcons.x)),
                  ),
                ),
              ],
            ),
            const Gap(AppSpacing.lg),
            if (widget.fillsHeight)
              Expanded(
                // Grouped by its viewport, so controls scrolled below the
                // pinned actions still come before them in Tab order.
                child: FocusTraversalGroup(
                  child: AppOverlays.focusRingClip(
                    child: SingleChildScrollView(
                      key: const ValueKey<String>('pairing-scroll-content'),
                      clipBehavior: Clip.none,
                      child: body,
                    ),
                  ),
                ),
              )
            else
              body,
            if (_pairingActions(mode) case final actions?) ...[
              const Gap(AppSpacing.xl),
              KeyedSubtree(key: _actionsKey, child: actions),
            ],
          ],
        ),
      ),
    );
    if (!widget.inDrawer) return content;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.zero,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: content,
    );
  }

  /// The indicator scrolls with the content so the pinned actions always fit.
  Widget _withStepIndicator(Widget content) {
    final progress = widget.controller.pairingProgress;
    if (progress == null) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DevicePresentation.pairingStepProgress(
          progress,
          key: const ValueKey<String>('pairing-step-indicator'),
        ),
        const Gap(AppSpacing.lg),
        content,
      ],
    );
  }

  Widget _invitationContent() {
    if (widget.controller.pairingInFlight) {
      return StateView.loading(message: context.l10n.pairingCreatingInvitation);
    }
    final ceremony = widget.controller.pairing;
    if (ceremony == null) return _pairingError();
    return _pairingProgress(ceremony);
  }

  Widget _codeContent() {
    final ceremony = widget.controller.pairing;
    if (ceremony != null) return _pairingProgress(ceremony);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.pairingCode).semiBold(),
        const Gap(AppSpacing.xs),
        Text(l10n.pairingCodeHint).muted(),
        const Gap(AppSpacing.md),
        Semantics(
          label: l10n.pairingCode,
          textField: true,
          child: AppOverlays.focusRingClip(
            child: SingleChildScrollView(
              key: const ValueKey<String>('pairing-code-scroll'),
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Focus(
                focusNode: _codeFocusNode,
                onKeyEvent: _leaveCodeInput,
                child: FocusTraversalGroup(
                  descendantsAreTraversable: false,
                  child: InputOTP(
                    key: const ValueKey<String>('pairing-code-input'),
                    onChanged: (value) {
                      setState(() {
                        _pairingCode = value.otpToString();
                        _validationMessage = null;
                      });
                    },
                    children: _pairingCodeChildren(),
                  ),
                ),
              ),
            ),
          ),
        ),
        const Gap(AppSpacing.xl),
        Text(l10n.pairingDeviceAddress).semiBold(),
        const Gap(AppSpacing.xs),
        Text(l10n.pairingDeviceAddressHint).muted(),
        const Gap(AppSpacing.sm),
        TextField(
          key: const ValueKey<String>('pairing-address-input'),
          controller: _addressController,
          placeholder: const Text('192.168.1.25:47654'),
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submitCode(),
        ),
        if (_validationMessage != null) ...[
          const Gap(AppSpacing.md),
          Alert.destructive(
            leading: const AppIconFrame(child: Icon(LucideIcons.circleAlert)),
            title: Text(l10n.pairingCheckDetailsTitle),
            content: Text(_validationMessage!),
          ),
        ],
      ],
    );
  }

  Widget _scannerContent() {
    final ceremony = widget.controller.pairing;
    if (ceremony != null) return _pairingProgress(ceremony);
    if (widget.controller.usesSystemScanner) {
      if (widget.controller.errorMessage != null) return _pairingError();
      return StateView.loading(message: context.l10n.pairingConnectingDevice);
    }
    if (_scanner?.preview case final preview?) {
      return ClipRect(
        child: SizedBox(
          key: const ValueKey<String>('pairing-camera-preview'),
          height: 260,
          child: preview,
        ),
      );
    }
    return Card(
      child: SizedBox(
        height: 220,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIconFrame(
                size: AppIconSize.state,
                child: Icon(LucideIcons.scanLine, size: AppIconSize.state),
              ),
              const Gap(AppSpacing.md),
              Text(context.l10n.pairingCameraPreviewPlaceholder).muted(),
            ],
          ),
        ),
      ),
    );
  }

  /// The library gives every code cell its own focus scope plus an unpainted
  /// focus node, so Tab would stall on hidden stops and then cycle inside one
  /// cell. The code input is therefore a single Tab stop that hands focus to
  /// the cell to type in; arrows and typing still move between cells.
  void _enterCodeCell() {
    if (!_codeFocusNode.hasPrimaryFocus) return;
    final cells = [
      for (final node in _codeFocusNode.descendants)
        if (node is! FocusScopeNode &&
            node.children.isEmpty &&
            node.canRequestFocus)
          node,
    ]..sort((a, b) => a.rect.left.compareTo(b.rect.left));
    if (cells.isEmpty) return;
    final ordered = Directionality.of(context) == TextDirection.rtl
        ? cells.reversed.toList()
        : cells;
    final index = _pairingCode.length.clamp(0, ordered.length - 1);
    ordered[index].requestFocus();
  }

  /// A cell only scrolls its caret into view; a narrow code row shows the
  /// whole focused cell with room for its focus ring instead.
  void _revealCodeCell() {
    if (!_codeFocusNode.hasFocus || _codeFocusNode.hasPrimaryFocus) return;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !focused.mounted) return;
      RenderObject? cell;
      focused.visitAncestorElements((element) {
        if (element.widget is! FocusOutline) return true;
        cell = element.renderObject;
        return false;
      });
      if (cell case final RenderBox box when box.attached) {
        box.showOnScreen(
          rect: (Offset.zero & box.size).inflate(AppTheme.focusRingInset),
        );
      }
    });
  }

  KeyEventResult _leaveCodeInput(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event.logicalKey != LogicalKeyboardKey.tab ||
        node.hasPrimaryFocus ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyUpEvent) {
      // Left traversable, this node would hand focus straight back to a cell.
      node.skipTraversal = true;
      keyboard.isShiftPressed ? node.previousFocus() : node.nextFocus();
      node.skipTraversal = false;
    }
    return KeyEventResult.handled;
  }

  Future<void> _startScanner() async {
    final scanner = _scanner ??= PairingCameraScanner(
      source: const CameraPluginPairingSource(),
      coordinatorFactory: (onProgress) => QrScanCoordinator(
        decoder: const ZxingQrFrameDecoder(),
        payloadSink: _DevicesQrPayloadSink(controller: widget.controller),
        onProgress: onProgress,
      ),
    );
    await scanner.start();
    if (mounted) setState(() {});
  }

  Future<void> _submitCode() async {
    final address = _addressController.text.trim();
    // The address may stay empty: a configured relay redeems the code.
    if (_pairingCode.length != _pairingCodeLength) {
      setState(() => _validationMessage = context.l10n.pairingCodeIncomplete);
      return;
    }
    setState(() => _validationMessage = null);
    await widget.controller.joinFromProtectedInput(
      code: _pairingCode,
      address: address,
    );
  }

  List<InputOTPChild> _pairingCodeChildren() {
    final children = <InputOTPChild>[];
    for (var index = 0; index < _pairingCodeLength; index++) {
      if (index > 0 && index % 4 == 0) children.add(InputOTPChild.separator);
      children.add(
        InputOTPChild.character(
          allowDigit: true,
          allowLowercaseAlphabet: true,
          allowUppercaseAlphabet: true,
          onlyUppercaseAlphabet: true,
        ),
      );
    }
    return children;
  }

  Widget _pairingProgress(PairingCeremony ceremony) {
    final l10n = context.l10n;
    final progress = widget.controller.pairingProgress;
    final detail =
        ceremony.failureMessage ??
        ceremony.peerName ??
        DevicePresentation.pairingStateDescription(ceremony.state);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ceremony.state != PairingState.waitingForPeer) ...[
          Row(
            children: [
              AppIconFrame(
                child: Icon(
                  DevicePresentation.pairingStateIcon(ceremony.state),
                ),
              ),
              const Gap(AppSpacing.md),
              Expanded(
                child: Text(
                  progress != null && progress.failed
                      ? DevicePresentation.pairingOutcomeTitle(progress)
                      : widget.controller.locallyConfirmed &&
                            ceremony.state == PairingState.awaitingConfirmation
                      ? l10n.pairingWaitingForOtherDevice
                      : DevicePresentation.pairingStateTitle(ceremony.state),
                ).h4(),
              ),
            ],
          ),
          if (detail != null) ...[
            const Gap(AppSpacing.sm),
            Text(detail).muted(),
          ],
        ],
        if (widget.controller.invitation case final invitation?) ...[
          if (ceremony.state != PairingState.waitingForPeer)
            const Gap(AppSpacing.lg),
          Text(l10n.pairingInviteInstructions).muted(),
          const Gap(AppSpacing.lg),
          const Divider(key: ValueKey('pairing-invite-divider')),
          const Gap(AppSpacing.lg),
          Column(
            key: const ValueKey<String>('pairing-invite-details'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l10n.pairingCode).small().muted()),
                  if (ceremony.expiresIn case final remaining?)
                    SecondaryBadge(
                      key: const ValueKey<String>('pairing-invite-expiry'),
                      child: Text(
                        l10n.pairingExpiresInSeconds(
                          remaining.inSeconds.clamp(0, 9999),
                        ),
                      ),
                    ),
                ],
              ),
              const Gap(AppSpacing.xs),
              SelectableText(
                invitation.code,
                key: const ValueKey<String>('pairing-invite-code'),
                style: AppTheme.pairingCodeTextStyle(context),
              ),
              const Gap(AppSpacing.md),
              Text(l10n.pairingAddress).small().muted(),
              const Gap(AppSpacing.xs),
              SelectableText(
                invitation.address ?? l10n.devicesValueUnavailable,
                key: const ValueKey<String>('pairing-invite-address'),
                style: AppTheme.pairingAddressTextStyle(context),
              ),
            ],
          ),
          const Gap(AppSpacing.lg),
          Center(
            child: ColoredBox(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Image.memory(
                  invitation.qrPng,
                  key: const ValueKey<String>('pairing-invite-qr'),
                  width: 260,
                  height: 260,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ),
          ),
        ],
        if (widget.controller.verificationCode
            case final verificationCode?) ...[
          const Gap(AppSpacing.lg),
          Card(
            key: const ValueKey<String>('pairing-verification-code'),
            child: Column(
              children: [
                Text(l10n.pairingVerificationCode).semiBold(),
                const Gap(AppSpacing.sm),
                Text(l10n.pairingVerificationCodeHint).muted(),
                const Gap(AppSpacing.sm),
                Text(
                  verificationCode,
                  textAlign: TextAlign.center,
                  style: AppTheme.pairingCodeTextStyle(context),
                ),
              ],
            ),
          ),
        ],
        if (ceremony.replacesPairing &&
            ceremony.state == PairingState.awaitingConfirmation) ...[
          const Gap(AppSpacing.lg),
          Alert(
            key: const ValueKey<String>('pairing-replaces-existing'),
            leading: AppTheme.attentionAlertIcon(context),
            title: Text(l10n.pairingReplacesExisting),
          ),
        ],
        if (widget.controller.pairingProgress case PairingProgress(
          :final localDecision?,
          :final peerDecision?,
        )) ...[
          const Gap(AppSpacing.lg),
          PairingDecisions(
            key: const ValueKey<String>('pairing-decisions'),
            local: localDecision,
            peer: peerDecision,
            peerName: ceremony.peerName,
          ),
        ],
      ],
    );
  }

  Widget? _pairingActions(PairingEntryMode mode) {
    final l10n = context.l10n;
    final ceremony = widget.controller.pairing;
    if (ceremony != null) {
      final terminal = ceremony.state.isTerminal;
      final awaitingConfirmation =
          ceremony.state == PairingState.awaitingConfirmation;
      if (!terminal && !awaitingConfirmation) return null;
      return Wrap(
        key: const ValueKey<String>('pairing-actions'),
        alignment: WrapAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          if (awaitingConfirmation)
            Button.destructive(
              style: AppTheme.actionButtonStyle(
                const ButtonStyle.destructive(),
              ),
              onPressed:
                  widget.controller.decisionInFlight ||
                      !widget.controller.canConfirmPairing
                  ? null
                  : () => widget.controller.confirmPairing(accept: false),
              child: Text(l10n.pairingReject),
            ),
          if (awaitingConfirmation)
            Button.primary(
              style: AppTheme.actionButtonStyle(const ButtonStyle.primary()),
              onPressed:
                  widget.controller.decisionInFlight ||
                      !widget.controller.canConfirmPairing
                  ? null
                  : () => widget.controller.confirmPairing(accept: true),
              child: Text(l10n.pairingConfirm),
            ),
          if (terminal)
            Button.primary(
              style: AppTheme.actionButtonStyle(const ButtonStyle.primary()),
              onPressed: widget.onClose,
              child: Text(l10n.commonDone),
            ),
        ],
      );
    }
    switch (mode) {
      case PairingEntryMode.enterCode:
        return Align(
          alignment: Alignment.center,
          child: Button.primary(
            style: AppTheme.actionButtonStyle(const ButtonStyle.primary()),
            key: const ValueKey<String>('submit-pairing-code'),
            onPressed: widget.controller.pairingInFlight ? null : _submitCode,
            leading: widget.controller.pairingInFlight
                ? const SizedBox.square(
                    dimension: AppIconSize.sm,
                    child: AppIconFrame(
                      size: AppIconSize.sm,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const AppIconFrame(child: Icon(LucideIcons.link)),
            child: Text(l10n.pairingJoinDevice),
          ),
        );
      case PairingEntryMode.scanQr:
        if (widget.controller.usesSystemScanner) return null;
        return Align(
          alignment: Alignment.center,
          child: Button.primary(
            style: AppTheme.actionButtonStyle(const ButtonStyle.primary()),
            key: const ValueKey<String>('start-pairing-scanner'),
            onPressed: _startScanner,
            leading: const AppIconFrame(child: Icon(LucideIcons.camera)),
            child: Text(l10n.pairingStartScanner),
          ),
        );
      case PairingEntryMode.invite:
      case PairingEntryMode.nearby:
        return null;
    }
  }

  /// A nearby request fails when the other device is not showing Add
  /// device, the only time it answers one.
  Widget _pairingError() => StateView.error(
    title: context.l10n.pairingActionFailed,
    message: widget.controller.pairingEntryMode == PairingEntryMode.nearby
        ? context.l10n.pairingNearbyOpenAddDevice
        : widget.controller.errorMessage,
  );

  String _modeTitle(PairingEntryMode mode) {
    final l10n = context.l10n;
    return switch (mode) {
      PairingEntryMode.invite => l10n.pairingPairDevice,
      PairingEntryMode.scanQr => l10n.pairingScanQrCode,
      PairingEntryMode.enterCode => l10n.pairingEnterPairingCode,
      PairingEntryMode.nearby => l10n.pairingConnectNearbyDevice,
    };
  }
}

class _DevicesQrPayloadSink implements PairingQrPayloadSink {
  const _DevicesQrPayloadSink({required this.controller});

  final DevicesController controller;

  @override
  Future<QrPayloadDisposition> submit(String payload) async {
    if (payload.isEmpty) {
      return QrPayloadDisposition.rejected;
    }
    await controller.joinPairingUri(payload);
    return controller.pairing == null
        ? QrPayloadDisposition.rejected
        : QrPayloadDisposition.accepted;
  }
}
