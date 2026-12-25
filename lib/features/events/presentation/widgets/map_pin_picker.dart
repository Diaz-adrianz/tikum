import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:forui/forui.dart';
import 'package:latlong2/latlong.dart';
import 'package:tikum/core/strings.dart';

const _jakartaFallback = LatLng(-6.2, 106.816666);

Future<LatLng?> showMapPinPicker(
  BuildContext context, {
  LatLng? initial,
  LatLng? fallbackCenter,
}) => Navigator.of(context, rootNavigator: true).push<LatLng>(
  PageRouteBuilder<LatLng>(
    pageBuilder: (_, _, _) =>
        _MapPinPickerScreen(initial: initial, fallbackCenter: fallbackCenter),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

class _MapPinPickerScreen extends StatefulWidget {
  const _MapPinPickerScreen({this.initial, this.fallbackCenter});

  final LatLng? initial;
  final LatLng? fallbackCenter;

  @override
  State<_MapPinPickerScreen> createState() => _MapPinPickerScreenState();
}

class _MapPinPickerScreenState extends State<_MapPinPickerScreen> {
  LatLng? _pin;

  @override
  void initState() {
    super.initState();
    _pin = widget.initial;
  }

  void _cancel() => Navigator.of(context).pop();

  void _confirm() {
    final pin = _pin;
    if (pin != null) {
      Navigator.of(context).pop(pin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final center = widget.initial ?? widget.fallbackCenter ?? _jakartaFallback;
    final pin = _pin;

    return FScaffold(
      header: FHeader.nested(
        title: const Text(S.pickLocation),
        prefixes: [FHeaderAction.back(onPress: _cancel)],
      ),
      child: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: center,
              initialZoom: 15,
              backgroundColor: theme.colors.muted,
              onTap: (_, point) => setState(() => _pin = point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'app.project.kel4',
              ),
              if (pin != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: pin,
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
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: FButton(
                      variant: .outline,
                      onPress: _cancel,
                      child: const Text(S.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FButton(
                      onPress: pin == null ? null : _confirm,
                      child: const Text(S.apply),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
