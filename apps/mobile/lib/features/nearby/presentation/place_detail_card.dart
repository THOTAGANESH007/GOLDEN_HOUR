import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../data/nearby_models.dart';
import '../../../core/localization/l10n.dart';

class PlaceDetailCard extends StatelessWidget {
  final NearbyPlace place;
  final bool isSelected;
  final VoidCallback? onTap;
  final Future<void> Function(Uri uri)? onLaunchUri;

  const PlaceDetailCard({
    super.key,
    required this.place,
    this.isSelected = false,
    this.onTap,
    this.onLaunchUri,
  });

  Future<void> _launch(BuildContext context, Uri uri) async {
    if (onLaunchUri != null) {
      await onLaunchUri!(uri);
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.nearbyCouldNotOpenUri('$uri'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected
              ? AppColors.primary
              : theme.colorScheme.outline.withValues(alpha: 0.2),
          width: isSelected ? 1.8 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          place.address,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      place.formattedDistance,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (place.openNow != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: place.openNow!
                            ? AppColors.successLight
                            : AppColors.errorLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        place.openNow!
                            ? (place.openingHours ?? context.l10n.nearbyOpenNow)
                            : context.l10n.nearbyClosed,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: place.openNow!
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ),
                  if (place.rating != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 14, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(
                          place.rating!.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (place.phone != null && place.phone!.isNotEmpty)
                      OutlinedButton.icon(
                        key: Key('call_place_${place.placeId}'),
                        onPressed: () =>
                            _launch(context, Uri.parse('tel:${place.phone}')),
                        icon: const Icon(Icons.call_rounded, size: 16),
                        label: Text(context.l10n.nearbyCall),
                      ),
                    FilledButton.icon(
                      key: Key('directions_place_${place.placeId}'),
                      onPressed: () => _launch(context, place.directionsUri),
                      icon: const Icon(Icons.directions_rounded, size: 16),
                      label: Text(context.l10n.nearbyGetDirections),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
