import '../models/spending_challenge.dart';

abstract class SpendingChallengesRepository {
  Stream<List<SpendingChallenge>> watchChallenges(String userId);

  Future<String> addChallenge(SpendingChallenge challenge);

  Future<void> updateChallenge(SpendingChallenge challenge);

  Future<void> deleteChallenge(String id);
}
