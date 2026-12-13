import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';

/// Turns GPS coordinates into a place name with the on-device geocoder.
///
/// There is no network call from EXIFolio itself: Android answers from its
/// own geocoder service, and the lookup can simply fail on a device without
/// one.
class PlaceLookup {
  const PlaceLookup();

  Future<String?> resolve(double latitude, double longitude) async {
    try {
      final marks = await Geocoding(locale: const Locale('en'))
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 3));
      if (marks.isEmpty) return null;
      final place = marks.first;
      final city = _first([
        place.locality,
        place.subAdministrativeArea,
        place.administrativeArea,
        place.name,
      ]);
      final country = _clean(place.country);
      if (city != null && country != null && city != country) {
        return '$city, $country';
      }
      return city ?? country;
    } on Object {
      return null;
    }
  }

  static String? _first(List<String?> values) {
    for (final value in values) {
      final clean = _clean(value);
      if (clean != null) return clean;
    }
    return null;
  }

  static String? _clean(String? value) {
    final clean = value?.trim();
    return (clean == null || clean.isEmpty) ? null : clean;
  }
}
