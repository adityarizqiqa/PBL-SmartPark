import 'dart:async';

import 'package:flutter/foundation.dart';

import '../entities/entities.dart';

/// Tujuan penyimpanan sesi, mis. penyimpanan lokal di perangkat.
///
/// Dipisah dari [SessionStore] agar store tetap murni in-memory saat diuji.
abstract class SessionSink {
  Future<void> save(SessionStore store);
  Future<void> clear();
}

/// Sumber token untuk header otomatis pada [ApiClient].
abstract class TokenProvider {
  String? get shiftToken;
  String? get officerToken;
}

/// Menyimpan token dan identitas sesi aktif selama aplikasi berjalan.
///
/// Instance tunggal disediakan lewat `sessionStoreProvider`; kelas ini tidak
/// memakai singleton statis agar dapat diganti pada pengujian. Sebagai
/// [ChangeNotifier], perubahan peran bisa memicu pengalihan rute.
class SessionStore extends ChangeNotifier implements TokenProvider {
  SessionStore({SessionSink? sink}) : _sink = sink;

  final SessionSink? _sink;

  /// Token penugasan jaga (`X-Shift-Token`) untuk operasi sesi parkir.
  @override
  String? shiftToken;

  /// Token sesi petugas (`X-Officer-Token`) untuk operasi pengelolaan SPV.
  @override
  String? officerToken;

  int? officerId;
  String? officerName;

  /// `'officer'` atau `'spv'`.
  String? role;

  int? areaId;
  String? areaName;

  int? shiftId;
  int? assignmentId;

  bool get isSupervisor => role == 'spv';

  bool get hasShift => shiftToken != null;
  bool get hasOfficerSession => officerToken != null;

  /// Mengisi ulang sesi yang dibaca dari penyimpanan lokal tanpa menulis
  /// balik ke sana.
  void restore({
    String? shiftToken,
    String? officerToken,
    int? officerId,
    String? officerName,
    String? role,
    int? areaId,
    String? areaName,
    int? shiftId,
    int? assignmentId,
  }) {
    this.shiftToken = shiftToken;
    this.officerToken = officerToken;
    this.officerId = officerId;
    this.officerName = officerName;
    this.role = role;
    this.areaId = areaId;
    this.areaName = areaName;
    this.shiftId = shiftId;
    this.assignmentId = assignmentId;
    notifyListeners();
  }

  void _changed() {
    notifyListeners();
    final sink = _sink;
    if (sink != null) unawaited(sink.save(this));
  }

  /// Mengisi sesi setelah `POST /api/shifts/join`.
  ///
  /// `userRole` diisi dari data petugas pada layar masuk, karena respons
  /// join tidak memuat peran.
  void setShiftSession(ShiftLogin login, {String? userRole}) {
    shiftToken = login.token;
    assignmentId = login.assignment.id;
    shiftId = login.shift.id;
    officerId = login.assignment.officerId;
    officerName = login.assignment.officerName;
    areaId = login.shift.parkingAreaId;
    areaName = login.shift.areaName;
    if (userRole != null) role = userRole;
    _changed();
  }

  /// Mengisi sesi setelah `POST /api/auth/sign-in`.
  void setOfficerSession({
    required String token,
    required int id,
    required String name,
    required String userRole,
  }) {
    officerToken = token;
    officerId = id;
    officerName = name;
    role = userRole;
    _changed();
  }

  void clear() {
    shiftToken = null;
    officerToken = null;
    officerId = null;
    officerName = null;
    role = null;
    areaId = null;
    areaName = null;
    shiftId = null;
    assignmentId = null;
    notifyListeners();
    final sink = _sink;
    if (sink != null) unawaited(sink.clear());
  }
}
