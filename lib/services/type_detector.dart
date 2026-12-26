// WeartherFit – looks at a photo and guesses the clothing type.
// Runs on the device: the photo is never uploaded. If anything goes wrong it
// returns null, and the user simply picks the type as before.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_litert/flutter_litert.dart';

import '../logic/model_file.dart';
import '../logic/type_guess.dart';

class TypeDetector {
  TypeDetector._();

  static const _size = 224; // the photo size the model was trained on

  /// Loaded once, on the first photo.
  static Future<(CompiledModel, List<String>)>? _loading;

  static Future<(CompiledModel, List<String>)> _load() async {
    final file = await rootBundle.load('assets/ml/clothing_type.tflite');
    final names = await rootBundle.loadString('assets/ml/clothing_type_labels.txt');
    final model = await CompiledModel.fromBufferAsync(
      onePhotoAtATime(Uint8List.sublistView(file)),
      accelerators: const {Accelerator.cpu},
    );
    final labels = [
      for (final line in names.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    return (model, labels);
  }

  static Future<TypeGuess?> detect(Uint8List photo) async {
    try {
      return await _detect(photo).timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('Clothing type not detected: $e');
      _loading = null; // try loading again next time
      return null;
    }
  }

  static Future<TypeGuess?> _detect(Uint8List photo) async {
    final (model, labels) = await (_loading ??= _load());
    final scores = await model.runAsync([await _pixels(photo)]);
    return bestGuess(labels, scores.first);
  }

  /// The photo as 224 × 224 red, green and blue values from 0 to 255.
  static Future<Float32List> _pixels(Uint8List photo) async {
    final codec = await ui.instantiateImageCodec(photo, targetWidth: _size, targetHeight: _size);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    codec.dispose();
    final rgba = data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final rgb = Float32List(_size * _size * 3);
    for (var i = 0, o = 0; i < rgba.length; i += 4) {
      rgb[o++] = rgba[i].toDouble();
      rgb[o++] = rgba[i + 1].toDouble();
      rgb[o++] = rgba[i + 2].toDouble();
    }
    return rgb;
  }
}
