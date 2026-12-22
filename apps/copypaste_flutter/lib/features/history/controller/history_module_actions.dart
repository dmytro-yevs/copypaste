import 'package:flutter/foundation.dart';

import '../../modules/controller/module_view_services.dart';
import '../../modules/controller/modules_controller.dart';
import '../../modules/models/module_models.dart';
import '../../modules/models/module_surfaces.dart';
import '../models/history_models.dart';

/// An action an enabled module offers for text clips.
class HistoryModuleClipAction {
  const HistoryModuleClipAction({required this.module, required this.action});

  final InstalledModule module;
  final ModuleItemAction action;

  /// Stable part of the action's widget keys.
  String get id => 'module-${module.id}-${action.id}';
}

/// The item actions of enabled modules, which History offers for text clips
/// beside its own actions.
class HistoryModuleActions extends ChangeNotifier {
  HistoryModuleActions({
    required this.modules,
    this.services = const ModuleViewServices(),
  }) : _active = modules.activeModules {
    modules.addListener(_modulesChanged);
  }

  final ModulesController modules;
  final ModuleViewServices services;
  List<InstalledModule> _active;

  /// An enabled module reads history, so hiding a clip from it matters.
  bool get readsHistory => _active.any(
    (module) => module.capabilities.contains(ModuleCapability.historyRead),
  );

  List<HistoryModuleClipAction> actionsFor(HistoryClip clip) => [
    if (clip.contentKind.isTextual)
      for (final module in _active)
        for (final action in module.surfaces.itemActions)
          HistoryModuleClipAction(module: module, action: action),
  ];

  /// Searches, progress and busy states of the modules leave the actions as
  /// they are and must not rebuild History.
  void _modulesChanged() {
    final active = modules.activeModules;
    if (active.length == _active.length &&
        Iterable<int>.generate(
          active.length,
        ).every((index) => identical(active[index], _active[index]))) {
      return;
    }
    _active = active;
    notifyListeners();
  }

  @override
  void dispose() {
    modules.removeListener(_modulesChanged);
    super.dispose();
  }
}
