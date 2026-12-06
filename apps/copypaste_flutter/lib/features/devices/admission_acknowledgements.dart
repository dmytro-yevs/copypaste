import 'package:shared_preferences/shared_preferences.dart';

/// Device admissions made elsewhere that the user has already looked at,
/// by the peer's admission key, kept across restarts.
abstract interface class AdmissionAcknowledgementStore {
  Future<Set<String>> load();
  Future<void> save(Set<String> keys);
}

/// Keeps acknowledgements for the session only.
class MemoryAdmissionAcknowledgementStore
    implements AdmissionAcknowledgementStore {
  Set<String> _keys = {};

  @override
  Future<Set<String>> load() async => {..._keys};

  @override
  Future<void> save(Set<String> keys) async => _keys = {...keys};
}

class SharedPreferencesAdmissionAcknowledgementStore
    implements AdmissionAcknowledgementStore {
  SharedPreferencesAdmissionAcknowledgementStore({
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  static const _key = 'devices.acknowledged_admissions';
  final SharedPreferencesAsync _preferences;

  @override
  Future<Set<String>> load() async =>
      (await _preferences.getStringList(_key))?.toSet() ?? {};

  @override
  Future<void> save(Set<String> keys) =>
      _preferences.setStringList(_key, keys.toList()..sort());
}
