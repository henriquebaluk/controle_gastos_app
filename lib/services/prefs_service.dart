import 'package:shared_preferences/shared_preferences.dart';

class PrefsService {
  static const _kCurrency = 'currency';
  static const _kDailyLimit = 'daily_limit';

  Future<void> setCurrency(String symbol) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCurrency, symbol);
  }

  Future<String> getCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kCurrency) ?? 'R\$';
  }

  Future<void> setDailyLimit(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kDailyLimit, value);
  }

  Future<double> getDailyLimit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_kDailyLimit) ?? 0.0;
  }
}
