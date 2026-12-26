// WeartherFit – prepares the .tflite file before it is loaded.
import 'dart:typed_data';

/// Colab saves the model so it can take any number of photos at once, written
/// as size -1. Chrome only accepts exact sizes, so this changes each -1 to 1:
/// one photo at a time. Nothing the model learned is changed.
Uint8List onePhotoAtATime(Uint8List model) {
  final bytes = Uint8List.fromList(model);
  final d = ByteData.sublistView(bytes);
  int u32(int at) => d.getUint32(at, Endian.little);
  int follow(int at) => at + u32(at);

  // A .tflite file is a tree of tables. This finds one field of a table.
  int? field(int table, int id) {
    final info = table - d.getInt32(table, Endian.little);
    final slot = 4 + id * 2;
    if (slot >= d.getUint16(info, Endian.little)) return null;
    final offset = d.getUint16(info + slot, Endian.little);
    return offset == 0 ? null : follow(table + offset);
  }

  Iterable<int> items(int? list) sync* {
    if (list == null) return;
    for (var i = 0; i < u32(list); i++) {
      yield list + 4 + i * 4;
    }
  }

  const subgraphs = 2, tensors = 0, flexibleShape = 7;
  for (final graph in items(field(follow(0), subgraphs))) {
    for (final tensor in items(field(follow(graph), tensors))) {
      for (final size in items(field(follow(tensor), flexibleShape))) {
        if (d.getInt32(size, Endian.little) < 0) d.setInt32(size, 1, Endian.little);
      }
    }
  }
  return bytes;
}
