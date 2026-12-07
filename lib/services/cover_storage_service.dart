import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CoverStorageService {
  final ImagePicker _picker = ImagePicker();

  Future<String?> pickAndSaveCover({
    required ImageSource source,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1000,
    );
    if (picked == null) return null;
    return saveFromExistingFile(picked.path);
  }

  Future<String> saveFromExistingFile(String sourcePath) async {
    final appDir = await getApplicationDocumentsDirectory();
    final coversDir = Directory(p.join(appDir.path, 'book_covers'));
    if (!await coversDir.exists()) {
      await coversDir.create(recursive: true);
    }

    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final fileName = 'cover_${DateTime.now().millisecondsSinceEpoch}$ext';
    final savedPath = p.join(coversDir.path, fileName);

    final savedFile = await File(sourcePath).copy(savedPath);
    return savedFile.path;
  }
}
