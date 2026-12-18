import '../constants/api_constants.dart';

abstract final class UrlHelper {
  /// Checks if a string represents an absolute local filesystem path or file URI.
  static bool isLocalFilePath(String? path) {
    if (path == null) return false;
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;

    // Explicit file:// URI
    if (trimmed.startsWith('file://')) {
      return true;
    }

    // Windows absolute path: C:\..., D:/..., etc.
    if (RegExp(r'^[a-zA-Z]:[/\\]').hasMatch(trimmed)) {
      return true;
    }

    // Android, iOS, macOS, and Linux local filesystem roots
    if (trimmed.startsWith('/data/') ||
        trimmed.startsWith('/storage/') ||
        trimmed.startsWith('/sdcard/') ||
        trimmed.startsWith('/var/') ||
        trimmed.startsWith('/private/') ||
        trimmed.startsWith('/Users/') ||
        trimmed.startsWith('/home/') ||
        trimmed.startsWith('/tmp/')) {
      return true;
    }

    return false;
  }

  /// Converts public Google Drive share/viewer links into direct CDN image URLs.
  static String normalizeGoogleDriveUrl(String url) {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return trimmed;

    final host = uri.host.toLowerCase();
    if (host != 'drive.google.com' && host != 'drive.usercontent.google.com') {
      return trimmed;
    }

    String? fileId;

    // 1. /file/d/<FILE_ID>/...
    final segments = uri.pathSegments;
    final dIdx = segments.indexOf('d');
    if (dIdx != -1 && dIdx + 1 < segments.length) {
      final candidate = segments[dIdx + 1].trim();
      if (candidate.isNotEmpty) {
        fileId = candidate;
      }
    }

    // 2. ?id=<FILE_ID> (open?id=..., uc?id=..., thumbnail?id=..., download?id=...)
    if (fileId == null || fileId.isEmpty) {
      final qId = uri.queryParameters['id']?.trim();
      if (qId != null && qId.isNotEmpty) {
        fileId = qId;
      }
    }

    if (fileId != null && fileId.isNotEmpty) {
      return 'https://lh3.googleusercontent.com/d/$fileId';
    }

    return trimmed;
  }

  /// Resolves any relative or absolute image/file path.
  /// - Returns `null` if [path] is null, empty, or whitespace-only.
  /// - Normalizes Google Drive share URLs into direct image URLs.
  /// - Preserves absolute HTTP / HTTPS URLs unchanged.
  /// - Preserves local asset paths (`assets/...`) and data URIs unchanged.
  /// - Preserves local mobile/desktop file paths unchanged (or strips `file://`).
  /// - Prepends [ApiConstants.baseUrl] to backend-relative paths (e.g. `/files/...`).
  static String? resolve(String? path) {
    if (path == null) return null;
    final trimmed = path.trim();
    if (trimmed.isEmpty) return null;

    // Already an absolute HTTP / HTTPS URL
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return normalizeGoogleDriveUrl(trimmed);
    }

    // Local asset path or data URI
    if (trimmed.startsWith('assets/') || trimmed.startsWith('data:')) {
      return trimmed;
    }

    // Local device filesystem path (mobile or desktop)
    if (isLocalFilePath(trimmed)) {
      if (trimmed.startsWith('file://')) {
        return trimmed.replaceFirst('file://', '');
      }
      return trimmed;
    }

    // Normalize backend-relative path and prepend baseUrl
    final base = ApiConstants.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$base$cleanPath';
  }

  /// Checks if a resolved path is a network URL (HTTP/HTTPS).
  static bool isNetworkUrl(String? path) {
    if (path == null) return false;
    final lower = path.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }
}
