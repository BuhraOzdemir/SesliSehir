import 'dart:ui';

import 'package:flutter/material.dart';
import 'main_screen.dart'; // Navbar içeren ana ekran
import '../models/place.dart';

class ChoiceScreen extends StatelessWidget {
  final List<Place> favoritePlaces;
  final Place? selectedPlace;
  final void Function(Place place) onToggleFavorite;
  final void Function(Place? place) onSelectPlace;

  const ChoiceScreen({
    super.key,
    required this.favoritePlaces,
    required this.selectedPlace,
    required this.onToggleFavorite,
    required this.onSelectPlace,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          SizedBox.expand(
            child: Image.asset(
              'assets/images/backgroundcity.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(color: Colors.black.withOpacity(0.3)),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 40),
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.4)),
                    ),
                    child: const Text(
                      'Hoş Geldiniz',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            blurRadius: 10,
                            color: Colors.black45,
                            offset: Offset(2, 2),
                          ),
                        ],
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),

                  ElevatedButton.icon(
                    icon: const Icon(Icons.record_voice_over),
                    label: const Text('Çevredeki Yapıları Dinle'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.85),
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 50),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => MainScreen(
                            initialIndex: 0, // Alt navbar "Dinle"
                            homeSubPage:
                                "listen", // HomeScreen içinde 'Dinle' alt sayfası
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  ElevatedButton.icon(
                    icon: const Icon(Icons.directions),
                    label: const Text('Bir Yere Gitmek İstiyorum'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.85),
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 50),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => MainScreen(
                            initialIndex:
                                0, // Alt navbar "Ana Sayfa" (Gitmek istediğin yer)
                            homeSubPage:
                                "navigate", // HomeScreen içinde 'Git' alt sayfası
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
