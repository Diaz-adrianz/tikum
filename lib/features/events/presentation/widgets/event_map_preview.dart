import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:forui/forui.dart';
import 'package:latlong2/latlong.dart';
import 'package:tikum/core/strings.dart';

class EventMapPreview extends StatelessWidget {
  const EventMapPreview({
    required this.latitude,
    required this.longitude,
    super.key,
  });

  final double latitude;
  final double longitude;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final point = LatLng(latitude, longitude);

    return ClipRRect(
      borderRadius: theme.style.borderRadius.md,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: point,
            initialZoom: 15,
            backgroundColor: theme.colors.muted,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'app.project.kel4',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 40,
                  height: 40,
                  child: Icon(
                    FLucideIcons.mapPin,
                    size: 32,
                    color: theme.colors.primary,
                  ),
                ),
              ],
            ),
            SimpleAttributionLayer(
              backgroundColor: theme.colors.background,
              foregroundColor: theme.colors.mutedForeground,
              builder: (context) => Text(
                S.osmAttribution,
                style: theme.typography.body.xs.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
