class NearbyPlace {
  final Map<String, dynamic> json;
  const NearbyPlace(this.json);

  String get placeId => json['placeId'] as String;
  String get name => json['name'] as String;
  String get subcategory => json['subcategory'] as String;
}