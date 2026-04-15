import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double speechRate = 1.0;
  String textSize = 'Orta';
  double pitch = 1.0;

  final FlutterTts tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      speechRate = prefs.getDouble('speechRate') ?? 1.0;
      textSize = prefs.getString('textSize') ?? 'Orta';
      pitch = prefs.getDouble('pitch') ?? 1.0;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('speechRate', speechRate);
    await prefs.setString('textSize', textSize);
    await prefs.setDouble('pitch', pitch);
  }

  Future<void> _testVoice() async {
    await tts.setLanguage("tr-TR");
    await tts.setSpeechRate(speechRate);
    await tts.setPitch(pitch);
    await tts.setVoice({"name": "tr-tr-x-mfm-local", "locale": "tr-TR"});
    await tts.speak("Merhaba, bu bir test mesajıdır.");
  }

  Widget buildSettingCard({required Widget child}) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            buildSettingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Konuşma Hızı",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Slider(
                    value: speechRate,
                    onChanged: (value) {
                      setState(() {
                        speechRate = value;
                      });
                      _saveSettings();
                    },
                    min: 0.5,
                    max: 2.0,
                    divisions: 6,
                    label: "${speechRate.toStringAsFixed(1)}x",
                  ),
                ],
              ),
            ),
            buildSettingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Ses Tonu (İncelik / Kalınlık)",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Slider(
                    value: pitch,
                    onChanged: (value) {
                      setState(() {
                        pitch = value;
                      });
                      _saveSettings();
                    },
                    min: 0.5,
                    max: 2.0,
                    divisions: 6,
                    label: pitch < 1.0
                        ? "Kalın"
                        : pitch == 1.0
                        ? "Normal"
                        : "İnce",
                  ),
                ],
              ),
            ),
            buildSettingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Yazı Boyutu",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: textSize,
                    items: const [
                      DropdownMenuItem(value: 'Küçük', child: Text('Küçük')),
                      DropdownMenuItem(value: 'Orta', child: Text('Orta')),
                      DropdownMenuItem(value: 'Büyük', child: Text('Büyük')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        textSize = value!;
                      });
                      _saveSettings();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _testVoice,
              icon: const Icon(Icons.volume_up),
              label: const Text("Sesi Test Et"),
            ),
          ],
        ),
      ),
    );
  }
}
