import 'package:flutter/services.dart';

/// The commands of the macOS menu bar that the app carries out; the runner
/// sends their names.
enum MenuCommand {
  history,
  devices,
  settings,
  newClip,
  transform,
  quickPaste,
  toggleCapture,
  keyboardShortcuts,
  documentation,
  whatsNew,
  reportProblem,
}

/// What the menu bar's items show of the app. [captureRunning] is null while
/// capture is unavailable.
typedef MenuCommandState = ({
  bool? captureRunning,
  bool canTransform,
  bool canCreateClip,
});

/// The menu bar's channel: the runner reports a chosen item, and the app
/// sends the state the items show whenever it changes.
class MacosMenuCommands {
  const MacosMenuCommands({
    MethodChannel channel = const MethodChannel(
      'com.copypaste.app/menu_commands',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;

  void setHandler(ValueChanged<MenuCommand>? handler) {
    _channel.setMethodCallHandler(
      handler == null
          ? null
          : (call) async {
              if (call.method != 'perform') {
                throw MissingPluginException('Unsupported: ${call.method}');
              }
              final command = MenuCommand.values.asNameMap()[call.arguments];
              if (command == null) return false;
              handler(command);
              return true;
            },
    );
  }

  /// False when the menu bar did not take the state.
  Future<bool> update(MenuCommandState state) async {
    try {
      await _channel.invokeMethod<void>('update', {
        'capture': switch (state.captureRunning) {
          null => 'unavailable',
          true => 'running',
          false => 'paused',
        },
        'transform': state.canTransform,
        'newClip': state.canCreateClip,
      });
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
