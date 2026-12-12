import 'package:intl/intl.dart';

String? formatDistanceKm(double? km) {
  if (km == null) {
    return null;
  }
  if (km < 1) {
    return '${(km * 1000).round()} m';
  }
  return '${NumberFormat('#,##0.0', 'id_ID').format(km)} km';
}
