import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../models/merchant_mapping.dart';
import '../merchant_mapping_repository.dart';

class InMemoryMerchantMappingRepository implements MerchantMappingRepository {
  InMemoryMerchantMappingRepository({List<MerchantMapping>? seed}) {
    _mappings = [...(seed ?? [])];
    _controller = StreamController<List<MerchantMapping>>.broadcast();
    _emit();
  }

  final _uuid = const Uuid();
  late List<MerchantMapping> _mappings;
  late final StreamController<List<MerchantMapping>> _controller;

  @override
  Future<MerchantMapping?> fetchMapping({
    required String userId,
    required String merchantKey,
  }) async {
    try {
      return _mappings.firstWhere((mapping) =>
          mapping.userId == userId && mapping.merchantKey == merchantKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<List<MerchantMapping>> watchMappings(String userId) {
    return _controller.stream.map(
      (mappings) =>
          mappings.where((mapping) => mapping.userId == userId).toList(),
    );
  }

  @override
  Future<String> upsertMapping(MerchantMapping mapping) async {
    final index = _mappings.indexWhere((item) => item.id == mapping.id);
    if (index >= 0) {
      _mappings[index] = mapping;
      _emit();
      return mapping.id;
    }
    final id = mapping.id.isEmpty ? _uuid.v4() : mapping.id;
    _mappings.add(mapping.copyWith(id: id));
    _emit();
    return id;
  }

  void _emit() {
    _controller.add(List.unmodifiable(_mappings));
  }
}
