import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../data/location_models.dart';
import '../domain/location_provider.dart';
import 'widgets/live_map_sections.dart';
import '../../../core/localization/l10n.dart';

// Kept for existing imports of the painter from this file.
export 'widgets/radar_map_painter.dart' show RadarMapPainter;

/// Live location radar: sharing on/off, safe-zone status and radius, and
/// nearby responders.
class LiveMapScreen extends ConsumerStatefulWidget {
  const LiveMapScreen({super.key});

  @override
  ConsumerState<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends ConsumerState<LiveMapScreen> {
  @override
  void initState() {
    super.initState();
    // Get a position fix as soon as the screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(locationNotifierProvider.notifier).startSharing();
    });
  }

  void _shareCoordinates(UserLocation? loc) {
    if (loc == null) return;
    final mapUrl =
        'https://maps.google.com/?q=${loc.latitude},${loc.longitude}';
    final l = context.l10n;
    Share.share(
      l.locationShareMessage(loc.latitude.toStringAsFixed(5),
          loc.longitude.toStringAsFixed(5), mapUrl),
      subject: l.locationShareSubject,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(locationNotifierProvider);
    final notifier = ref.read(locationNotifierProvider.notifier);
    final geofence = state.geofenceEvaluation;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.locationLiveEmergencyRadar,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: context.l10n.locationRefreshNearbyResponders,
            onPressed: notifier.refreshPeers,
          ),
          IconButton(
            icon: const Icon(Icons.share_location_rounded),
            tooltip: context.l10n.locationBroadcastGpsCoordinates,
            onPressed: () => _shareCoordinates(state.currentLocation),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: notifier.refreshPeers,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SharingStatusCard(
                      isSharing: state.isSharing,
                      onChanged: (on) =>
                          on ? notifier.startSharing() : notifier.stopSharing(),
                    ),
                    const SizedBox(height: 16),
                    if (geofence != null) ...[
                      GeofenceAlertBanner(evaluation: geofence),
                      const SizedBox(height: 16),
                    ],
                    RadarMapCard(state: state),
                    const SizedBox(height: 16),
                    SafeZoneCard(
                      radiusMeters: state.safeZone.radiusMeters,
                      currentLocation: state.currentLocation,
                      onRadiusChanged: notifier.updateSafeZoneRadius,
                      onAnchor: (loc) {
                        notifier.setSafeZoneCenter(loc.latitude, loc.longitude);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                context.l10n.locationSafeZoneCenterAnchoredTo),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    NearbyRespondersSection(peers: state.peers),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
