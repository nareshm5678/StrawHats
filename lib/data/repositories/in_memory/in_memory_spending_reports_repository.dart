import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../models/spending_report.dart';
import '../spending_reports_repository.dart';

class InMemorySpendingReportsRepository implements SpendingReportsRepository {
  InMemorySpendingReportsRepository({List<SpendingReport>? seed}) {
    _reports = [...(seed ?? [])];
    _controller = StreamController<List<SpendingReport>>.broadcast();
    _emit();
  }

  final _uuid = const Uuid();
  late final StreamController<List<SpendingReport>> _controller;
  late List<SpendingReport> _reports;

  @override
  Stream<List<SpendingReport>> watchReports(String userId) {
    return _controller.stream.map(
      (reports) => reports.where((report) => report.userId == userId).toList(),
    );
  }

  @override
  Future<void> saveReport(SpendingReport report) async {
    final id = report.id.isEmpty ? _uuid.v4() : report.id;
    final index = _reports.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _reports[index] = report.copyWith(id: id);
    } else {
      _reports.add(report.copyWith(id: id));
    }
    _emit();
  }

  void _emit() {
    _reports.sort((a, b) => b.periodStart.compareTo(a.periodStart));
    _controller.add(List.unmodifiable(_reports));
  }
}
