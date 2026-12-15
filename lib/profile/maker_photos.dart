import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// The photo list for the maker card.
///
/// The list is one small JSON file in the public repository, so the maker can
/// add a photo without a new build: edit `profile/photos.json`, add the image
/// link, and the card reads it on its next visit. When the phone cannot read
/// the file, the last list that worked stays; when no list works, the card
/// uses the photos inside the app.
abstract final class MakerPhotos {
  /// The list, in the shape `{"photos": ["https://...jpg"]}`.
  static const listUrl =
      'https://raw.githubusercontent.com/Moh23rd/EXIFolio/main/'
      'profile/photos.json';

  /// The list the last visit read, so a phone with no network still turns.
  static const _storeKey = 'maker_photos';

  /// The list read in this run, so the maker card can start on it at once.
  static List<String>? _remembered;

  /// The list already read, if any. A page reads this on its first frame, so
  /// it never opens on the photos inside the app when a real list is known.
  static List<String> get remembered => _remembered ?? const [];

  /// The photo links. An empty list means the app uses its own photos.
  static Future<List<String>> load() async {
    final fresh = await _fetch();
    if (fresh == null) return cached();
    _remembered = fresh;
    await _store(jsonEncode(fresh));
    return fresh;
  }

  /// The list the last visit saw: from memory first, then from the phone.
  /// It answers without the network, so the right photo is on hand before the
  /// page opens. An empty list means there is no saved list yet.
  static Future<List<String>> cached() async {
    final known = _remembered;
    if (known != null) return known;
    final links = _parse(await _stored());
    if (links.isNotEmpty) _remembered = links;
    return links;
  }

  /// Reads the list. Null when the file cannot be read, so the caller keeps
  /// the list it has; an empty list is a real answer.
  static Future<List<String>?> _fetch() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client.getUrl(Uri.parse(listUrl));
      request.headers.set(HttpHeaders.userAgentHeader, 'EXIFolio');
      final response = await request.close().timeout(
        const Duration(seconds: 6),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return null;
      }
      return _parse(await response.transform(utf8.decoder).join());
    } on Object {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// The links a list holds. A file that is broken or holds nothing usable
  /// gives an empty list.
  static List<String> _parse(String? text) {
    if (text == null || text.trim().isEmpty) return const [];
    try {
      final data = jsonDecode(text);
      final list = data is Map ? data['photos'] : data;
      if (list is! List) return const [];
      return [
        for (final item in list)
          if (item is String && _isLink(item)) item.trim(),
      ];
    } on Object {
      return const [];
    }
  }

  /// Only a full link to a picture is used. A test build with a bad entry
  /// keeps the card working.
  static bool _isLink(String text) {
    final uri = Uri.tryParse(text.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        (uri.path.endsWith('.jpg') ||
            uri.path.endsWith('.jpeg') ||
            uri.path.endsWith('.png') ||
            uri.path.endsWith('.webp'));
  }

  static Future<String?> _stored() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_storeKey);
    } on Object {
      return null;
    }
  }

  static Future<void> _store(String text) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storeKey, text);
    } on Object {
      // The list still works for this visit.
    }
  }
}
