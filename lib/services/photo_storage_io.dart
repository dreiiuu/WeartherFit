// WeartherFit – photo files on the phone (Android).
// Used through PhotoStore, never directly.
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<File> _file(String name) async {
  final base = await getApplicationDocumentsDirectory();
  final folder = Directory('${base.path}/photos');
  await folder.create(recursive: true);
  return File('${folder.path}/$name');
}

Future<void> writePhoto(String name, Uint8List bytes) async =>
    (await _file(name)).writeAsBytes(bytes, flush: true);

Future<Uint8List?> readPhoto(String name) async {
  final f = await _file(name);
  return await f.exists() ? f.readAsBytes() : null;
}

Future<void> removePhoto(String name) async {
  final f = await _file(name);
  if (await f.exists()) await f.delete();
}
