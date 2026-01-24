import '../models/merchant_mapping.dart';

abstract class MerchantMappingRepository {
  Future<MerchantMapping?> fetchMapping({
    required String userId,
    required String merchantKey,
  });

  Stream<List<MerchantMapping>> watchMappings(String userId);

  Future<String> upsertMapping(MerchantMapping mapping);
}
