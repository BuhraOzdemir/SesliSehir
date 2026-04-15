import 'package:flutter_tts/flutter_tts.dart';
import 'package:sesli_sehir/utils/settings_manager.dart';

class TTSService {
  static final FlutterTts _tts = FlutterTts();

  static Future<void> speak(String text) async {
    double rate = await SettingsManager.getSpeechRate();

    await _tts.setLanguage("tr-TR");

    await _tts.setSpeechRate(rate);
    await _tts.setPitch(1.0);

    var voices = await _tts.getVoices;
    var turkishVoice = voices.firstWhere(
      (voice) => voice['locale']?.toString().startsWith('tr') ?? false,
      orElse: () => null,
    );
    if (turkishVoice != null) {
      await _tts.setVoice(turkishVoice);
    } else {
      print("Türkçe ses bulunamadı, varsayılan ses kullanılacak.");
    }
    await _tts.speak(text);
  }
}
