import 'package:geocoding/geocoding.dart';

/// Prevedie GPS súradnice na adresu cez systémové služby Android/iOS.
/// Ak služba nie je dostupná alebo neodpovie do 5 sekúnd,
/// používateľ stále uvidí súradnice.
Future<String> resolveAddress(double latitude, double longitude) async {
  final fallback =
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';

  try {
    final results = await Geocoding()
        .placemarkFromCoordinates(latitude, longitude)
        .timeout(const Duration(seconds: 5));

    if (results.isEmpty) return fallback;

    final place = results.first;

    final components =
        [place.street, place.locality, place.postalCode, place.country]
            .whereType<String>()
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toSet();

    return components.isEmpty ? fallback : components.join(', ');
  } catch (_) {
    return fallback;
  }
}
