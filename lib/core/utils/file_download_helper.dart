import 'dart:typed_data';
import 'file_download_helper_stub.dart'
    if (dart.library.html) 'file_download_helper_web.dart';

Future<void> downloadBytesToDevice(
  Uint8List bytes,
  String fileName, {
  String mimeType = 'application/pdf',
}) =>
    platformDownloadBytes(bytes, fileName, mimeType: mimeType);
