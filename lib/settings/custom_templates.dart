import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../frames/frame_look.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';

/// A design the user saved with a name. It keeps the look of the frame, so
/// the next photo can use it without the same edits again. The words of the
/// frame are not part of a template: each photo brings its own details.
class CustomTemplate {
  const CustomTemplate({
    required this.id,
    required this.name,
    required this.templateId,
    this.look = FrameLook.none,
    this.paper,
    this.aspect,
    this.alignment,
  });

  final String id;
  final String name;

  /// The built-in design under the saved changes.
  final String templateId;

  final FrameLook look;
  final FramePaper? paper;
  final double? aspect;
  final CaptionAlignment? alignment;

  CustomTemplate copyWith({String? name}) => CustomTemplate(
    id: id,
    name: name ?? this.name,
    templateId: templateId,
    look: look,
    paper: paper,
    aspect: aspect,
    alignment: alignment,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'templateId': templateId,
    'look': look.toJson(),
    'paper': paper?.toJson(),
    'aspect': aspect,
    'alignment': alignment?.name,
  };

  /// Reads a stored template. A record without an id, name or design throws a
  /// [FormatException].
  static CustomTemplate fromJson(Object? value) {
    if (value is! Map) throw const FormatException('Bad template.');
    final id = value['id'];
    final name = value['name'];
    final templateId = value['templateId'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Bad template id.');
    }
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Bad template name.');
    }
    if (templateId is! String || templateId.isEmpty) {
      throw const FormatException('Bad template design.');
    }
    final rawAspect = value['aspect'];
    final rawAlignment = value['alignment'];
    return CustomTemplate(
      id: id,
      name: name.trim(),
      templateId: templateId,
      look: FrameLook.fromJson(value['look']),
      paper: FramePaper.fromJson(value['paper']),
      aspect: rawAspect is num && rawAspect.isFinite && rawAspect > 0
          ? rawAspect.toDouble()
          : null,
      alignment: rawAlignment is String
          ? CaptionAlignment.values.asNameMap()[rawAlignment]
          : null,
    );
  }
}

/// Stores the user's own templates on the phone, in the order they show in
/// the template grid.
class CustomTemplates {
  const CustomTemplates._();

  static const _key = 'custom_templates';

  /// Reads the saved templates. A failed read returns an empty list; a broken
  /// record is skipped and does not hide the good ones.
  static Future<List<CustomTemplate>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_key) ?? const <String>[];
      final templates = <CustomTemplate>[];
      for (final entry in raw) {
        try {
          templates.add(CustomTemplate.fromJson(jsonDecode(entry)));
        } on Object {
          // Skip a broken template and keep the rest.
        }
      }
      return templates;
    } on Object {
      return const [];
    }
  }

  /// Saves the templates. Returns false when the phone did not store them.
  static Future<bool> save(List<CustomTemplate> templates) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setStringList(_key, [
        for (final template in templates) jsonEncode(template.toJson()),
      ]);
    } on Object {
      return false;
    }
  }
}
