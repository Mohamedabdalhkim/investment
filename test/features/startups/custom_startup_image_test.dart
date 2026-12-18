import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fikraty/core/constants/api_constants.dart';
import 'package:fikraty/features/startups/presentation/widgets/custom_startup_image.dart';

void main() {
  group('CustomStartupImage Widget Tests', () {
    testWidgets('renders fallback widget safely when imagePath is null', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CustomStartupImage(
              imagePath: null,
              placeholder: Text('Placeholder Widget'),
            ),
          ),
        ),
      );

      expect(find.text('Placeholder Widget'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('renders default broken icon when imagePath is empty and no placeholder given', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CustomStartupImage(imagePath: ''),
          ),
        ),
      );

      expect(find.byIcon(Icons.broken_image_rounded), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('resolves backend-relative URL and creates Image.network without calling Image.file', (tester) async {
      const relativePath = '/files/avatars/user_42.png';
      final expectedResolvedUrl = '${ApiConstants.baseUrl}/files/avatars/user_42.png';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CustomStartupImage(imagePath: relativePath),
          ),
        ),
      );

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);

      final imageWidget = tester.widget<Image>(imageFinder);
      expect(imageWidget.image, isA<NetworkImage>());
      final networkImage = imageWidget.image as NetworkImage;
      expect(networkImage.url, equals(expectedResolvedUrl));
    });

    testWidgets('creates Image.network for absolute external HTTPS URLs', (tester) async {
      const externalUrl = 'https://images.unsplash.com/photo-1534528741775-53994a69daeb';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CustomStartupImage(imagePath: externalUrl),
          ),
        ),
      );

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);

      final imageWidget = tester.widget<Image>(imageFinder);
      expect(imageWidget.image, isA<NetworkImage>());
      final networkImage = imageWidget.image as NetworkImage;
      expect(networkImage.url, equals(externalUrl));
    });

    testWidgets('creates Image.asset when asset path is supplied', (tester) async {
      const assetPath = 'assets/images/placeholder.png';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CustomStartupImage(imagePath: assetPath),
          ),
        ),
      );

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);

      final imageWidget = tester.widget<Image>(imageFinder);
      expect(imageWidget.image, isA<AssetImage>());
      final assetImage = imageWidget.image as AssetImage;
      expect(assetImage.assetName, equals(assetPath));
    });

    testWidgets('renders local file with Image.file when local file exists on disk', (tester) async {
      // Create a temporary file on disk representing a picked photo
      final tempDir = Directory.systemTemp.createTempSync('custom_image_test');
      final tempFile = File('${tempDir.path}/picked_photo.jpg');
      tempFile.writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46]);

      try {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomStartupImage(imagePath: tempFile.path),
            ),
          ),
        );

        final imageFinder = find.byType(Image);
        expect(imageFinder, findsOneWidget);

        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.image, isA<FileImage>());
        final fileImage = imageWidget.image as FileImage;
        expect(fileImage.file.path, equals(tempFile.path));
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets('safely displays fallback when a mobile local path does not exist on disk', (tester) async {
      const nonExistentPath = '/data/user/0/com.fikraty.app/cache/nonexistent_image.jpg';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CustomStartupImage(
              imagePath: nonExistentPath,
              placeholder: Text('Missing File Fallback'),
            ),
          ),
        ),
      );

      expect(find.text('Missing File Fallback'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });
}
