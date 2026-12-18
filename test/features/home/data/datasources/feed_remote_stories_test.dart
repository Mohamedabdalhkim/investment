import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fikraty/core/network/api_client.dart';
import 'package:fikraty/core/network/network_exceptions.dart';
import 'package:fikraty/features/home/data/datasources/feed_remote_data_source.dart';
import 'package:fikraty/features/home/data/models/story_model.dart';
import 'package:fikraty/features/home/domain/entities/feed_mode.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late MockApiClient mockApiClient;
  late FeedRemoteDataSourceImpl dataSource;

  setUpAll(() {
    registerFallbackValue(FormData());
  });

  setUp(() {
    mockApiClient = MockApiClient();
    dataSource = FeedRemoteDataSourceImpl(apiClient: mockApiClient);
  });

  final sampleTrayJson = [
    {
      'authorUserId': 10,
      'authorName': 'Tariq Al-Sabah',
      'authorAvatarUrl': 'https://example.com/tariq.jpg',
      'authorFirmName': 'Kuwait Angel Network',
      'authorInvestorType': 'Angel',
      'authorStartupId': 55,
      'startupName': 'FinPulse',
      'startupLogoUrl': 'https://example.com/finpulse.jpg',
      'hasUnviewed': true,
      'isYourStory': false,
      'latestStoryCreatedAt': '2026-11-16T12:00:00.000Z',
      'stories': [
        {
          'id': 201,
          'authorUserId': 10,
          'authorStartupId': 55,
          'createdAt': '2026-11-16T12:00:00.000Z',
          'expiresAt': '2026-11-17T12:00:00.000Z',
          'viewsCount': 42,
          'likesCount': 15,
          'isLiked': true,
          'isViewed': false,
          'slides': [
            {
              'id': 301,
              'storyId': 201,
              'mediaUrl': 'https://example.com/slide1.jpg',
              'caption': 'Closed Seed round!',
              'drawingData': null,
              'slideOrder': 0,
              'isViewed': false,
            },
            {
              'id': 302,
              'storyId': 201,
              'mediaUrl': 'https://example.com/slide2.jpg',
              'caption': 'Our new office in Riyadh',
              'drawingData': null,
              'slideOrder': 1,
              'isViewed': true,
            },
          ],
        },
      ],
    },
    {
      'authorUserId': 99,
      'authorName': 'My Name',
      'authorAvatarUrl': 'https://example.com/me.jpg',
      'authorFirmName': null,
      'authorInvestorType': null,
      'authorStartupId': null,
      'startupName': null,
      'startupLogoUrl': null,
      'hasUnviewed': false,
      'isYourStory': true,
      'latestStoryCreatedAt': '2026-11-16T14:00:00.000Z',
      'stories': [
        {
          'id': 202,
          'authorUserId': 99,
          'authorStartupId': null,
          'createdAt': '2026-11-16T14:00:00.000Z',
          'expiresAt': '2026-11-17T14:00:00.000Z',
          'viewsCount': 88,
          'likesCount': 30,
          'isLiked': false,
          'isViewed': true,
          'slides': [
            {
              'id': 303,
              'storyId': 202,
              'mediaUrl': 'https://example.com/my_story.jpg',
              'caption': 'Coding Fikraty Stories!',
              'drawingData': null,
              'slideOrder': 0,
            },
          ],
        },
      ],
    },
  ];

  group('FeedRemoteDataSourceImpl.getStoryTray', () {
    test('1. Successfully retrieves and parses story tray', () async {
      when(() => mockApiClient.get(
            '/api/stories/tray',
            queryParameters: {'includeGlobal': true},
          ))
          .thenAnswer((_) async => {
                'success': true,
                'data': sampleTrayJson,
              });

      final stories = await dataSource.getStoryTray();

      expect(stories.length, 2);
      final first = stories.first;
      expect(first.id, 201);
      expect(first.name, 'FinPulse');
      expect(first.avatarUrl, 'https://example.com/finpulse.jpg');
      expect(first.isUserStory, false);
      expect(first.hasUnviewed, true);
      expect(first.viewsCount, 42);
      expect(first.isLiked, true);
      expect(first.slides.length, 2);
      expect(first.slideIds, [301, 302]);
      expect(first.slideSeen, [false, true]);
      expect(first.slideStoryIds, [201, 201]);
      expect(first.slideCaptions.length, 2);
      expect(first.slides.first, 'https://example.com/slide1.jpg');
      expect(first.getSlideCaption(0), 'Closed Seed round!');

      final second = stories.last;
      expect(second.name, 'Your Story');
      expect(second.isUserStory, true);
      expect(second.viewsCount, 88);
      verify(() => mockApiClient.get(
            '/api/stories/tray',
            queryParameters: {'includeGlobal': true},
          )).called(1);
    });

    test('Requests followed stories only in Following mode', () async {
      when(() => mockApiClient.get(
            '/api/stories/tray',
            queryParameters: {'includeGlobal': false},
          )).thenAnswer((_) async => {
                'success': true,
                'data': sampleTrayJson,
              });

      await dataSource.getStoryTray(mode: FeedMode.following);

      verify(() => mockApiClient.get(
            '/api/stories/tray',
            queryParameters: {'includeGlobal': false},
          )).called(1);
    });

    test('2. Error propagation on success: false', () async {
      when(() => mockApiClient.get(
            '/api/stories/tray',
            queryParameters: {'includeGlobal': true},
          ))
          .thenAnswer((_) async => {
                'success': false,
                'message': 'Failed to fetch stories',
              });

      expect(
        () => dataSource.getStoryTray(),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Failed to fetch stories')),
      );
    });

    test('3. Network exception propagation', () async {
      when(() => mockApiClient.get(
            '/api/stories/tray',
            queryParameters: {'includeGlobal': true},
          ))
          .thenThrow(const ApiException('No internet connection'));

      expect(
        () => dataSource.getStoryTray(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.uploadStoryMedia', () {
    test('1. Uploads JPEG media with valid magic bytes and explicit image/jpeg contentType', () async {
      when(() => mockApiClient.post('/api/stories/media', data: any(named: 'data')))
          .thenAnswer((_) async => {
                'success': true,
                'data': {
                  'mediaUrl': 'https://api.fikraty.com/media/story123.jpg',
                  'fileId': 456,
                  'storagePath': 'stories/story123.jpg',
                  'mimeType': 'image/jpeg',
                },
              });

      // Valid JPEG header: FF D8 FF E0
      final jpegBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46]);
      final result = await dataSource.uploadStoryMedia(
        fileBytes: jpegBytes,
        fileName: 'test_story.jpg',
      );

      expect(result.mediaUrl, 'https://api.fikraty.com/media/story123.jpg');
      expect(result.fileId, 456);
      expect(result.storagePath, 'stories/story123.jpg');
      expect(result.mimeType, 'image/jpeg');

      final captured = verify(() => mockApiClient.post('/api/stories/media', data: captureAny(named: 'data'))).captured;
      expect(captured.first, isA<FormData>());
      final formData = captured.first as FormData;
      final fileEntry = formData.files.firstWhere((f) => f.key == 'file');
      expect(fileEntry.value.contentType?.mimeType, 'image/jpeg');
    });

    test('2. Uploads PNG media with valid magic bytes and explicit image/png contentType', () async {
      when(() => mockApiClient.post('/api/stories/media', data: any(named: 'data')))
          .thenAnswer((_) async => {
                'success': true,
                'data': {
                  'mediaUrl': 'https://api.fikraty.com/media/story124.png',
                  'fileId': 457,
                  'storagePath': 'stories/story124.png',
                  'mimeType': 'image/png',
                },
              });

      // Valid PNG header: 89 50 4E 47
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      final result = await dataSource.uploadStoryMedia(
        fileBytes: pngBytes,
        fileName: 'test_story.png',
      );

      expect(result.fileId, 457);
      expect(result.mimeType, 'image/png');

      final captured = verify(() => mockApiClient.post('/api/stories/media', data: captureAny(named: 'data'))).captured;
      final formData = captured.first as FormData;
      final fileEntry = formData.files.firstWhere((f) => f.key == 'file');
      expect(fileEntry.value.contentType?.mimeType, 'image/png');
    });

    test('3. Rejects unsupported or corrupted bytes with FormatException', () async {
      final invalidBytes = Uint8List.fromList([1, 2, 3, 4]);

      expect(
        () => dataSource.uploadStoryMedia(
          fileBytes: invalidBytes,
          fileName: 'invalid.jpg',
        ),
        throwsA(isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('Unsupported media type or corrupted image file header'),
        )),
      );
    });

    test('4. Rejects declared MIME mismatch with FormatException', () async {
      // JPEG bytes but declared as image/png
      final jpegBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);

      expect(
        () => dataSource.uploadStoryMedia(
          fileBytes: jpegBytes,
          fileName: 'mismatch.jpg',
          mimeType: 'image/png',
        ),
        throwsA(isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('Declared MIME type'),
        )),
      );
    });

    test('5. Fails when neither bytes nor path is provided', () async {
      expect(
        () => dataSource.uploadStoryMedia(fileName: 'test.jpg'),
        throwsA(isA<FormatException>()),
      );
    });

    test('6. Propagates ApiException on backend upload failure with valid image bytes', () async {
      when(() => mockApiClient.post('/api/stories/media', data: any(named: 'data')))
          .thenAnswer((_) async => {
                'success': false,
                'message': 'Storage limit reached',
              });

      final validJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
      expect(
        () => dataSource.uploadStoryMedia(
          fileBytes: validJpeg,
          fileName: 'valid.jpg',
        ),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Storage limit reached')),
      );
    });
  });
  group('FeedRemoteDataSourceImpl.createStory', () {
    test('1. Creates story and serializes request correctly', () async {
      when(() => mockApiClient.post('/api/stories', data: any(named: 'data')))
          .thenAnswer((_) async => {
                'success': true,
                'data': sampleTrayJson.first,
              });

      final story = await dataSource.createStory(
        startupId: 55,
        slides: const [
          CreateStorySlideModel(
            mediaUrl: 'https://example.com/slide1.jpg',
            caption: 'Closed Seed round!',
            slideOrder: 0,
          ),
        ],
      );

      expect(story.id, 201);
      final captured = verify(() => mockApiClient.post('/api/stories', data: captureAny(named: 'data'))).captured;
      final payload = captured.first as Map<String, dynamic>;
      expect(payload['startupId'], 55);
      expect(payload['slides'], isA<List>());
      expect((payload['slides'] as List).first['mediaUrl'], 'https://example.com/slide1.jpg');
    });

    test('2. Propagates validation error', () async {
      when(() => mockApiClient.post('/api/stories', data: any(named: 'data')))
          .thenAnswer((_) async => {
                'success': false,
                'message': 'At least one slide is required',
              });

      expect(
        () => dataSource.createStory(slides: const []),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'At least one slide is required')),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.recordStoryView', () {
    test('1. Successfully records view and returns updated viewsCount', () async {
      when(() => mockApiClient.post('/api/stories/201/view'))
          .thenAnswer((_) async => {
                'success': true,
                'data': {'viewsCount': 43},
              });

              group('FeedRemoteDataSourceImpl.markStorySlideSeen', () {
                test('Persists a single slide seen state and parses server confirmation', () async {
                  when(() => mockApiClient.post('/api/stories/slides/301/seen'))
                      .thenAnswer((_) async => {
                            'success': true,
                            'data': {
                              'slideId': 301,
                              'isViewed': true,
                              'isStoryFullyViewed': false,
                            },
                          });

                  final result = await dataSource.markStorySlideSeen(301);

                  expect(result.slideId, 301);
                  expect(result.isViewed, isTrue);
                  expect(result.isStoryFullyViewed, isFalse);
                  verify(() => mockApiClient.post('/api/stories/slides/301/seen')).called(1);
                });

                test('Propagates errors when saving slide seen state fails', () async {
                  when(() => mockApiClient.post('/api/stories/slides/301/seen'))
                      .thenThrow(const ApiException('Story slide not found'));

                  expect(
                    () => dataSource.markStorySlideSeen(301),
                    throwsA(isA<ApiException>()),
                  );
                });
              });

      final views = await dataSource.recordStoryView(201);
      expect(views, 43);
      verify(() => mockApiClient.post('/api/stories/201/view')).called(1);
    });

    test('2. Propagates error when view recording fails', () async {
      when(() => mockApiClient.post('/api/stories/201/view'))
          .thenThrow(const ApiException('Story not found'));

      expect(() => dataSource.recordStoryView(201), throwsA(isA<ApiException>()));
    });
  });

  group('FeedRemoteDataSourceImpl.toggleStoryLike', () {
    test('1. Successfully toggles like and returns isLiked and likesCount', () async {
      when(() => mockApiClient.post('/api/stories/201/like'))
          .thenAnswer((_) async => {
                'success': true,
                'data': {'isLiked': true, 'likesCount': 16},
              });

      final result = await dataSource.toggleStoryLike(201);
      expect(result.isLiked, true);
      expect(result.likesCount, 16);
      verify(() => mockApiClient.post('/api/stories/201/like')).called(1);
    });

    test('2. Propagates error when like fails', () async {
      when(() => mockApiClient.post('/api/stories/201/like'))
          .thenAnswer((_) async => {
                'success': false,
                'message': 'Cannot like expired story',
              });

      expect(
        () => dataSource.toggleStoryLike(201),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Cannot like expired story')),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.getStoryViewers', () {
    test('1. Retrieves and parses paged story viewers', () async {
      when(() => mockApiClient.get(
            '/api/stories/201/viewers',
            queryParameters: any(named: 'queryParameters'),
          )).thenAnswer((_) async => {
            'success': true,
            'data': {
              'items': [
                {
                  'userId': 77,
                  'fullName': 'Noura Al-Bader',
                  'professionalTitle': 'Investment Associate',
                  'avatarUrl': 'https://example.com/noura.jpg',
                  'authorFirmName': 'Shorooq Partners',
                  'authorInvestorType': 'VentureCapital',
                  'viewedAt': '2026-11-16T12:30:00.000Z',
                },
              ],
              'pageNumber': 1,
              'pageSize': 10,
              'totalCount': 1,
              'totalPages': 1,
            },
          });

      final viewers = await dataSource.getStoryViewers(201);
      expect(viewers.length, 1);
      expect(viewers.first.userId, 77);
      expect(viewers.first.fullName, 'Noura Al-Bader');
      expect(viewers.first.professionalTitle, 'Investment Associate');
      expect(viewers.first.authorFirmName, 'Shorooq Partners');
    });

    test('2. Propagates 403 Forbidden when non-author requests viewers', () async {
      when(() => mockApiClient.get(
            '/api/stories/201/viewers',
            queryParameters: any(named: 'queryParameters'),
          )).thenThrow(const ApiException('You are not authorized to view viewers of this story.'));

      expect(
        () => dataSource.getStoryViewers(201),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.deleteStory', () {
    test('1. Calls DELETE /api/stories/{id}', () async {
      when(() => mockApiClient.delete('/api/stories/201'))
          .thenAnswer((_) async => {
                'success': true,
                'message': 'Story deleted successfully.',
                'data': null,
              });

      await dataSource.deleteStory(201);
      verify(() => mockApiClient.delete('/api/stories/201')).called(1);
    });

    test('2. Propagates error when delete fails', () async {
      when(() => mockApiClient.delete('/api/stories/201'))
          .thenAnswer((_) async => {
                'success': false,
                'message': 'Unauthorized to delete this story',
              });

      expect(
        () => dataSource.deleteStory(201),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Unauthorized to delete this story')),
      );
    });
  });
}
