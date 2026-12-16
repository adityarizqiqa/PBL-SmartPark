import 'package:shared_preferences/shared_preferences.dart';

import 'session_store.dart';

/// Menyimpan sesi terakhir (token + identitas) di penyimpanan lokal perangkat.
///
/// Tujuannya satu: bila proses aplikasi dimatikan (mis. dihapus dari daftar
/// aplikasi terakhir), membuka aplikasi kembali melanjutkan sesi yang sama
/// alih-alih memaksa masuk ulang sementara penugasan jaga di server masih
/// terbuka.
class SessionStorage implements SessionSink {
  SessionStorage([SharedPreferencesAsync? preferences])
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  static const _prefix = 'smartpark.session.';

  static const _shiftToken = '${_prefix}shift_token';
  static const _officerToken = '${_prefix}officer_token';
  static const _officerId = '${_prefix}officer_id';
  static const _officerName = '${_prefix}officer_name';
  static const _role = '${_prefix}role';
  static const _areaId = '${_prefix}area_id';
  static const _areaName = '${_prefix}area_name';
  static const _shiftId = '${_prefix}shift_id';
  static const _assignmentId = '${_prefix}assignment_id';

  /// Membaca sesi tersimpan ke [store]. Sesi kosong tidak mengubah apa pun.
  Future<void> restoreInto(SessionStore store) async {
    store.restore(
      shiftToken: await _preferences.getString(_shiftToken),
      officerToken: await _preferences.getString(_officerToken),
      officerId: await _preferences.getInt(_officerId),
      officerName: await _preferences.getString(_officerName),
      role: await _preferences.getString(_role),
      areaId: await _preferences.getInt(_areaId),
      areaName: await _preferences.getString(_areaName),
      shiftId: await _preferences.getInt(_shiftId),
      assignmentId: await _preferences.getInt(_assignmentId),
    );
  }

  @override
  Future<void> save(SessionStore store) async {
    await _writeString(_shiftToken, store.shiftToken);
    await _writeString(_officerToken, store.officerToken);
    await _writeInt(_officerId, store.officerId);
    await _writeString(_officerName, store.officerName);
    await _writeString(_role, store.role);
    await _writeInt(_areaId, store.areaId);
    await _writeString(_areaName, store.areaName);
    await _writeInt(_shiftId, store.shiftId);
    await _writeInt(_assignmentId, store.assignmentId);
  }

  @override
  Future<void> clear() async {
    for (final key in const [
      _shiftToken,
      _officerToken,
      _officerId,
      _officerName,
      _role,
      _areaId,
      _areaName,
      _shiftId,
      _assignmentId,
    ]) {
      await _preferences.remove(key);
    }
  }

  Future<void> _writeString(String key, String? value) {
    return value == null
        ? _preferences.remove(key)
        : _preferences.setString(key, value);
  }

  Future<void> _writeInt(String key, int? value) {
    return value == null
        ? _preferences.remove(key)
        : _preferences.setInt(key, value);
  }
}
