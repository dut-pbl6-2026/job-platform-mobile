import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Writes bytes to a place the user picks in the system save dialog.
abstract class IFileSaver {
  /// False when the user closes the dialog without saving.
  Future<bool> save(String fileName, Uint8List bytes);
}

class DeviceFileSaver implements IFileSaver {
  const DeviceFileSaver();

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    final path = await FilePicker.saveFile(
      fileName: safeFileName(fileName),
      bytes: bytes,
    );
    return path != null;
  }

  /// Strips path separators and control characters from a server-given name.
  static String safeFileName(String name) {
    final cleaned = name
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_')
        .replaceAll(RegExp(r'^\.+'), '')
        .trim();
    return cleaned.isEmpty ? 'tep-tai-ve' : cleaned;
  }
}
