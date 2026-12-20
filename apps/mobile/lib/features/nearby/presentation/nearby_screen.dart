import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/nearby_models.dart';
import '../domain/nearby_provider.dart';
import 'place_detail_card.dart';
import '../../../core/localization/l10n.dart';

class NearbyScreen extends ConsumerStatefulWidget {
  final Future<void> Function(Uri uri)? onLaunchUri;

  const NearbyScreen({super.key, this.onLaunchUri});

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen> {
  static const List<int> _radiusOptionsMeters = [2000, 5000, 10000, 25000];

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(nearbyNotifierProvider.notifier).initializeAndLoad(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nearbyNotifierProvider);
    final notifier = ref.read(nearbyNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.nearbyNearbyEmergencyCare),
        actions: [
          IconButton(
            key: const Key('toggle_map_list_button'),
            tooltip: state.showMap
                ? context.l10n.nearbyListOnly
                : context.l10n.nearbyShowMap,
            icon: Icon(
              state.showMap ? Icons.view_list_rounded : Icons.map_rounded,
            ),
            onPressed: notifier.toggleMapView,
          ),
          IconButton(
            tooltip: context.l10n.nearbyRefresh,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: notifier.loadNearby,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Category Tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: NearbyCategory.values.map((cat) {
                  final selected = state.category == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('nearby_tab_${cat.apiValue}'),
                      label: Text(cat.label),
                      selected: selected,
                      onSelected: (_) => notifier.selectCategory(cat),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Radius Selector Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Text(
                    context.l10n.nearbyRadius,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  ..._radiusOptionsMeters.map((r) {
                    final km = r ~/ 1000;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text('$km km'),
                        selected: state.radiusMeters == r,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => notifier.setRadiusMeters(r),
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Interactive Pin Map
            if (state.showMap)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: _NearbyPinMap(
                  key: const Key('nearby_map_view'),
                  userLat: state.latitude,
                  userLon: state.longitude,
                  radiusMeters: state.radiusMeters,
                  places: state.places,
                  selectedPlace: state.selectedPlace,
                  onSelectPlace: notifier.selectPlace,
                ),
              ),

            // Error banner
            if (state.errorMessage != null)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    state.errorMessage!,
                    style:
                        const TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ),
              ),

            // Results List sorted by distance
            Expanded(
              child: state.isLoading && state.places.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : state.places.isEmpty
                      ? Center(
                          child: Text(
                            context.l10n.nearbyNoFacilitiesFoundWithinSelected,
                          ),
                        )
                      : ListView.builder(
                          key: const Key('nearby_places_list'),
                          padding: AppSpacing.screenPadding,
                          itemCount: state.places.length,
                          itemBuilder: (context, index) {
                            final place = state.places[index];
                            return PlaceDetailCard(
                              place: place,
                              isSelected:
                                  state.selectedPlace?.placeId == place.placeId,
                              onTap: () => notifier.selectPlace(place),
                              onLaunchUri: widget.onLaunchUri,
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NearbyPinMap extends StatelessWidget {
  final double userLat;
  final double userLon;
  final int radiusMeters;
  final List<NearbyPlace> places;
  final NearbyPlace? selectedPlace;
  final ValueChanged<NearbyPlace> onSelectPlace;

  const _NearbyPinMap({
    super.key,
    required this.userLat,
    required this.userLon,
    required this.radiusMeters,
    required this.places,
    required this.selectedPlace,
    required this.onSelectPlace,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final cx = width / 2;
          final cy = height / 2;
          final maxPlotRadius = math.min(cx, cy) - 24;

          return Stack(
            children: [
              CustomPaint(
                size: Size(width, height),
                painter: _MapGridPainter(),
              ),
              // Current user position dot
              Positioned(
                left: cx - 10,
                top: cy - 10,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppColors.info,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
              // Facility pins plotted around center
              ...places.map((p) {
                final bearing = math.atan2(
                  p.longitude - userLon,
                  p.latitude - userLat,
                );
                final normDist =
                    (p.distanceMeters / radiusMeters).clamp(0.18, 0.92);
                final r = normDist * maxPlotRadius;
                final px = cx + r * math.sin(bearing);
                final py = cy - r * math.cos(bearing);
                final isSelected = selectedPlace?.placeId == p.placeId;

                return Positioned(
                  left: px - 16,
                  top: py - 24,
                  child: GestureDetector(
                    key: Key('map_marker_${p.placeId}'),
                    onTap: () => onSelectPlace(p),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: isSelected ? 32 : 26,
                          color:
                              isSelected ? AppColors.primary : AppColors.error,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              Positioned(
                right: 10,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    context.l10n.nearbyPlacesLengthNearbyRadiusmeters1000(
                        places.length, radiusMeters ~/ 1000),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final circlePaint = Paint()
      ..color = AppColors.info.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final maxR = math.min(size.width, size.height) / 2 - 12;
    canvas.drawCircle(center, maxR * 0.45, circlePaint);
    canvas.drawCircle(center, maxR * 0.9, circlePaint);

    final gridPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(center.dx, 0),
      Offset(center.dx, size.height),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, center.dy),
      Offset(size.width, center.dy),
      gridPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
