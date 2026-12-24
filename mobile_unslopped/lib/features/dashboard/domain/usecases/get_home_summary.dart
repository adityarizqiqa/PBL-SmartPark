import '../entities/home_summary.dart';
import '../repositories/dashboard_repository.dart';

/// Memuat ringkasan beranda dari `GET /api/sessions/dashboard`.
class GetHomeSummary {
  const GetHomeSummary(this._repository);

  final DashboardRepository _repository;

  Future<HomeSummary> call() async {
    final dashboard = await _repository.fetch();
    return HomeSummary(dashboard: dashboard);
  }
}
