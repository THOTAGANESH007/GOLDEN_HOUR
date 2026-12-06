import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/location_service.dart';
import '../data/nearby_models.dart';
import '../data/nearby_repository.dart';

class NearbyState {
  final NearbyCategory category;
  final int radiusMeters;
  final double latitude;
  final double longitude;
  final List<NearbyPlace> places;
  final NearbyPlace? selectedPlace;
  final bool showMap;
  final bool isLoading;
  final bool isCached;
  final String? errorMessage;

  const NearbyState({
    this.category = NearbyCategory.emergencyCenters,
    this.radiusMeters = 5000,
    this.latitude = 12.9716,
    this.longitude = 77.5946,
    this.places = const [],
    this.selectedPlace,
    this.showMap = true,
    this.isLoading = false,
    this.isCached = false,
    this.errorMessage,
  });

  NearbyState copyWith({
    NearbyCategory? category,
    int? radiusMeters,
    double? latitude,
    double? longitude,
    List<NearbyPlace>? places,
    NearbyPlace? selectedPlace,
    bool clearSelectedPlace = false,
    bool? showMap,
    bool? isLoading,
    bool? isCached,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NearbyState(
      category: category ?? this.category,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      places: places ?? this.places,
      selectedPlace:
          clearSelectedPlace ? null : (selectedPlace ?? this.selectedPlace),
      showMap: showMap ?? this.showMap,
      isLoading: isLoading ?? this.isLoading,
      isCached: isCached ?? this.isCached,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final nearbyLocationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final nearbyNotifierProvider =
    StateNotifierProvider<NearbyNotifier, NearbyState>((ref) {
  return NearbyNotifier(
    ref.watch(nearbyRepositoryProvider),
    ref.watch(nearbyLocationServiceProvider),
  );
});

class NearbyNotifier extends StateNotifier<NearbyState> {
  final NearbyRepository _repository;
  final LocationService _locationService;

  NearbyNotifier(this._repository, this._locationService)
      : super(const NearbyState());

  Future<void> initializeAndLoad() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final pos = await _locationService.getCurrentLocation();
    if (pos != null) {
      state = state.copyWith(latitude: pos.latitude, longitude: pos.longitude);
    }
    await loadNearby();
  }

  Future<void> loadNearby() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _repository.fetchNearby(
        category: state.category,
        latitude: state.latitude,
        longitude: state.longitude,
        radiusMeters: state.radiusMeters,
      );
      final sorted = List<NearbyPlace>.from(res.places)
        ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));

      state = state.copyWith(
        places: sorted,
        selectedPlace: sorted.isNotEmpty ? sorted.first : null,
        clearSelectedPlace: sorted.isEmpty,
        isCached: res.cached,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  Future<void> selectCategory(NearbyCategory category) async {
    if (state.category == category && state.places.isNotEmpty) return;
    state = state.copyWith(category: category, clearSelectedPlace: true);
    await loadNearby();
  }

  Future<void> setRadiusMeters(int radiusMeters) async {
    if (state.radiusMeters == radiusMeters) return;
    state = state.copyWith(radiusMeters: radiusMeters);
    await loadNearby();
  }

  void toggleMapView() {
    state = state.copyWith(showMap: !state.showMap);
  }

  void selectPlace(NearbyPlace place) {
    state = state.copyWith(selectedPlace: place);
  }
}
