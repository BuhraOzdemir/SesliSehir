import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Kullanıcının daha önce kaydettiği yazı boyutunu oku
  final prefs = await SharedPreferences.getInstance();
  final textSize = prefs.getString('textSize') ?? 'Orta';

  double scaleFactor;
  if (textSize == 'Küçük') {
    scaleFactor = 0.9;
  } else if (textSize == 'Büyük') {
    scaleFactor = 1.3;
  } else {
    scaleFactor = 1.0;
  }

  // Uygulamayı başlat
  runApp(MyApp(textScaleFactor: scaleFactor));
}

class MyApp extends StatelessWidget {
  final double textScaleFactor;

  const MyApp({super.key, required this.textScaleFactor});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sesli Şehir',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.teal),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScaleFactor)),
          child: child!,
        );
      },

      // Uygulamanın giriş ekranı
      home: const LoginScreen(),
    );
  }
}
