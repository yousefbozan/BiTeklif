import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

class PickedImage {
  const PickedImage(
      {required this.name,
      required this.bytes,
      required this.extension,
      required this.mimeType});

  final String name;
  final Uint8List bytes;
  final String extension;
  final String mimeType;
}

/// The type comes from the file's own first bytes, not from its name.
({String extension, String mimeType})? sniffImageType(Uint8List bytes) {
  bool matches(int offset, List<int> signature) {
    if (bytes.length < offset + signature.length) return false;
    for (var i = 0; i < signature.length; i++) {
      if (bytes[offset + i] != signature[i]) return false;
    }
    return true;
  }

  if (matches(0, const [0xFF, 0xD8, 0xFF])) {
    return (extension: 'jpg', mimeType: 'image/jpeg');
  }
  if (matches(0, const [0x89, 0x50, 0x4E, 0x47])) {
    return (extension: 'png', mimeType: 'image/png');
  }
  if (matches(0, const [0x52, 0x49, 0x46, 0x46]) &&
      matches(8, const [0x57, 0x45, 0x42, 0x50])) {
    return (extension: 'webp', mimeType: 'image/webp');
  }
  return null;
}

/// Null when the user cancels. Throws a [StateError] with a Turkish message
/// for an unsupported or oversized file.
Future<PickedImage?> pickImage(
    {ImageSource source = ImageSource.gallery,
    int maxBytes = 15 * 1024 * 1024}) async {
  final XFile? file;
  try {
    file = await ImagePicker()
        .pickImage(source: source, maxWidth: 2048, imageQuality: 85);
  } catch (_) {
    throw StateError(
        'Fotoğraf seçilemedi. Uygulama izinlerini kontrol edin.');
  }
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  final type = sniffImageType(bytes);
  if (type == null) {
    throw StateError('Yalnızca JPG, PNG veya WEBP yüklenebilir.');
  }
  if (bytes.length > maxBytes) {
    throw StateError(
        'Dosya en fazla ${maxBytes ~/ (1024 * 1024)} MB olabilir.');
  }
  return PickedImage(
    name: file.name,
    bytes: bytes,
    extension: type.extension,
    mimeType: type.mimeType,
  );
}
