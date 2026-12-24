/// Pemformat tanggal dan durasi yang dipakai lintas fitur.
///
/// Backend menyimpan dan mengirim waktu dalam UTC tanpa penanda zona. Semua
/// tampilan memakai WIB (UTC+7) tetap, bukan zona perangkat, supaya petugas di
/// perangkat mana pun membaca jam yang sama dengan laporan server.
///
/// Semua fungsi murni dan tidak bergantung pada `BuildContext`.
class Formatters {
  const Formatters._();

  /// Selisih WIB terhadap UTC. Indonesia tidak memakai daylight saving.
  static const Duration wibOffset = Duration(hours: 7);

  /// Membaca waktu dari API. String tanpa penanda zona diperlakukan sebagai
  /// UTC, sesuai kontrak backend.
  static DateTime parseServer(String raw) {
    final parsed = DateTime.parse(raw);
    if (parsed.isUtc) return parsed;
    return DateTime.utc(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
      parsed.millisecond,
      parsed.microsecond,
    );
  }

  /// Waktu dinding Asia/Jakarta untuk ditampilkan atau dibandingkan per hari.
  ///
  /// Nilainya bertanda UTC dengan komponen jam WIB, jadi jangan dipakai untuk
  /// menghitung durasi; untuk itu pakai DateTime asli.
  static DateTime toWib(DateTime value) => value.toUtc().add(wibOffset);

  /// "Sekarang" dalam dinding WIB, untuk pemilih tanggal dan saringan hari.
  static DateTime nowWib() => toWib(DateTime.now());

  /// `14:05 WIB`
  static String time(DateTime value) {
    final wib = toWib(value);
    return '${_two(wib.hour)}:${_two(wib.minute)} WIB';
  }

  /// `14:05` tanpa zona, untuk rentang waktu berdampingan.
  static String clock(DateTime value) {
    final wib = toWib(value);
    return '${_two(wib.hour)}:${_two(wib.minute)}';
  }

  /// `08/10/2026 14:05 WIB`
  static String dateTime(DateTime value) {
    final wib = toWib(value);
    return '${_two(wib.day)}/${_two(wib.month)}/${wib.year} '
        '${_two(wib.hour)}:${_two(wib.minute)} WIB';
  }

  /// `Rab, 08 Okt 2026`
  static String dayDate(DateTime value) {
    final wib = toWib(value);
    return '${_shortDays[wib.weekday - 1]}, ${_two(wib.day)} '
        '${_shortMonths[wib.month - 1]} ${wib.year}';
  }

  /// `2j 05m` durasi parkir dari jumlah menit.
  static String duration(int minutes) {
    final safe = minutes < 0 ? 0 : minutes;
    return '${safe ~/ 60}j ${_two(safe % 60)}m';
  }

  /// Durasi antara dua waktu; `null` pada [end] dihitung sampai sekarang.
  static String elapsed(DateTime start, [DateTime? end]) =>
      duration((end ?? DateTime.now()).difference(start).inMinutes);

  static String _two(int value) => value.toString().padLeft(2, '0');

  static const List<String> _shortDays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
}
