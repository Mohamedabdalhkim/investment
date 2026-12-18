import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fikraty/core/network/api_client.dart';
import 'package:fikraty/core/network/network_exceptions.dart';
import 'package:fikraty/features/home/data/datasources/feed_remote_data_source.dart';
import 'package:fikraty/features/home/domain/entities/post.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late MockApiClient mockApiClient;
  late FeedRemoteDataSourceImpl dataSource;

  setUpAll(() {
    registerFallbackValue(PostType.update);
  });

  setUp(() {
    mockApiClient = MockApiClient();
    dataSource = FeedRemoteDataSourceImpl(apiClient: mockApiClient);
  });

  final samplePostJson = {
    'id': 201,
    'authorUserId': 42,
    'authorName': 'Tariq Founder',
    'authorTitle': 'CEO',
    'authorAvatarUrl': 'https://example.com/avatar.png',
    'authorFirmName': null,
    'authorInvestorType': null,
    'authorStartupId': 5,
    'startupName': 'NextGen Tech',
    'startupLogoUrl': 'https://example.com/logo.png',
    'postType': 1, // Update = 1
    'content': 'We just closed our pre-seed round!',
    'industryId': 2,
    'likeCount': 0,
    'commentCount': 0,
    'shareCount': 0,
    'createdAt': '2026-11-16T12:00:00.000Z',
    'updatedAt': null,
    'isLiked': false,
    'isSaved': false,
    'tags': ['SeedRound', 'FinTech'],
    'media': [],
    'poll': null,
  };

  final sampleSuccessEnvelope = {
    'success': true,
    'message': 'Post created successfully',
    'data': samplePostJson,
    'timestampUtc': '2026-11-16T12:00:00.000Z',
  };

  final sampleMediaJson = {
    'id': 701,
    'fileId': 888,
    'storagePath': 'uploads/posts/201/chart.png',
    'mimeType': 'image/png',
    'sortOrder': 0,
  };

  final sampleMediaEnvelope = {
    'success': true,
    'message': 'Media uploaded',
    'data': sampleMediaJson,
    'timestampUtc': '2026-11-16T12:01:00.000Z',
  };

  group('FeedRemoteDataSourceImpl.createPost', () {
    test('1. POST /api/posts request payload serialization (PostType integer, tags, poll)', () async {
      Map<String, dynamic>? capturedBody;

      when(() => mockApiClient.post(
            any(),
            data: any(named: 'data'),
          )).thenAnswer((invocation) async {
        capturedBody = invocation.namedArguments[#data] as Map<String, dynamic>?;
        return sampleSuccessEnvelope;
      });

      final post = await dataSource.createPost(
        content: 'We just closed our pre-seed round!',
        postType: PostType.funding,
        tags: ['#SeedRound', ' #FinTech '],
        pollQuestion: 'How much should we raise next?',
        pollOptions: ['\$1M', '\$2M'],
      );

      expect(post.id, 201);
      expect(capturedBody, isNotNull);
      // funding maps to integer 4
      expect(capturedBody!['postType'], 4);
      expect(capturedBody!['content'], 'We just closed our pre-seed round!');
      // Tags must be normalized: leading '#' removed and whitespace trimmed
      expect(capturedBody!['tags'], ['SeedRound', 'FinTech']);
      // Poll should not be attached if postType != PostType.poll
      expect(capturedBody!['poll'], isNull);
    });

    test('2. POST /api/posts with PostType.poll serializes poll object correctly', () async {
      Map<String, dynamic>? capturedBody;

      when(() => mockApiClient.post(
            any(),
            data: any(named: 'data'),
          )).thenAnswer((invocation) async {
        capturedBody = invocation.namedArguments[#data] as Map<String, dynamic>?;
        return sampleSuccessEnvelope;
      });

      await dataSource.createPost(
        content: 'Which market first?',
        postType: PostType.poll,
        tags: [],
        pollQuestion: 'Which market should we launch first?',
        pollOptions: ['UAE', 'Saudi Arabia', 'Egypt'],
      );

      expect(capturedBody, isNotNull);
      expect(capturedBody!['postType'], 10); // Poll = 10
      expect(capturedBody!['poll'], isNotNull);
      final pollMap = capturedBody!['poll'] as Map<String, dynamic>;
      expect(pollMap['question'], 'Which market should we launch first?');
      expect(pollMap['options'], ['UAE', 'Saudi Arabia', 'Egypt']);
    });

    test('3. Response parsing into PostModel (ApiResponse<FeedPostDetailDto>)', () async {
      when(() => mockApiClient.post(
            any(),
            data: any(named: 'data'),
          )).thenAnswer((_) async => sampleSuccessEnvelope);

      final post = await dataSource.createPost(
        content: 'We just closed our pre-seed round!',
        postType: PostType.update,
        tags: const [],
      );

      expect(post.id, 201);
      expect(post.authorUserId, 42);
      expect(post.authorName, 'Tariq Founder');
      expect(post.authorRole, 'CEO');
      expect(post.postType, PostType.update);
      expect(post.tags, ['SeedRound', 'FinTech']);
      expect(post.content, 'We just closed our pre-seed round!');
    });

    test('4. Sequential media upload when mediaBytes is provided', () async {
      when(() => mockApiClient.post(
            '/api/posts',
            data: any(named: 'data'),
          )).thenAnswer((_) async => sampleSuccessEnvelope);

      when(() => mockApiClient.post(
            '/api/posts/201/media',
            data: any(named: 'data'),
          )).thenAnswer((_) async => sampleMediaEnvelope);

      final dummyBytes = Uint8List.fromList([137, 80, 78, 71]); // PNG magic bytes

      final post = await dataSource.createPost(
        content: 'Check out our new deck slide!',
        postType: PostType.update,
        mediaBytes: [dummyBytes],
        mediaNames: ['chart.png'],
      );

      expect(post.id, 201);
      expect(post.media.length, 1);
      expect(post.media.first.id, 701);
      expect(post.media.first.url, contains('/api/media/888'));
      expect(post.media.first.mediaType, MediaType.image);

      verify(() => mockApiClient.post('/api/posts', data: any(named: 'data'))).called(1);
      verify(() => mockApiClient.post('/api/posts/201/media', data: any(named: 'data'))).called(1);
    });

    test('5. Error propagation on 400 validation error (e.g. invalid tags or content)', () async {
      when(() => mockApiClient.post(
            any(),
            data: any(named: 'data'),
          )).thenThrow(
        const ApiException(
          'One or more specified tags do not exist.',
          statusCode: 400,
        ),
      );

      expect(
        () => dataSource.createPost(
          content: 'My post',
          postType: PostType.update,
          tags: ['NonExistentTag'],
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', 'One or more specified tags do not exist.'),
        ),
      );
    });

    test('6. Error propagation on 401 unauthorized', () async {
      when(() => mockApiClient.post(
            any(),
            data: any(named: 'data'),
          )).thenThrow(
        const ApiException(
          'User is not authenticated.',
          statusCode: 401,
        ),
      );

      expect(
        () => dataSource.createPost(
          content: 'My post',
          postType: PostType.update,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'User is not authenticated.'),
        ),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.uploadPostMedia', () {
    test('1. Multipart request construction with FormData', () async {
      FormData? capturedFormData;

      when(() => mockApiClient.post(
            '/api/posts/201/media',
            data: any(named: 'data'),
          )).thenAnswer((invocation) async {
        capturedFormData = invocation.namedArguments[#data] as FormData?;
        return sampleMediaEnvelope;
      });

      final dummyBytes = Uint8List.fromList([1, 2, 3, 4]);

      final media = await dataSource.uploadPostMedia(
        postId: 201,
        fileBytes: dummyBytes,
        fileName: 'pitch.pdf',
      );

      expect(media.id, 701);
      expect(media.url, contains('/api/media/888'));
      expect(capturedFormData, isNotNull);
      expect(capturedFormData!.files.length, 1);
      expect(capturedFormData!.files.first.key, 'file');
      expect(capturedFormData!.files.first.value.filename, 'pitch.pdf');
    });
  });
}
