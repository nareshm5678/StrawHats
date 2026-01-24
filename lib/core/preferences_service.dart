import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  PreferencesService._(this._prefs, this.hourlyRateNotifier);

  static const _hourlyRateKey = 'hourly_rate';

  final SharedPreferences _prefs;
  final ValueNotifier<double?> hourlyRateNotifier;

  static Future<PreferencesService> load() async {
    final prefs = await SharedPreferences.getInstance();
    final hourlyRate = prefs.getDouble(_hourlyRateKey);
    return PreferencesService._(prefs, ValueNotifier<double?>(hourlyRate));
  }

  double? get hourlyRate => hourlyRateNotifier.value;

  Future<void> setHourlyRate(double? value) async {
    if (value == null) {
      await _prefs.remove(_hourlyRateKey);
    } else {
      await _prefs.setDouble(_hourlyRateKey, value);
    }
    hourlyRateNotifier.value = value;
  }
}
