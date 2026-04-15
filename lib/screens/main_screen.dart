import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Firestore importu
import 'home_screen.dart';
import 'favorites_screen.dart';
import 'settings_screen.dart';
import 'listen_nearby_screen.dart';
import 'choice_screen.dart';
import '../models/place.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;
  final String homeSubPage;
  final Place? selectedPlace;

  const MainScreen({
    super.key,
    this.initialIndex = 0,
    this.homeSubPage = "listen",
    this.selectedPlace,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  List<Place> favoritePlaces = [];
  Place? selectedPlace;

  List<int> _navigationHistory = [];

  late int _selectedIndex;
  String _homeSubPage = "listen";

  final String userId =
      "kullaniciIdOrnegi"; // Burayı kendi kullanıcı ID'n ile değiştir

  late final FirebaseFirestore _firestore;

  @override
  void initState() {
    super.initState();
    _firestore = FirebaseFirestore.instance;
    _selectedIndex = widget.initialIndex;
    _homeSubPage = widget.homeSubPage;
    selectedPlace = widget.selectedPlace;

    if (_selectedIndex == 0 && (_homeSubPage.isEmpty || _homeSubPage == "")) {
      _homeSubPage = "listen";
    }

    _listenFavorites();
  }

  void _listenFavorites() {
    _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .snapshots()
        .listen((snapshot) {
          final favs = snapshot.docs.map((doc) {
            final data = doc.data();
            return Place.fromMap(data);
          }).toList();

          setState(() {
            favoritePlaces = favs;
          });
        });
  }

  String _getPlaceDocId(Place place) {
    return '${place.name}${place.latitude}${place.longitude}'.replaceAll(
      ' ',
      '_',
    );
  }

  bool isFavorite(Place place) {
    return favoritePlaces.any(
      (p) =>
          (p.latitude - place.latitude).abs() < 0.00001 &&
          (p.longitude - place.longitude).abs() < 0.00001,
    );
  }

  Future<void> _toggleFavorite(Place place) async {
    final docId = _getPlaceDocId(place);
    final docRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .doc(docId);

    if (isFavorite(place)) {
      // burayı değiştir
      await docRef.delete();
      setState(() {
        // Remove favori olan yeri toleranslı kontrol ile kaldır
        favoritePlaces.removeWhere(
          (p) =>
              (p.latitude - place.latitude).abs() < 0.00001 &&
              (p.longitude - place.longitude).abs() < 0.00001,
        );
        if (selectedPlace != null &&
            (selectedPlace!.latitude - place.latitude).abs() < 0.00001 &&
            (selectedPlace!.longitude - place.longitude).abs() < 0.00001) {
          selectedPlace = null;
        }
      });
    } else {
      await docRef.set(place.toMap());
      setState(() {
        favoritePlaces.add(place);
        selectedPlace = place;
      });
    }
  }

  void _setSelectedPlace(Place? place) {
    setState(() {
      selectedPlace = place;
    });
  }

  void _setHomeSubPage(String page) {
    setState(() {
      _homeSubPage = page;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget currentScreen;

    switch (_selectedIndex) {
      case 0:
        if (_homeSubPage == "listen") {
          currentScreen = ListenNearbyScreen();
        } else {
          currentScreen = HomeScreen(
            favoritePlaces: favoritePlaces,
            onToggleFavorite: _toggleFavorite,
            selectedPlace: selectedPlace,
            onSelectPlace: _setSelectedPlace,
          );
        }
        break;

      case 1:
        currentScreen = FavoritesScreen();
        break;

      case 2:
      default:
        currentScreen = const SettingsScreen();
        break;
    }

    return WillPopScope(
      onWillPop: () async {
        if (_navigationHistory.isNotEmpty) {
          setState(() {
            _selectedIndex = _navigationHistory.removeLast();
          });
          return false;
        }
        return true;
      },
      child: Scaffold(
        body: currentScreen,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() {
              if (_selectedIndex != index) {
                _navigationHistory.add(
                  _selectedIndex,
                ); // önceki indeksi yığına ekle
                _selectedIndex = index;
              }
              if (_selectedIndex == 0 &&
                  (_homeSubPage.isEmpty || _homeSubPage == "")) {
                _homeSubPage = "listen";
              }
            });
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Ana Sayfa'),
            BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Favoriler'),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings),
              label: 'Ayarlar',
            ),
          ],
          selectedItemColor: Colors.teal,
          unselectedItemColor: Colors.grey,
        ),
      ),
    );
  }
}
