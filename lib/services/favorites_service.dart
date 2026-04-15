import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/place.dart';

class FavoritesService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Kullanıcı bazlı favoriler için userId parametresi kullanılabilir, eğer kullanıcı yönetimin varsa
  final String userId;

  FavoritesService({required this.userId});

  // Favorileri stream olarak dinle
  Stream<List<Place>> favoritesStream() {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Place.fromMap(doc.data())).toList(),
        );
  }

  // Favori ekle
  Future<void> addFavorite(Place place) async {
    final docRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .doc(_getPlaceDocId(place));
    await docRef.set(place.toMap());
  }

  // Favori çıkar
  Future<void> removeFavorite(Place place) async {
    final docRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .doc(_getPlaceDocId(place));

    await docRef.delete();
  }

  // Favori kontrolü için document id oluştur (örneğin isim+lat+lon)
  String _getPlaceDocId(Place place) {
    final lat = place.latitude.toStringAsFixed(6);
    final lon = place.longitude.toStringAsFixed(6);
    final name = place.name.trim().replaceAll(RegExp(r'\s+'), '_');
    return '${name}${lat}${lon}';
  }
}
