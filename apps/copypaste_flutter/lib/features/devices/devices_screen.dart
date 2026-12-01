import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../app/theme/app_overlays.dart';
import '../../app/theme/app_tokens.dart';
import '../../shared/adaptive_breakpoints.dart';
import '../../shared/failure_toasts.dart';
import '../../shared/state_view.dart';
import 'devices_controller.dart';
import 'devices_gateway.dart';
import 'view/device_details_inspector.dart';
import 'view/device_dialogs.dart';
import 'view/devices_list.dart';
import 'view/pairing_inspector.dart';

/// Devices management composed from shadcn_flutter primitives.
class DevicesScreen extends StatefulWidget {
  const DevicesScreen({
    super.key,
    required this.controller,
    this.onDrawerVisibilityChanged,
    this.isActive,
  });

  final DevicesController controller;
  final ValueChanged<bool>? onDrawerVisibilityChanged;
  final ValueGetter<bool>? isActive;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  bool _pairingDrawerOpen = false;
  bool _deviceDrawerOpen = false;
  OverlayCompleter<void>? _pairingDrawer;
  OverlayCompleter<void>? _deviceDrawer;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleHardwareKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.controller.start());
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleHardwareKey);
    if (_pairingDrawer?.isCompleted == false) _pairingDrawer!.remove();
    if (_deviceDrawer?.isCompleted == false) _deviceDrawer!.remove();
    super.dispose();
  }

  bool _handleHardwareKey(KeyEvent event) {
    if (!mounted ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        !(widget.isActive?.call() ?? true) ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return false;
    }
    final controller = widget.controller;
    if (controller.pairingEntryMode != null && controller.canClosePairing) {
      unawaited(controller.closePairing());
      return true;
    }
    if (controller.deviceDetailsOpen) {
      controller.closeDeviceDetails();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return FailureToasts(
      listenable: controller,
      failure: () =>
          controller.loadState == DevicesLoadState.ready &&
              !_failureShownInPlace(controller)
          ? controller.errorMessage
          : null,
      title: (_) => controller.errorTitle,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          return switch (controller.loadState) {
            DevicesLoadState.loading => const StateView.loading(),
            DevicesLoadState.error => StateView.error(
              title: context.l10n.devicesUnavailableTitle,
              message: controller.errorMessage,
              onRetry: controller.refresh,
            ),
            DevicesLoadState.ready => _readyContent(context, controller),
          };
        },
      ),
    );
  }

  /// Pairing that could not start shows its failure in place of its content.
  static bool _failureShownInPlace(DevicesController controller) {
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

  Widget _readyContent(BuildContext context, DevicesController controller) {
    final snapshot = controller.snapshot!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AdaptiveBreakpoints.inspector;
        final pairingOpen = controller.pairingInspectorOpen;
        final deviceDetailsOpen = controller.deviceDetailsTarget != null;
        final inspectorOpen = pairingOpen || deviceDetailsOpen;
        if (!wide && pairingOpen && !_pairingDrawerOpen && !_deviceDrawerOpen) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_openPairingDrawer());
          });
        }
        if (!wide &&
            deviceDetailsOpen &&
            !_deviceDrawerOpen &&
            !_pairingDrawerOpen) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_openDeviceDrawer());
          });
        }
        // Tab finishes the list before it enters the pane beside it.
        final list = FocusTraversalGroup(
          child: DevicesList(
            controller: controller,
            snapshot: snapshot,
            padding: wide && inspectorOpen
                ? const EdgeInsets.all(AppSpacing.sm)
                : const EdgeInsets.all(AppSpacing.xxl),
          ),
        );
        if (!wide || !inspectorOpen) return list;
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ResizablePanel.horizontal(
            dividerBuilder: (context) => null,
            draggerThickness: AppSpacing.md,
            children: [
              ResizablePane.flex(
                minSize: 440,
                initialFlex: 1.45,
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.lg),
                  child: SizedBox.expand(
                    key: const ValueKey<String>('devices-list'),
                    child: list,
                  ),
                ),
              ),
              ResizablePane(
                initialSize: 400,
                minSize: 340,
                maxSize: 560,
                child: pairingOpen
                    ? PairingInspector(
                        key: ValueKey<PairingEntryMode>(
                          controller.pairingEntryMode!,
                        ),
                        controller: controller,
                        inDrawer: false,
                        onClose: controller.closePairing,
                      )
                    : DeviceDetailsInspector(
                        key: ValueKey<DeviceDetailsTarget>(
                          controller.deviceDetailsTarget!,
                        ),
                        controller: controller,
                        snapshot: snapshot,
                        inDrawer: false,
                        onClose: controller.closeDeviceDetails,
                        onRename: (name) =>
                            renameThisDevice(context, controller, name),
                        onRemove: (peer) =>
                            confirmPeerRemoval(context, controller, peer),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openPairingDrawer() async {
    if (_pairingDrawerOpen ||
        _deviceDrawerOpen ||
        !widget.controller.pairingInspectorOpen) {
      return;
    }
    _pairingDrawerOpen = true;
    widget.onDrawerVisibilityChanged?.call(true);
    var closing = false;
    void closeOnce(BuildContext drawerContext) {
      if (closing || !drawerContext.mounted) return;
      closing = true;
      unawaited(closeDrawer<void>(drawerContext));
    }

    try {
      final drawer = _pairingDrawer = showOverlay<void>(
        context,
        AppOverlays.drawerConfiguration(context),
        builder: (context) => ConstrainedBox(
          key: const ValueKey<String>('devices-pairing-drawer'),
          constraints: AppOverlays.drawerContentConstraints(context),
          child: Focus(
            autofocus: true,
            skipTraversal: true,
            child: AppOverlays.drawerDismissal(
              onDismiss: () async {
                if (widget.controller.canClosePairing) {
                  await widget.controller.closePairing();
                }
              },
              child: AnimatedBuilder(
                animation: widget.controller,
                builder: (context, _) {
                  if (!widget.controller.pairingInspectorOpen) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      closeOnce(context);
                    });
                    return const SizedBox.shrink();
                  }
                  return PairingInspector(
                    key: ValueKey<PairingEntryMode?>(
                      widget.controller.pairingEntryMode,
                    ),
                    controller: widget.controller,
                    inDrawer: true,
                    onClose: widget.controller.closePairing,
                  );
                },
              ),
            ),
          ),
        ),
      );
      await drawer.future;
    } finally {
      _pairingDrawer = null;
      _pairingDrawerOpen = false;
      if (mounted) {
        widget.onDrawerVisibilityChanged?.call(false);
        if (!closing && widget.controller.pairingEntryMode != null) {
          await widget.controller.closePairing();
        }
        if (mounted) setState(() {});
      }
    }
  }

  Future<void> _openDeviceDrawer() async {
    if (_deviceDrawerOpen ||
        _pairingDrawerOpen ||
        widget.controller.deviceDetailsTarget == null) {
      return;
    }
    _deviceDrawerOpen = true;
    widget.onDrawerVisibilityChanged?.call(true);
    final target = widget.controller.deviceDetailsTarget;
    var closing = false;
    void closeOnce(BuildContext drawerContext) {
      if (closing || !drawerContext.mounted) return;
      closing = true;
      unawaited(closeDrawer<void>(drawerContext));
    }

    try {
      final drawer = _deviceDrawer = showOverlay<void>(
        context,
        AppOverlays.drawerConfiguration(context),
        builder: (context) => ConstrainedBox(
          key: const ValueKey<String>('devices-details-drawer'),
          constraints: AppOverlays.drawerContentConstraints(context),
          child: Focus(
            autofocus: true,
            skipTraversal: true,
            child: CallbackShortcuts(
              bindings: <ShortcutActivator, VoidCallback>{
                const SingleActivator(LogicalKeyboardKey.escape): () {
                  widget.controller.closeDeviceDetails();
                },
              },
              child: AnimatedBuilder(
                animation: widget.controller,
                builder: (context, _) {
                  final snapshot = widget.controller.snapshot;
                  if (snapshot == null ||
                      widget.controller.deviceDetailsTarget == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      closeOnce(context);
                    });
                    return const SizedBox.shrink();
                  }
                  return DeviceDetailsInspector(
                    key: ValueKey<DeviceDetailsTarget>(
                      widget.controller.deviceDetailsTarget!,
                    ),
                    controller: widget.controller,
                    snapshot: snapshot,
                    inDrawer: true,
                    onClose: widget.controller.closeDeviceDetails,
                    onRename: (name) =>
                        renameThisDevice(context, widget.controller, name),
                    onRemove: (peer) =>
                        confirmPeerRemoval(context, widget.controller, peer),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await drawer.future;
    } finally {
      _deviceDrawer = null;
      _deviceDrawerOpen = false;
      if (mounted) {
        widget.onDrawerVisibilityChanged?.call(false);
        if (!closing && widget.controller.deviceDetailsTarget == target) {
          widget.controller.closeDeviceDetails();
        }
        setState(() {});
      }
    }
  }
}
