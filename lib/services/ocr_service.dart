import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class OcrScanResult {
  final List<String> lines;
  final String imagePath;
  final String? detectedNim;
  final String? suggestedName;

  const OcrScanResult({
    required this.lines,
    required this.imagePath,
    this.detectedNim,
    this.suggestedName,
  });
}

class OcrService {
  final ImagePicker _picker = ImagePicker();

  Future<OcrScanResult?> scanText({
    ImageSource source = ImageSource.camera,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null) return null;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final recognized = await recognizer.processImage(inputImage);

      final lines = <String>[];
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          final text = line.text.trim();
          if (text.length >= 2) {
            lines.add(text);
          }
        }
      }

      String? detectedNim;
      String? suggestedName;

      final nimRegex = RegExp(r'\b\d{8,14}\b');
      for (final line in lines) {
        final match = nimRegex.firstMatch(line);
        if (match != null && detectedNim == null) {
          detectedNim = match.group(0);
        }
        if (suggestedName == null &&
            RegExp(r'^[A-Za-z.\s]{4,40}$').hasMatch(line) &&
            !line.toUpperCase().contains('UNIVERSITAS') &&
            !line.toUpperCase().contains('KARTU') &&
            !line.toUpperCase().contains('MAHASISWA') &&
            !line.toUpperCase().contains('FAKULTAS')) {
          suggestedName = line;
        }
      }

      return OcrScanResult(
        lines: lines,
        imagePath: picked.path,
        detectedNim: detectedNim,
        suggestedName: suggestedName,
      );
    } finally {
      await recognizer.close();
    }
  }
}
