import '../../../../core/entities/parking_session.dart';
import 'dashboard.dart';

/// Ringkasan operasional beranda petugas.
///
/// Hanya memuat angka yang benar-benar dikirim backend. Kapasitas lahan tidak
/// diikutkan karena endpoint dashboard tidak menyediakannya; angka kapasitas
/// per lahan ada di konsol pengawas.
class HomeSummary {
  const HomeSummary({required this.dashboard});

  final Dashboard dashboard;

  int get parked => dashboard.activeNow;
  int get checkedInToday => dashboard.checkedInToday;
  int get checkedOutToday => dashboard.checkedOutToday;
  List<SessionDetail> get recent => dashboard.recent;
}
