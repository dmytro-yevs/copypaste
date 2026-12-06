import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../platform/camera/system_pairing_scanner.dart';
import '../models/relay_address.dart';
import '../repository/settings_repository.dart';

/// What the relay rows show beside the saved setting: a connection test, a
/// relay from an opened or scanned link, and an offer the user put off.
class RelaySetupController extends ChangeNotifier {
  RelaySetupController({
    required SettingsRepository repository,
    SystemPairingScanner? scanner,
  }) : _repository = repository,
       _scanner = scanner;

  final SettingsRepository _repository;
  final SystemPairingScanner? _scanner;
  RelayTest? _test;
  int _testGeneration = 0;
  String? _linked;
  String? _dismissedOffer;
  RelayScanFailure? _scanFailure;
  bool _disposed = false;

  RelayTest? get test => _test;
  RelayScanFailure? get scanFailure => _scanFailure;
  bool get canScan => _scanner != null;

  RelayAddress check(String input) => _repository.checkRelayAddress(input);

  Future<void> runTest(String input) async {
    final generation = ++_testGeneration;
    final tested = input.trim();
    final checked = check(tested);
    if (!checked.valid) {
      _setTest(
        RelayTest(
          tested,
          checked.insecure ? RelayTestResult.insecure : RelayTestResult.invalid,
        ),
      );
      return;
    }
    _setTest(RelayTest(tested));
    RelayTestResult result;
    try {
      result = await _repository.testRelay(checked.address!);
    } on Object {
      result = RelayTestResult.unreachable;
    }
    if (generation == _testGeneration) _setTest(RelayTest(tested, result));
  }

  /// Drops a test result and a scan failure once the field changes.
  void inputChanged(String input) {
    if ((_test == null || _test!.input == input.trim()) &&
        _scanFailure == null) {
      return;
    }
    _testGeneration++;
    _test = null;
    _scanFailure = null;
    _notify();
  }

  /// Proposes the relay in an opened or scanned link; ignores anything else.
  bool openLink(String link) {
    final checked = check(link);
    if (!checked.valid) return false;
    _linked = checked.address;
    _notify();
    return true;
  }

  Future<void> scan() async {
    final scanner = _scanner;
    if (scanner == null) return;
    _scanFailure = null;
    _notify();
    try {
      final link = await scanner.scan();
      if (link != null && !openLink(link)) {
        _scanFailure = RelayScanFailure.notRelayLink;
      }
    } on PlatformException catch (error) {
      _scanFailure = error.code == 'invalid_relay_qr'
          ? RelayScanFailure.notRelayLink
          : RelayScanFailure.unavailable;
    } on MissingPluginException {
      _scanFailure = RelayScanFailure.unavailable;
    }
    _notify();
  }

  /// An opened link first, else the relay a paired device uses while this
  /// device has none and the user has not put that offer off.
  RelayProposal? proposal({required String saved, required String? offer}) {
    final linked = _linked;
    if (linked != null && linked != saved) {
      return RelayProposal(
        address: linked,
        host: check(linked).host ?? linked,
        fromLink: true,
      );
    }
    if (saved.isNotEmpty || offer == null || offer == _dismissedOffer) {
      return null;
    }
    final checked = check(offer);
    if (!checked.valid) return null;
    return RelayProposal(
      address: checked.address!,
      host: checked.host ?? checked.address!,
      fromLink: false,
    );
  }

  /// The proposal was saved or put off; an offer stays put off until the
  /// app restarts.
  void settle(RelayProposal proposal, {required bool accepted}) {
    if (proposal.fromLink) {
      _linked = null;
    } else if (!accepted) {
      _dismissedOffer = proposal.address;
    }
    _notify();
  }

  void _setTest(RelayTest test) {
    _test = test;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
