String normalizeMerchantKey(String value) {
  final cleaned = value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
  return cleaned.replaceAll(' ', '_');
}
