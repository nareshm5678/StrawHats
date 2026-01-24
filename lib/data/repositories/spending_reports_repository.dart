import '../models/spending_report.dart';

abstract class SpendingReportsRepository {
  Stream<List<SpendingReport>> watchReports(String userId);

  Future<void> saveReport(SpendingReport report);
}
