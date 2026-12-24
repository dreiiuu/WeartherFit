// WeartherFit – saves and loads clothing photos.
// Picks the right storage by itself: files on the phone, browser storage on web.
import 'dart:typed_data';

import 'photo_storage_web.dart' if (dart.library.io) 'photo_storage_io.dart' as storage;

class PhotoStore {
  PhotoStore._();

  /// Photos already read, so scrolling the closet doesn't reload them.
  static final _loaded = <String, Uint8List>{};

  static Future<void> save(String name, Uint8List bytes) async {
    await storage.writePhoto(name, bytes);
    _loaded[name] = bytes;
  }

  static Uint8List? cached(String name) => _loaded[name];

  static Future<Uint8List?> load(String name) async {
    final ready = _loaded[name];
    if (ready != null) return ready;
    final bytes = await storage.readPhoto(name);
    if (bytes != null) _loaded[name] = bytes;
    return bytes;
  }

  static Future<void> delete(String name) async {
    _loaded.remove(name);
    await storage.removePhoto(name);
  }
}
