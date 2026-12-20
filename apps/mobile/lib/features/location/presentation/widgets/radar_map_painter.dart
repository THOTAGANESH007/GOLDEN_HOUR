import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/location_models.dart';

/// Draws the radar: grid rings, crosshair, the safe-zone ring, nearby
/// responders (placed by bearing and distance) and the user's pulsing dot.
class RadarMapPainter extends CustomPainter {
  RadarMapPainter({
    required this.pulseValue,
    required this.safeZoneRadiusMeters,
    required this.currentLocation,
    required this.peers,
  });

  /// 0..1 animation progress of the user-marker pulse.
  final double pulseValue;
  final double safeZoneRadiusMeters;
  final UserLocation? currentLocation;
  final List<PeerMarker> peers;

  /// Distance shown at the radar's outer edge.
  static const double _rangeMeters = 2000;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) * 0.44;

    // Grid rings and crosshair.
    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(center, maxRadius * (i / 4), gridPaint);
    }
    canvas.drawLine(Offset(center.dx - maxRadius, center.dy),
        Offset(center.dx + maxRadius, center.dy), gridPaint);
    canvas.drawLine(Offset(center.dx, center.dy - maxRadius),
        Offset(center.dx, center.dy + maxRadius), gridPaint);

    // Safe-zone boundary.
    final safeZoneRadius = maxRadius * 0.65;
    canvas.drawCircle(
      center,
      safeZoneRadius,
      Paint()
        ..color = const Color(0xFF06B6D4).withValues(alpha: 0.05)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      safeZoneRadius,
      Paint()
        ..color = const Color(0xFF06B6D4).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Nearby responders.
    final me = currentLocation;
    if (me != null) {
      final peerPaint = Paint()
        ..color = const Color(0xFFF59E0B)
        ..style = PaintingStyle.fill;
      for (final peer in peers) {
        final dist = peer.distanceMeters ?? 300.0;
        final angle = math.atan2(
            peer.latitude - me.latitude, peer.longitude - me.longitude);
        final r = maxRadius * math.min(dist / _rangeMeters, 1.0);
        canvas.drawCircle(
          Offset(
              center.dx + r * math.cos(angle), center.dy - r * math.sin(angle)),
          6.0,
          peerPaint,
        );
      }
    }

    // The user, with a pulse.
    canvas.drawCircle(
      center,
      12.0 + pulseValue * 18.0,
      Paint()
        ..color =
            const Color(0xFF3B82F6).withValues(alpha: 0.4 * (1.0 - pulseValue)),
    );
    canvas.drawCircle(center, 8.0, Paint()..color = const Color(0xFF3B82F6));
    canvas.drawCircle(
      center,
      8.0,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant RadarMapPainter old) {
    return old.pulseValue != pulseValue ||
        old.safeZoneRadiusMeters != safeZoneRadiusMeters ||
        old.currentLocation != currentLocation ||
        old.peers.length != peers.length;
  }
}
