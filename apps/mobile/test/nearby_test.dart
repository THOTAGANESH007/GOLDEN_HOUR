import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_hour/core/network/api_client.dart';
import 'package:golden_hour/core/services/location_service.dart';
import 'package:golden_hour/core/services/secure_storage_service.dart';
import 'package:golden_hour/features/nearby/data/nearby_models.dart';
import 'package:golden_hour/features/nearby/data/nearby_repository.dart';
import 'package:golden_hour/features/nearby/domain/nearby_provider.dart';
import 'package:golden_hour/features/nearby/presentation/nearby_screen.dart';

class _FakeNearbyRepository extends NearbyRepository {
  final Map<NearbyCategory, List<NearbyPlace>> byCategory;
  final List<NearbyCategory> requestedCategories = [];

  _FakeNearbyRepository(this.byCategory)
      : super(ApiClient(storageService: SecureStorageService()));

  @override
  Future<NearbyPlacesResult> fetchNearby({
    required NearbyCategory category,
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
  }) async {
    requestedCategories.add(category);
    return NearbyPlacesResult(
      category: category.apiValue,
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      places: byCategory[category] ?? const [],
    );
  }
}

class _MockLocationService extends LocationService {
  @override
  Future<LocationResult?> getCurrentLocation() async {
    return LocationResult(latitude: 12.9716, longitude: 77.5946);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final emergencyPlaces = [
    const NearbyPlace(
      placeId: 'ec-far',
      name: 'Manipal Trauma Hospital',
      category: 'emergency_centers',
      address: 'HAL Old Airport Rd',
      latitude: 12.9592,
      longitude: 77.6480,
      distanceMeters: 4200,
      phone: '+91-80-25024444',
      openNow: true,
      openingHours: 'Open 24 hours',
      rating: 4.5,
      mapsUrl: 'https://www.google.com/maps/dir/?api=1&destination=12.9592,77.648',
    ),
    const NearbyPlace(
      placeId: 'ec-near',
      name: "St. Martha's Casualty",
      category: 'emergency_centers',
      address: 'Nrupathunga Rd',
      latitude: 12.9735,
      longitude: 77.5880,
      distanceMeters: 740,
      phone: '+91-80-22275081',
      openNow: true,
      openingHours: 'Open 24 hours',
      rating: 4.7,
      mapsUrl: 'https://www.google.com/maps/dir/?api=1&destination=12.9735,77.588',
    ),
  ];

  final bloodBanks = [
    const NearbyPlace(
      placeId: 'bb-1',
      name: 'Red Cross Blood Bank',
      category: 'blood_banks',
      address: 'Race Course Rd',
      latitude: 12.9810,
      longitude: 77.5810,
      distanceMeters: 1650,
      phone: '+91-1910',
      openNow: true,
      mapsUrl: 'https://www.google.com/maps/dir/?api=1&destination=12.981,77.581',
    ),
  ];

  final pharmacies = [
    const NearbyPlace(
      placeId: 'ph-1',
      name: 'Apollo 24x7 Pharmacy',
      category: 'pharmacies',
      address: 'MG Road',
      latitude: 12.9750,
      longitude: 77.6010,
      distanceMeters: 520,
      openNow: true,
      mapsUrl: 'https://www.google.com/maps/dir/?api=1&destination=12.975,77.601',
    ),
  ];

  group('Phase 13 Widget Tests — Nearby Map, List & Category Tabs', () {
    testWidgets('nearby screen renders map markers and distance-sorted list',
        (tester) async {
      final repo = _FakeNearbyRepository({
        NearbyCategory.emergencyCenters: emergencyPlaces,
        NearbyCategory.bloodBanks: bloodBanks,
        NearbyCategory.pharmacies: pharmacies,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearbyRepositoryProvider.overrideWithValue(repo),
            nearbyLocationServiceProvider.overrideWithValue(_MockLocationService()),
          ],
          child: const MaterialApp(home: NearbyScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('nearby_map_view')), findsOneWidget);
      expect(find.byKey(const Key('nearby_places_list')), findsOneWidget);
      expect(find.byKey(const Key('map_marker_ec-near')), findsOneWidget);
      expect(find.text("St. Martha's Casualty"), findsOneWidget);
      expect(find.text('740 m'), findsOneWidget);
      expect(find.text('4.2 km'), findsOneWidget);

      // Nearest item sits above farther item vertically
      final nearTop = tester.getTopLeft(find.text("St. Martha's Casualty")).dy;
      final farTop = tester.getTopLeft(find.text('Manipal Trauma Hospital')).dy;
      expect(nearTop, lessThan(farTop));

      // Toggle map hidden / shown
      await tester.tap(find.byKey(const Key('toggle_map_list_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nearby_map_view')), findsNothing);
    });

    testWidgets('category tabs switch and filter results accurately',
        (tester) async {
      final repo = _FakeNearbyRepository({
        NearbyCategory.emergencyCenters: emergencyPlaces,
        NearbyCategory.bloodBanks: bloodBanks,
        NearbyCategory.pharmacies: pharmacies,
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearbyRepositoryProvider.overrideWithValue(repo),
            nearbyLocationServiceProvider.overrideWithValue(_MockLocationService()),
          ],
          child: const MaterialApp(home: NearbyScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nearby_tab_blood_banks')));
      await tester.pumpAndSettle();
      expect(find.text('Red Cross Blood Bank'), findsOneWidget);
      expect(find.text("St. Martha's Casualty"), findsNothing);

      await tester.tap(find.byKey(const Key('nearby_tab_pharmacies')));
      await tester.pumpAndSettle();
      expect(find.text('Apollo 24x7 Pharmacy'), findsOneWidget);
      expect(find.text('Red Cross Blood Bank'), findsNothing);
    });
  });

  group('Phase 13 Integration Test — Fetch -> Map Pin -> Directions', () {
    testWidgets(
        'fetches nearby centers -> displays on map -> taps Get Directions',
        (tester) async {
      final repo = _FakeNearbyRepository({
        NearbyCategory.emergencyCenters: emergencyPlaces,
      });
      Uri? launchedUri;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nearbyRepositoryProvider.overrideWithValue(repo),
            nearbyLocationServiceProvider.overrideWithValue(_MockLocationService()),
          ],
          child: MaterialApp(
            home: NearbyScreen(
              onLaunchUri: (uri) async {
                launchedUri = uri;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap map pin for nearer trauma center
      await tester.tap(find.byKey(const Key('map_marker_ec-near')));
      await tester.pumpAndSettle();

      // Tap Get Directions on the corresponding detail card
      final dirBtn = find.byKey(const Key('directions_place_ec-near'));
      await tester.ensureVisible(dirBtn);
      await tester.tap(dirBtn);
      await tester.pumpAndSettle();

      expect(launchedUri, isNotNull);
      expect(
        launchedUri.toString(),
        'https://www.google.com/maps/dir/?api=1&destination=12.9735,77.588',
      );
    });
  });
}
