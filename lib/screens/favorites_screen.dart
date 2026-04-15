import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/place.dart';
import '../services/favorites_service.dart';
import 'main_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favoriler'),
        backgroundColor: Colors.teal,
      ),
      body: StreamBuilder<List<Place>>(
        stream: FavoritesService(userId: userId).favoritesStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'Favori yeriniz bulunmamaktadır.',
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          final favoritePlaces = snapshot.data!;

          return ListView.builder(
            itemCount: favoritePlaces.length,
            itemBuilder: (context, index) {
              final place = favoritePlaces[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.place, color: Colors.teal),
                  title: Text(place.name),
                  subtitle: Text(
                    'Enlem: ${place.latitude}, Boylam: ${place.longitude}',
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => MainScreen(
                          initialIndex: 0,
                          homeSubPage: "navigate",
                          selectedPlace: place,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
