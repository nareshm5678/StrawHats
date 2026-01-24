import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../models/spending_challenge.dart';
import '../spending_challenges_repository.dart';

class InMemorySpendingChallengesRepository
    implements SpendingChallengesRepository {
  InMemorySpendingChallengesRepository({List<SpendingChallenge>? seed}) {
    _challenges = [...(seed ?? [])];
    _controller = StreamController<List<SpendingChallenge>>.broadcast();
    _emit();
  }

  final _uuid = const Uuid();
  late final StreamController<List<SpendingChallenge>> _controller;
  late List<SpendingChallenge> _challenges;

  @override
  Stream<List<SpendingChallenge>> watchChallenges(String userId) {
    return _controller.stream.map(
      (items) => items.where((item) => item.userId == userId).toList(),
    );
  }

  @override
  Future<String> addChallenge(SpendingChallenge challenge) async {
    final id = challenge.id.isEmpty ? _uuid.v4() : challenge.id;
    _challenges.add(challenge.copyWith(id: id));
    _emit();
    return id;
  }

  @override
  Future<void> updateChallenge(SpendingChallenge challenge) async {
    final index = _challenges.indexWhere((item) => item.id == challenge.id);
    if (index >= 0) {
      _challenges[index] = challenge;
    } else {
      _challenges.add(challenge);
    }
    _emit();
  }

  @override
  Future<void> deleteChallenge(String id) async {
    _challenges.removeWhere((item) => item.id == id);
    _emit();
  }

  void _emit() {
    _challenges.sort((a, b) => b.startDate.compareTo(a.startDate));
    _controller.add(List.unmodifiable(_challenges));
  }
}
