import 'package:url_launcher/url_launcher.dart';

class UpiLauncher {
  static Future<bool> launchPayment({
    required String vpa,
    required String name,
    required double amount,
    String? note,
  }) async {
    final uri = Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: {
        'pa': vpa,
        'pn': name,
        'am': amount.toStringAsFixed(2),
        'cu': 'INR',
        if (note != null && note.isNotEmpty) 'tn': note,
      },
    );

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
