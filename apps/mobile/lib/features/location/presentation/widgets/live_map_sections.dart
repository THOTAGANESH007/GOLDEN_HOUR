import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/services/geofence_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/location_models.dart';
import 'radar_map_painter.dart';
import '../../../../core/localization/l10n.dart';

/// Opens a point in the device's maps app (falls back to Google Maps web).
Future<void> openInMaps(BuildContext context, double lat, double lon) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final geoUri = Uri.parse('geo:$lat,$lon?q=$lat,$lon(Emergency Responder)');
  final webUri =
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lon');
  try {
    if (await canLaunchUrl(geoUri)) {
      await launchUrl(geoUri);
    } else {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  } catch (e) {
    messenger.showSnackBar(
        SnackBar(content: Text(l.locationCouldNotOpenMapE('$e'))));
  }
}

/// Live location sharing on/off.
class SharingStatusCard extends StatelessWidget {
  const SharingStatusCard({
    super.key,
    required this.isSharing,
    required this.onChanged,
  });

  final bool isSharing;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSharing
                    ? AppColors.success.withValues(alpha: 0.15)
                    : theme.colorScheme.onSurface.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSharing ? Icons.radar_rounded : Icons.location_off_rounded,
                color: isSharing ? AppColors.success : theme.hintColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSharing
                        ? context.l10n.locationLiveRadarActive
                        : context.l10n.locationLocationSharingPaused,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isSharing
                        ? context.l10n
                            .locationStreamingEncryptedCoordinatesToResponders
                        : context.l10n.locationEnableToViewNearbyPeers,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                  ),
                ],
              ),
            ),
            Switch(
              value: isSharing,
              activeThumbColor: AppColors.success,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

/// Inside / outside the safe zone.
class GeofenceAlertBanner extends StatelessWidget {
  const GeofenceAlertBanner({super.key, required this.evaluation});

  final GeofenceEvaluation evaluation;

  @override
  Widget build(BuildContext context) {
    final inZone = evaluation.isInSafeZone;
    final color = inZone ? AppColors.success : AppColors.error;
    return Semantics(
      liveRegion: !inZone,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: inZone ? AppColors.successLight : AppColors.errorLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(
              inZone ? Icons.shield_rounded : Icons.warning_amber_rounded,
              color: color,
              size: 26,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                evaluation.statusMessage,
                style: TextStyle(
                  color: inZone
                      ? const Color(0xFF22543D)
                      : const Color(0xFF742A2A),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dark radar canvas with coordinate and safe-zone readouts.
class RadarMapCard extends StatefulWidget {
  const RadarMapCard({super.key, required this.state});

  final LocationSharingState state;

  @override
  State<RadarMapCard> createState() => _RadarMapCardState();
}

class _RadarMapCardState extends State<RadarMapCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the OS "reduce motion" setting.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 0.5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final loc = state.currentLocation;
    final radius = state.safeZone.radiusMeters.toStringAsFixed(0);

    return Card(
      elevation: 4,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        color: const Color(0xFF0F172A),
        height: 280,
        width: double.infinity,
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => CustomPaint(
                size: const Size(double.infinity, 280),
                painter: RadarMapPainter(
                  pulseValue: _pulse.value,
                  safeZoneRadiusMeters: state.safeZone.radiusMeters,
                  currentLocation: loc,
                  peers: state.peers,
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: _Readout(
                border: Colors.white24,
                child: Row(
                  children: [
                    const Icon(Icons.my_location_rounded,
                        color: Colors.greenAccent, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      loc != null
                          ? '${loc.latitude.toStringAsFixed(4)}°, ${loc.longitude.toStringAsFixed(4)}°'
                          : context.l10n.locationAcquiringGpsFix,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: _Readout(
                border: Colors.cyanAccent.withValues(alpha: 0.5),
                child: Text(
                  context.l10n.locationSafeZoneRadiusM(radius),
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: FloatingActionButton.small(
                heroTag: 'center_radar_btn',
                tooltip: context.l10n.locationOpenMyLocationInMaps,
                backgroundColor: AppColors.primary,
                onPressed: loc == null
                    ? null
                    : () => openInMaps(context, loc.latitude, loc.longitude),
                child: const Icon(Icons.center_focus_strong_rounded,
                    color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({required this.border, required this.child});

  final Color border;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }
}

/// Safe-zone radius chips and "anchor to my position".
class SafeZoneCard extends StatelessWidget {
  const SafeZoneCard({
    super.key,
    required this.radiusMeters,
    required this.currentLocation,
    required this.onRadiusChanged,
    required this.onAnchor,
  });

  static const radii = [100.0, 250.0, 500.0, 1000.0, 2000.0];

  final double radiusMeters;
  final UserLocation? currentLocation;
  final ValueChanged<double> onRadiusChanged;
  final ValueChanged<UserLocation> onAnchor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = currentLocation;
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.security_rounded,
                    color: AppColors.info, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.locationEmergencySafeZonePerimeter,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.locationSelectBoundaryDistanceYouWill,
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final r in radii)
                  Builder(builder: (context) {
                    final selected = (radiusMeters - r).abs() < 1.0;
                    return ChoiceChip(
                      label: Text('${r.toStringAsFixed(0)} m'),
                      selected: selected,
                      selectedColor: AppColors.primary.withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        color: selected ? AppColors.primary : null,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (v) {
                        if (v) onRadiusChanged(r);
                      },
                    );
                  }),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            OutlinedButton.icon(
              onPressed: loc == null ? null : () => onAnchor(loc),
              icon: const Icon(Icons.pin_drop_rounded, size: 18),
              label: Text(context.l10n.locationAnchorSafeZoneCenterTo),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Responders near the user, with navigation buttons.
class NearbyRespondersSection extends StatelessWidget {
  const NearbyRespondersSection({super.key, required this.peers});

  final List<PeerMarker> peers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final any = peers.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                context.l10n.locationNearbyEmergencyResponders,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: any
                    ? AppColors.success.withValues(alpha: 0.15)
                    : theme.colorScheme.onSurface.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                context.l10n.locationPeersLengthActive(peers.length),
                style: TextStyle(
                  color: any ? AppColors.success : theme.hintColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!any)
          Container(
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1)),
            ),
            child: Column(
              children: [
                Icon(Icons.people_outline_rounded,
                    size: 36, color: theme.hintColor),
                const SizedBox(height: 8),
                Text(
                  context.l10n.locationNoActiveRespondersWithin10,
                  style: TextStyle(
                      color: theme.hintColor, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.locationRespondersWithinRangeWillAutomatically,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                ),
              ],
            ),
          )
        else
          for (final peer in peers)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.secondaryLight,
                  child: Icon(Icons.person_pin_circle_rounded,
                      color: AppColors.secondary),
                ),
                title: Text(peer.displayName,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  peer.distanceMeters != null
                      ? context.l10n
                          .locationPeerDistancemetersTostringasfixed0Meters(
                              peer.distanceMeters!.toStringAsFixed(0))
                      : context.l10n.locationActive,
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.navigation_rounded,
                      color: AppColors.primary),
                  tooltip: context.l10n.locationNavigateToResponder,
                  onPressed: () =>
                      openInMaps(context, peer.latitude, peer.longitude),
                ),
              ),
            ),
      ],
    );
  }
}
