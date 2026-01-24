import '../models/spending_wrapped.dart';

abstract class SpendingWrappedRepository {
  Stream<List<SpendingWrapped>> watchWrapped(String userId);

  Future<void> saveWrapped(SpendingWrapped wrapped);
}
