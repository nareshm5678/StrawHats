import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../models/nudge_log.dart';
import '../nudge_logs_repository.dart';

class InMemoryNudgeLogsRepository implements NudgeLogsRepository {
  InMemoryNudgeLogsRepository({List<NudgeLog>? seed}) {
    _logs = [...(seed ?? [])];
    _controller = StreamController<List<NudgeLog>>.broadcast();
    _emit();
  }

  final _uuid = const Uuid();
  late final StreamController<List<NudgeLog>> _controller;
  late List<NudgeLog> _logs;

  @override
  Stream<List<NudgeLog>> watchLogs(String userId) {
    return _controller.stream.map(
      (logs) => logs.where((log) => log.userId == userId).toList(),
    );
  }

  @override
  Future<String> addLog(NudgeLog log) async {
    final id = log.id.isEmpty ? _uuid.v4() : log.id;
    _logs.add(log.copyWith(id: id));
    _emit();
    return id;
  }

  void _emit() {
    _logs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _controller.add(List.unmodifiable(_logs));
  }
}
