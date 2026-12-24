// WeartherFit – photos in the browser, for the Chrome preview only.
// A browser has no app folder, so photos go into its small storage (about
// 5 MB in total). The phone version saves real files instead.
import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

String _key(String name) => 'wf_photo_$name';

Future<void> writePhoto(String name, Uint8List bytes) async {
  final p = await SharedPreferences.getInstance();
  await p.setString(_key(name), base64Encode(bytes));
}

Future<Uint8List?> readPhoto(String name) async {
  final raw = (await SharedPreferences.getInstance()).getString(_key(name));
  return raw == null ? null : base64Decode(raw);
}

Future<void> removePhoto(String name) async {
  await (await SharedPreferences.getInstance()).remove(_key(name));
}
