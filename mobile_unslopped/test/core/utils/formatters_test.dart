import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/utils/formatters.dart';

void main() {
  test('waktu UTC ditampilkan sebagai WIB, bukan zona perangkat', () {
    final value = DateTime.utc(2026, 10, 8, 7, 5);
    expect(Formatters.time(value), '14:05 WIB');
    expect(Formatters.clock(value), '14:05');
  });

  test('string server tanpa penanda zona dibaca sebagai UTC', () {
    final value = Formatters.parseServer('2026-10-08T07:05:00');
    expect(value.isUtc, isTrue);
    expect(Formatters.time(value), '14:05 WIB');
  });

  test('string server dengan Z juga dibaca sebagai UTC', () {
    final value = Formatters.parseServer('2026-10-08T07:05:00Z');
    expect(Formatters.time(value), '14:05 WIB');
  });

  test('tanggal lengkap memakai urutan hari/bulan/tahun dan zona WIB', () {
    expect(
      Formatters.dateTime(DateTime.utc(2026, 10, 8, 7, 5)),
      '08/10/2026 14:05 WIB',
    );
    expect(
      Formatters.dayDate(DateTime.utc(2026, 10, 8, 0, 0)),
      'Kam, 08 Okt 2026',
    );
  });

  test('lewat tengah malam UTC, tanggal WIB sudah berganti hari', () {
    expect(
      Formatters.dayDate(DateTime.utc(2026, 10, 8, 20, 0)),
      'Jum, 09 Okt 2026',
    );
    expect(
      Formatters.dateTime(DateTime.utc(2026, 10, 8, 20, 0)),
      '09/10/2026 03:00 WIB',
    );
  });

  test('durasi negatif dijepit ke nol', () {
    expect(Formatters.duration(-5), '0j 00m');
    expect(Formatters.duration(125), '2j 05m');
    expect(Formatters.duration(59), '0j 59m');
  });

  test('durasi berjalan dihitung sampai sekarang bila akhir kosong', () {
    final start = DateTime.now().subtract(const Duration(minutes: 90));
    expect(Formatters.elapsed(start), '1j 30m');
  });
}
