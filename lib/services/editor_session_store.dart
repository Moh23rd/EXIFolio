import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:shared_preferences/shared_preferences.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_look.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../models/photo_exif.dart';
import 'temp_storage.dart';

/// One photo slot in a saved editor session. A null slot is an empty box.
class EditorSessionSlot {
  const EditorSessionSlot({required this.path, this.exif});

  /// The source file when this slot is saved, or the saved copy when loaded.
  final String path;

  /// The EXIF the editor showed for this photo, including user edits.
  final PhotoExif? exif;
}

/// The editor state saved when the app goes to the background with unsaved
/// work, so a cold start can open the same frame again.
class EditorSession {
  const EditorSession({
    required this.templateId,
    required this.text,
    required this.signature,
    required this.textBox,
    required this.look,
    required this.paper,
    required this.aspect,
    required this.alignment,
    required this.slots,
  });

  final String templateId;
  final FrameText text;
  final String? signature;
  final String? textBox;
  final FrameLook look;
  final FramePaper? paper;
  final double? aspect;
  final CaptionAlignment? alignment;
  final List<EditorSessionSlot?> slots;
}

/// Stores one unsaved editor session on disk.
///
/// The state is one JSON record in shared preferences. The photos are copied
/// into the app files folder, so the cache clean at cold start cannot remove
/// them before the editor restores the frame.
class EditorSessionStore {
  const EditorSessionStore({this.rootPath});

  /// Tests pass a temp folder. The app keeps the default and uses filesDir.
  final String? rootPath;

  static const String _prefsKey = 'editor_session';
  static const String _folderName = 'exiffolio_session';
  static const int _version = 1;

  Future<Directory> _sessionDirectory() async {
    final root = rootPath == null
        ? await TempStorage.filesDirectory()
        : Directory(rootPath!);
    return Directory('${root.path}${Platform.pathSeparator}$_folderName');
  }

  /// Copies the photos and writes the state record.
  Future<void> save(EditorSession session) async {
    final dir = await _sessionDirectory();
    if (!await dir.exists()) await dir.create(recursive: true);

    final paths = <String?>[];
    final keep = <String>{};
    for (var index = 0; index < session.slots.length; index++) {
      final slot = session.slots[index];
      if (slot == null) {
        paths.add(null);
        continue;
      }
      final source = File(slot.path);
      if (!await source.exists()) {
        throw FileSystemException('The session photo is missing.', slot.path);
      }
      final target = File(
        '${dir.path}${Platform.pathSeparator}'
        'slot$index${_extensionOf(slot.path)}',
      );
      keep.add(target.path);
      if (source.absolute.path != target.absolute.path) {
        final part = File('${target.path}.part');
        await source.copy(part.path);
        await part.rename(target.path);
      }
      paths.add(target.path);
    }

    // Remove old slot copies that this session does not use.
    try {
      await for (final entry in dir.list(followLinks: false)) {
        if (entry is! File) continue;
        final name = entry.path.split(Platform.pathSeparator).last;
        if (!name.startsWith('slot')) continue;
        if (keep.contains(entry.path)) continue;
        await entry.delete();
      }
    } on Object {
      // A stale file clean is best effort.
    }

    final prefs = await SharedPreferences.getInstance();
    final written = await prefs.setString(
      _prefsKey,
      jsonEncode(_recordFor(session, paths)),
    );
    if (!written) {
      throw StateError('The editor session was not saved.');
    }
  }

  /// Reads the saved session. Returns null when there is no valid session.
  ///
  /// A stale session record with missing photos is removed.
  Future<EditorSession?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) {
        await _clearPhotos();
        return null;
      }
      return await _decode(raw);
    } on Object {
      // A broken session is removed, so it cannot fail at every start.
      await clear();
      return null;
    }
  }

  Future<EditorSession?> _decode(String raw) async {
    final record = jsonDecode(raw);
    if (record is! Map<String, dynamic>) {
      throw const FormatException('Bad session record.');
    }
    if (record['version'] != _version) {
      throw const FormatException('Unknown session version.');
    }
    final templateId = record['templateId'];
    if (templateId is! String || templateId.isEmpty) {
      throw const FormatException('Bad template id.');
    }
    final rawSlots = record['slots'];
    if (rawSlots is! List || rawSlots.isEmpty) {
      throw const FormatException('No photo slots.');
    }
    final slots = <EditorSessionSlot?>[];
    for (final rawSlot in rawSlots) {
      if (rawSlot == null) {
        slots.add(null);
        continue;
      }
      if (rawSlot is! Map) {
        throw const FormatException('Bad photo slot.');
      }
      final path = rawSlot['path'];
      if (path is! String || path.isEmpty) {
        throw const FormatException('Bad photo path.');
      }
      final file = File(path);
      if (!await file.exists() || await file.length() == 0) {
        throw const FormatException('The saved photo is missing.');
      }
      slots.add(
        EditorSessionSlot(path: path, exif: _exifFromJson(rawSlot['exif'])),
      );
    }
    if (!slots.any((slot) => slot != null)) {
      throw const FormatException('No saved photos.');
    }
    return EditorSession(
      templateId: templateId,
      text: _textFromJson(record['text']),
      signature: record['signature'] as String?,
      textBox: record['textBox'] as String?,
      look: _lookFromJson(record['look']),
      paper: _paperFromJson(record['paper']),
      aspect: (record['aspect'] as num?)?.toDouble(),
      alignment: _alignmentFromJson(record['alignment']),
      slots: slots,
    );
  }

  /// Removes the record but keeps the photo files, because the open editor
  /// may still read them. The next load or [clear] removes the files.
  Future<void> clearRecord() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } on Object {
      // A missed clean never breaks the editor.
    }
  }

  /// Removes the record and every saved photo copy.
  Future<void> clear() async {
    await clearRecord();
    await _clearPhotos();
  }

  Future<void> _clearPhotos() async {
    try {
      final dir = await _sessionDirectory();
      if (await dir.exists()) await dir.delete(recursive: true);
    } on Object {
      // A missed clean never breaks the editor.
    }
  }

  static String _extensionOf(String path) {
    final name = path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return '.img';
    final ext = name.substring(dot).toLowerCase();
    return RegExp(r'^\.[a-z0-9]{1,8}$').hasMatch(ext) ? ext : '.img';
  }

  static Map<String, Object?> _recordFor(
    EditorSession session,
    List<String?> paths,
  ) => {
    'version': _version,
    'templateId': session.templateId,
    'text': _textToJson(session.text),
    'signature': session.signature,
    'textBox': session.textBox,
    'look': {
      'placement': session.look.placement?.name,
      'mark': session.look.mark.name,
    },
    'paper': _paperToJson(session.paper),
    'aspect': session.aspect,
    'alignment': session.alignment?.name,
    'slots': [
      for (var index = 0; index < session.slots.length; index++)
        if (session.slots[index] case final slot?)
          {
            'path': paths[index],
            'exif': slot.exif == null ? null : _exifToJson(slot.exif!),
          }
        else
          null,
    ],
  };

  static Map<String, Object?> _textToJson(FrameText text) => {
    'headline': text.headline,
    'details': text.details,
    'date': text.date,
  };

  static FrameText _textFromJson(Object? value) {
    if (value is! Map) throw const FormatException('Bad text.');
    return FrameText(
      headline: value['headline'] as String?,
      details: value['details'] as String?,
      date: value['date'] as String?,
    );
  }

  static FrameLook _lookFromJson(Object? value) {
    if (value is! Map) throw const FormatException('Bad look.');
    final placement = value['placement'];
    final mark = value['mark'];
    return FrameLook(
      placement: placement is String
          ? CaptionPlacement.values.asNameMap()[placement]
          : null,
      mark: FrameMark.fromName(mark is String ? mark : null),
    );
  }

  static CaptionAlignment? _alignmentFromJson(Object? value) {
    if (value == null) return null;
    if (value is! String) throw const FormatException('Bad alignment.');
    final alignment = CaptionAlignment.values.asNameMap()[value];
    if (alignment == null) throw const FormatException('Bad alignment.');
    return alignment;
  }

  static Map<String, Object?>? _paperToJson(FramePaper? paper) {
    if (paper == null) return null;
    if (paper.color != null) {
      return {'kind': 'color', 'color': paper.color!.toARGB32()};
    }
    if (paper.blur) {
      return {'kind': 'blur', 'strength': paper.strength};
    }
    if (paper.adaptive) return {'kind': 'adaptive'};
    return {'kind': 'template'};
  }

  static FramePaper? _paperFromJson(Object? value) {
    if (value == null) return null;
    if (value is! Map) throw const FormatException('Bad paper.');
    switch (value['kind']) {
      case 'color':
        final argb = value['color'];
        if (argb is! int) throw const FormatException('Bad paper colour.');
        return FramePaper.color(Color(argb));
      case 'blur':
        final strength = value['strength'];
        return FramePaper.blur(
          strength: strength is num
              ? strength.toDouble()
              : FramePaper.defaultBlurStrength,
        );
      case 'adaptive':
        return const FramePaper.adaptive();
      case 'template':
        return const FramePaper.template();
      default:
        throw const FormatException('Bad paper kind.');
    }
  }

  static Map<String, Object?> _exifToJson(PhotoExif exif) => {
    'make': exif.make,
    'model': exif.model,
    'lens': exif.lens,
    'focalLength': exif.focalLength,
    'aperture': exif.aperture,
    'shutterSpeed': exif.shutterSpeed,
    'iso': exif.iso,
    'dateTaken': exif.dateTaken?.toIso8601String(),
    'latitude': exif.latitude,
    'longitude': exif.longitude,
    'placeName': exif.placeName,
    'tagCount': exif.tagCount,
  };

  static PhotoExif? _exifFromJson(Object? value) {
    if (value == null) return null;
    if (value is! Map) throw const FormatException('Bad EXIF.');
    final date = value['dateTaken'];
    return PhotoExif(
      make: value['make'] as String?,
      model: value['model'] as String?,
      lens: value['lens'] as String?,
      focalLength: value['focalLength'] as String?,
      aperture: value['aperture'] as String?,
      shutterSpeed: value['shutterSpeed'] as String?,
      iso: value['iso'] as String?,
      dateTaken: date is String ? DateTime.tryParse(date) : null,
      latitude: (value['latitude'] as num?)?.toDouble(),
      longitude: (value['longitude'] as num?)?.toDouble(),
      placeName: value['placeName'] as String?,
      tagCount: (value['tagCount'] as num?)?.toInt() ?? 0,
    );
  }
}
