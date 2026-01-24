import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../models/spending_wrapped.dart';
import '../spending_wrapped_repository.dart';

class InMemorySpendingWrappedRepository implements SpendingWrappedRepository {
  InMemorySpendingWrappedRepository({List<SpendingWrapped>? seed}) {
    _wrapped = [...(seed ?? [])];
    _controller = StreamController<List<SpendingWrapped>>.broadcast();
    _emit();
  }

  final _uuid = const Uuid();
  late final StreamController<List<SpendingWrapped>> _controller;
  late List<SpendingWrapped> _wrapped;

  @override
  Stream<List<SpendingWrapped>> watchWrapped(String userId) {
    return _controller.stream.map(
      (items) => items.where((item) => item.userId == userId).toList(),
    );
  }

  @override
  Future<void> saveWrapped(SpendingWrapped wrapped) async {
    final id = wrapped.id.isEmpty ? _uuid.v4() : wrapped.id;
    final index = _wrapped.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _wrapped[index] = wrapped.copyWith(id: id);
    } else {
      _wrapped.add(wrapped.copyWith(id: id));
    }
    _emit();
  }

  void _emit() {
    _wrapped.sort((a, b) => b.year.compareTo(a.year));
    _controller.add(List.unmodifiable(_wrapped));
  }
}
