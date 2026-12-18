import 'package:flutter_test/flutter_test.dart';
import 'package:fikraty/core/constants/api_constants.dart';
import 'package:fikraty/core/utils/url_helper.dart';

void main() {
  group('UrlHelper.resolve', () {
    test('handles null safely', () {
      expect(UrlHelper.resolve(null), isNull);
    });

    test('handles empty and whitespace strings safely', () {
      expect(UrlHelper.resolve(''), isNull);
      expect(UrlHelper.resolve('   '), isNull);
    });

    test('preserves absolute HTTPS URLs', () {
      const url = 'https://example.com/image.png';
      expect(UrlHelper.resolve(url), equals(url));
    });

    test('preserves external image URLs', () {
      const externalUrl = 'https://images.unsplash.com/photo-1534528741775-53994a69daeb';
      expect(UrlHelper.resolve(externalUrl), equals(externalUrl));
    });

    test('preserves absolute HTTP URLs', () {
      const url = 'http://cdn.example.org/avatars/user.jpg';
      expect(UrlHelper.resolve(url), equals(url));
    });

    test('resolves backend-relative paths with leading slash', () {
      const relative = '/files/avatars/user.png';
      final expected = '${ApiConstants.baseUrl}/files/avatars/user.png';
      expect(UrlHelper.resolve(relative), equals(expected));
    });

    test('resolves relative paths without leading slash', () {
      const relative = 'files/startups/42/logo.png';
      final expected = '${ApiConstants.baseUrl}/files/startups/42/logo.png';
      expect(UrlHelper.resolve(relative), equals(expected));
    });

    test('preserves local asset paths', () {
      const asset = 'assets/images/logo.png';
      expect(UrlHelper.resolve(asset), equals(asset));
    });

    test('preserves Android app cache local filesystem path without prepending backend URL', () {
      const androidPath = '/data/user/0/com.fikraty.app/cache/image_picker_123.jpg';
      expect(UrlHelper.resolve(androidPath), equals(androidPath));
      expect(UrlHelper.isNetworkUrl(UrlHelper.resolve(androidPath)), isFalse);
    });

    test('preserves Android external storage local path without prepending backend URL', () {
      const storagePath = '/storage/emulated/0/DCIM/Camera/photo_456.jpg';
      expect(UrlHelper.resolve(storagePath), equals(storagePath));
      expect(UrlHelper.isNetworkUrl(UrlHelper.resolve(storagePath)), isFalse);
    });

    test('preserves iOS app sandbox local path without prepending backend URL', () {
      const iosPath = '/private/var/mobile/Containers/Data/Application/ABC/tmp/photo.jpg';
      expect(UrlHelper.resolve(iosPath), equals(iosPath));
      expect(UrlHelper.isNetworkUrl(UrlHelper.resolve(iosPath)), isFalse);
    });

    test('preserves Windows local absolute path without prepending backend URL', () {
      const windowsPath = r'C:\Users\moham\AppData\Local\Temp\preview.jpg';
      expect(UrlHelper.resolve(windowsPath), equals(windowsPath));
      expect(UrlHelper.isNetworkUrl(UrlHelper.resolve(windowsPath)), isFalse);
    });

    test('strips file:// scheme and preserves local path', () {
      const fileUri = 'file:///storage/emulated/0/DCIM/photo.jpg';
      expect(UrlHelper.resolve(fileUri), equals('/storage/emulated/0/DCIM/photo.jpg'));
      expect(UrlHelper.isNetworkUrl(UrlHelper.resolve(fileUri)), isFalse);
    });
  });

  group('UrlHelper.isNetworkUrl', () {
    test('returns true for http and https', () {
      expect(UrlHelper.isNetworkUrl('http://localhost:5000/image.png'), isTrue);
      expect(UrlHelper.isNetworkUrl('https://example.com/image.png'), isTrue);
    });

    test('returns false for assets, local paths, null, and empty', () {
      expect(UrlHelper.isNetworkUrl(null), isFalse);
      expect(UrlHelper.isNetworkUrl(''), isFalse);
      expect(UrlHelper.isNetworkUrl('assets/logo.png'), isFalse);
      expect(UrlHelper.isNetworkUrl('/data/user/0/com.fikraty.app/cache/img.jpg'), isFalse);
      expect(UrlHelper.isNetworkUrl(r'C:\Users\temp.jpg'), isFalse);
    });
  });
}
