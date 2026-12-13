import 'dart:convert';
import 'dart:io';

import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// A 64x64 HEIC made by libheif from a small colour square. It has no EXIF.
const _heicBase64 = 'AAAAHGZ0eXBoZWljAAAAAG1pZjFoZWljbWlhZgAAAVZtZXRhAAAAAAAAACFoZGxyAAAAAAAAAABwaWN0AAAAAAAAAAAAAAAAAAAAACJpbG9jAAAAAERAAAEAAQAAAAABegABAAAAAAAAACoAAAAjaWluZgAAAAAAAQAAABVpbmZlAgAAAAABAABodmMxAAAAAA5waXRtAAAAAAABAAAA1mlwcnAAAAC3aXBjbwAAAHhodmNDAQNwAAAAkAAAAAAAHvAA/P34+AAADwNgAAEAGEABDAH//wNwAAADAJAAAAMAAAMAHroCQGEAAQArQgEBA3AAAAMAkAAAAwAAAwAeoCCBBZbqSSmubgIaDAgAAAMAyAAAAwAIQGIAAQAHRAHBcrAiQAAAABNjb2xybmNseAABAA0ABoAAAAAUaXNwZQAAAAAAAABAAAAAQAAAABBwaXhpAAAAAAMICAgAAAAXaXBtYQAAAAAAAAABAAEEgQIDBAAAADJtZGF0AAAAJigBrwngITl1X//7Cf///GI3IfqdCnQc4Ir//ZEYO/oqR//3Kr+A';

const _heifChannel = MethodChannel('app.exifframe/heif');

Future<bool> _hasHeifDecoder() async {
  try {
    return await _heifChannel.invokeMethod<bool>('hasHeifDecoder') ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('opens a HEIC photo', (_) async {
    if (!await _hasHeifDecoder()) {
      markTestSkipped('This phone has no HEIF decoder.');
      return;
    }

    final file = File('${Directory.systemTemp.path}/heic_import_sample.heic')
      ..writeAsBytesSync(base64Decode(_heicBase64));
    addTearDown(() {
      if (file.existsSync()) file.deleteSync();
    });

    expect(await ImageFormat.fromFile(file.path), ImageFormat.heic);
    final session = await const PhotoSessionLoader().load(file.path);
    addTearDown(session.dispose);
    expect(session.preview.width, 64);
    expect(session.preview.height, 64);
  });
}
