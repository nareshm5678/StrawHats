import '../models/nudge_log.dart';

abstract class NudgeLogsRepository {
  Stream<List<NudgeLog>> watchLogs(String userId);

  Future<String> addLog(NudgeLog log);
}
