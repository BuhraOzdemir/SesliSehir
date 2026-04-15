import 'package:shared_preferences/shared_preferences.dart';

class SettingsManager {
  static const _speechRateKey = 'speechRate';
  static const _voiceTypeKey = 'voiceType';
  static const _textSizeKey = 'textSize';

  static Future<double> getSpeechRate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_speechRateKey) ?? 0.8;
  }

  static Future<String> getVoiceType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_voiceTypeKey) ?? 'Varsayılan';
  }

  static Future<String> getTextSize() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_textSizeKey) ?? 'Orta';
  }

  static Future<void> setSpeechRate(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_speechRateKey, value);
  }

  static Future<void> setVoiceType(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_voiceTypeKey, value);
  }

  static Future<void> setTextSize(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_textSizeKey, value);
  }
}
