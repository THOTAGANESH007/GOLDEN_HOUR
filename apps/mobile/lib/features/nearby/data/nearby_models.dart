enum NearbyCategory {
  emergencyCenters('emergency_centers', 'Emergency Centers', 'emergency-centers'),
  bloodBanks('blood_banks', 'Blood Banks', 'blood-banks'),
  pharmacies('pharmacies', 'Pharmacies', 'pharmacies');

  final String apiValue;
  final String label;
  final String endpointSlug;

  const NearbyCategory(this.apiValue, this.label, this.endpointSlug);
}

class NearbyPlace {
  final String placeId;
  final String name;
  final String category;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final String? phone;
  final bool? openNow;
  final String? openingHours;
  final double? rating;
  final String mapsUrl;

  const NearbyPlace({
    required this.placeId,
    required this.name,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    required this.mapsUrl,
    this.phone,
    this.openNow,
    this.openingHours,
    this.rating,
  });

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  Uri get directionsUri => Uri.parse(
        mapsUrl.isNotEmpty
            ? mapsUrl
            : 'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
      );

  factory NearbyPlace.fromJson(Map<String, dynamic> json) {
    return NearbyPlace(
      placeId: json['place_id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Medical Facility',
      category: json['category'] as String? ?? 'emergency_centers',
      address: json['address'] as String? ?? 'Address unavailable',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      distanceMeters: (json['distance_meters'] as num?)?.toDouble() ?? 0.0,
      phone: json['phone'] as String?,
      openNow: json['open_now'] as bool?,
      openingHours: json['opening_hours'] as String?,
      rating: (json['rating'] as num?)?.toDouble(),
      mapsUrl: json['maps_url'] as String? ?? '',
    );
  }
}

class NearbyPlacesResult {
  final String category;
  final double latitude;
  final double longitude;
  final int radiusMeters;
  final bool cached;
  final String source;
  final List<NearbyPlace> places;

  const NearbyPlacesResult({
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.places,
    this.cached = false,
    this.source = 'google_places',
  });

  factory NearbyPlacesResult.fromJson(Map<String, dynamic> json) {
    final rawPlaces = json['places'] as List<dynamic>? ?? const [];
    return NearbyPlacesResult(
      category: json['category'] as String? ?? 'emergency_centers',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      radiusMeters: (json['radius_meters'] as num?)?.toInt() ?? 5000,
      cached: json['cached'] as bool? ?? false,
      source: json['source'] as String? ?? 'google_places',
      places: rawPlaces
          .whereType<Map<String, dynamic>>()
          .map(NearbyPlace.fromJson)
          .toList(),
    );
  }
}
