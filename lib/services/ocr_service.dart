// lib/services/ocr_service.dart
// OCR fallback: đọc text từ ảnh chụp màn hình
import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  /// Nhận diện text từ file ảnh
  Future<OcrResult> recognizeFromFile(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognized = await _recognizer.processImage(inputImage);

      // Giữ nguyên thứ tự dòng theo vị trí Y
      final blocks = recognized.blocks;
      blocks.sort((a, b) {
        final ay = a.boundingBox.top;
        final by = b.boundingBox.top;
        return ay.compareTo(by);
      });

      final lines = <String>[];
      for (final block in blocks) {
        for (final line in block.lines) {
          final text = line.elements.map((e) => e.text).join(' ').trim();
          if (text.isNotEmpty) lines.add(text);
        }
      }

      return OcrResult(
        success: true,
        rawText: lines.join('\n'),
        lineCount: lines.length,
      );
    } catch (e) {
      return OcrResult(
        success: false,
        rawText: '',
        lineCount: 0,
        error: e.toString(),
      );
    }
  }

  void dispose() {
    _recognizer.close();
  }
}

class OcrResult {
  final bool success;
  final String rawText;
  final int lineCount;
  final String? error;

  OcrResult({
    required this.success,
    required this.rawText,
    required this.lineCount,
    this.error,
  });
}
