import 'package:url_launcher/url_launcher.dart';

Future<bool> launchExternal(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) {
    return false;
  }
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<bool> launchDirections({
  required double latitude,
  required double longitude,
}) async {
  final destinations = [
    Uri.parse('geo:$latitude,$longitude?q=$latitude,$longitude'),
    Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
    ),
    Uri.parse(
      'https://www.openstreetmap.org/directions?to=$latitude%2C$longitude',
    ),
  ];
  for (final uri in destinations) {
    try {
      if (await canLaunchUrl(uri) &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (_) {
      continue;
    }
  }
  return false;
}
