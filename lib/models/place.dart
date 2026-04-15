class Place {
  final String name;
  final double latitude;
  final double longitude;

  Place({required this.name, required this.latitude, required this.longitude});

  factory Place.fromMap(Map<String, dynamic> map) {
    return Place(
      name: map['name'] ?? '',
      latitude: (map['latitude'] is int)
          ? (map['latitude'] as int).toDouble()
          : map['latitude']?.toDouble() ?? 0.0,
      longitude: (map['longitude'] is int)
          ? (map['longitude'] as int).toDouble()
          : map['longitude']?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {'name': name, 'latitude': latitude, 'longitude': longitude};
  }

  bool equalsByCoordinates(Place other, {double epsilon = 0.000001}) {
    return (latitude - other.latitude).abs() < epsilon &&
        (longitude - other.longitude).abs() < epsilon;
  }

  bool equalsByNameAndCoordinates(Place other) {
    return name == other.name &&
        latitude == other.latitude &&
        longitude == other.longitude;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Place &&
          runtimeType == other.runtimeType &&
          equalsByCoordinates(other);

  @override
  int get hashCode => latitude.hashCode ^ longitude.hashCode;
}
