import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:mobile/core/session/session_storage.dart';
import 'package:mobile/core/session/session_store.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('sesi tersimpan dibaca kembali utuh', () async {
    final storage = SessionStorage();
    final store = SessionStore()
      ..restore(
        shiftToken: 'shift-1',
        officerToken: 'off-1',
        officerId: 4,
        officerName: 'Dewi Kartika',
        role: 'spv',
        areaId: 2,
        areaName: 'POS-FT • Pos Parkir Fakultas Teknik',
        shiftId: 9,
        assignmentId: 11,
      );

    await storage.save(store);

    final restored = SessionStore();
    await storage.restoreInto(restored);

    expect(restored.shiftToken, 'shift-1');
    expect(restored.officerToken, 'off-1');
    expect(restored.officerId, 4);
    expect(restored.officerName, 'Dewi Kartika');
    expect(restored.role, 'spv');
    expect(restored.isSupervisor, isTrue);
    expect(restored.areaId, 2);
    expect(restored.areaName, 'POS-FT • Pos Parkir Fakultas Teknik');
    expect(restored.shiftId, 9);
    expect(restored.assignmentId, 11);
  });

  test('sesi yang dihapus tidak lagi terbaca', () async {
    final storage = SessionStorage();
    final store = SessionStore()
      ..restore(shiftToken: 'shift-1', officerName: 'Budi', role: 'officer');

    await storage.save(store);
    await storage.clear();

    final empty = SessionStore()..restore(officerName: 'sisa');
    await storage.restoreInto(empty);

    expect(empty.shiftToken, isNull);
    expect(empty.officerName, isNull);
    expect(empty.hasShift, isFalse);
  });

  test('Setiap perubahan sesi langsung ditulis lewat sink', () async {
    final sink = _RecordingSink();
    final store = SessionStore(sink: sink);

    store.setOfficerSession(
      token: 'off-1',
      id: 4,
      name: 'Dewi Kartika',
      userRole: 'spv',
    );
    await Future<void>.delayed(Duration.zero);
    expect(sink.saves, 1);

    store.clear();
    await Future<void>.delayed(Duration.zero);
    expect(sink.clears, 1);
  });
}

class _RecordingSink implements SessionSink {
  int saves = 0;
  int clears = 0;

  @override
  Future<void> save(SessionStore store) async => saves++;

  @override
  Future<void> clear() async => clears++;
}
