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

  setUp(() {
    mockApiClient = MockApiClient();
    dataSource = FeedRemoteDataSourceImpl(apiClient: mockApiClient);
  });

  final samplePostJson = {
    'id': 101,
    'authorUserId': 42,
    'authorName': 'Omar Khalil',
    'authorTitle': 'Principal',
    'authorAvatarUrl': 'https://example.com/avatar.png',
    'authorFirmName': 'Wamda Capital',
    'authorInvestorType': 'VentureCapital',
    'authorStartupId': 7,
    'startupName': 'Fikraty Labs',
    'startupLogoUrl': 'https://example.com/logo.png',
    'postType': 6,
    'content': 'Excited to announce our seed investment round!',
    'industryId': 3,
    'likeCount': 45,
    'commentCount': 12,
    'shareCount': 3,
    'createdAt': '2026-11-16T10:00:00.000Z',
    'updatedAt': '2026-11-16T10:15:00.000Z',
    'isLiked': true,
    'isSaved': true,
    'tags': ['#VentureCapital', '#MENA'],
    'media': [
      {
        'id': 501,
        'fileId': 99,
        'storagePath': 'uploads/deal.png',
        'mimeType': 'image/png',
        'sortOrder': 0,
      },
    ],
    'poll': null,
  };

  final sampleSuccessEnvelope = {
    'success': true,
    'message': null,
    'data': {
      'items': [samplePostJson],
      'pageNumber': 1,
      'pageSize': 10,
      'totalCount': 1,
      'totalPages': 1,
      'hasPreviousPage': false,
      'hasNextPage': false,
    },
    'timestampUtc': '2026-11-16T10:30:00.000Z',
  };

  group('FeedRemoteDataSourceImpl.getFeed', () {
    test('1. Successful response envelope parsing', () async {
      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => sampleSuccessEnvelope);

      final posts = await dataSource.getFeed();

      expect(posts.length, 1);
      expect(dataSource.lastPageResult, isNotNull);
      expect(dataSource.lastPageResult!.pageNumber, 1);
      expect(dataSource.lastPageResult!.pageSize, 10);
      expect(dataSource.lastPageResult!.totalCount, 1);
      expect(dataSource.lastPageResult!.totalPages, 1);
      expect(dataSource.lastPageResult!.hasPreviousPage, isFalse);
      expect(dataSource.lastPageResult!.hasNextPage, isFalse);
    });

    test('2. Correct parsing of all feed items through PostModel', () async {
      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => sampleSuccessEnvelope);

      final posts = await dataSource.getFeed();
      final post = posts.first;

      expect(post.id, 101);
      expect(post.authorUserId, 42);
      expect(post.authorName, 'Omar Khalil');
      expect(post.authorRole, 'Principal');
      expect(post.authorFirmName, 'Wamda Capital');
      expect(post.authorInvestorType, 'VentureCapital');
      expect(post.postType, PostType.investorPost);
      expect(post.isLiked, isTrue);
      expect(post.isBookmarked, isTrue);
      expect(post.media.length, 1);
      expect(post.media.first.postId, 101);
      expect(post.media.first.url, contains('/api/media/99'));
    });

    test('3. Correct default query parameters', () async {
      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => sampleSuccessEnvelope);

      await dataSource.getFeed();

      verify(
        () => mockApiClient.get(
          '/api/feed',
          queryParameters: {
            'mode': 'personalized',
            'pageNumber': 1,
            'pageSize': 10,
          },
        ),
      ).called(1);
    });

    test('4. Correct custom pagination parameters', () async {
      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => sampleSuccessEnvelope);

      await dataSource.getFeed(mode: 'global', pageNumber: 3, pageSize: 25);

      verify(
        () => mockApiClient.get(
          '/api/feed',
          queryParameters: {'mode': 'global', 'pageNumber': 3, 'pageSize': 25},
        ),
      ).called(1);
    });

    test('5. Optional industryId and tagId query parameters', () async {
      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => sampleSuccessEnvelope);

      await dataSource.getFeed(industryId: 4, tagId: 12);

      verify(
        () => mockApiClient.get(
          '/api/feed',
          queryParameters: {
            'mode': 'personalized',
            'pageNumber': 1,
            'pageSize': 10,
            'industryId': 4,
            'tagId': 12,
          },
        ),
      ).called(1);
    });

    test('6. Empty feed response', () async {
      final emptyEnvelope = {
        'success': true,
        'message': null,
        'data': {
          'items': <dynamic>[],
          'pageNumber': 1,
          'pageSize': 10,
          'totalCount': 0,
          'totalPages': 0,
          'hasPreviousPage': false,
          'hasNextPage': false,
        },
        'timestampUtc': '2026-11-16T10:30:00.000Z',
      };

      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => emptyEnvelope);

      final posts = await dataSource.getFeed();

      expect(posts, isEmpty);
      expect(dataSource.lastPageResult!.totalCount, 0);
    });

    test('7. success: false response propagates ApiException', () async {
      final failureEnvelope = {
        'success': false,
        'message': 'Account suspended or feed unavailable',
        'data': null,
      };

      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => failureEnvelope);

      expect(
        () => dataSource.getFeed(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Account suspended or feed unavailable'),
          ),
        ),
      );
    });

    test('8. Malformed response envelope throws FormatException', () async {
      final malformedData = {'success': true, 'data': 'invalid_string_not_map'};

      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => malformedData);

      expect(() => dataSource.getFeed(), throwsA(isA<FormatException>()));

      final missingItems = {
        'success': true,
        'data': {'pageNumber': 1},
      };

      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => missingItems);

      expect(() => dataSource.getFeed(), throwsA(isA<FormatException>()));
    });

    test('9. ApiClient/network exception propagation', () async {
      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(const ApiException('Connection timeout', statusCode: 408));

      expect(
        () => dataSource.getFeed(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 408),
        ),
      );
    });

    test('10. No mock-data fallback on remote failure', () async {
      when(
        () => mockApiClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(const ApiException('Server 500 error', statusCode: 500));

      try {
        await dataSource.getFeed();
        fail('Should have thrown an exception');
      } catch (e) {
        expect(e, isA<ApiException>());
        expect(dataSource.lastPageResult, isNull);
      }
    });
  });

  group('FeedRemoteDataSourceImpl.getTags', () {
    final sampleTagsEnvelope = {
      'success': true,
      'message': null,
      'data': [
        {
          'id': 1,
          'name': 'FinTech',
          'slug': 'fintech',
          'category': 'Technology',
        },
        {
          'id': 2,
          'name': 'SeedRound',
          'slug': 'seedround',
          'category': 'Funding',
        },
        {
          'id': 3,
          'name': 'AIStartups',
          'slug': 'aistartups',
          'category': 'Technology',
        },
        {
          'id': 4,
          'name': 'HealthTech',
          'slug': 'healthtech',
          'category': 'Technology',
        },
        {'id': 5, 'name': 'MENA', 'slug': 'mena', 'category': 'Region'},
        {'id': 6, 'name': 'EdTech', 'slug': 'edtech', 'category': 'Technology'},
        {
          'id': 7,
          'name': 'StartupUpdate',
          'slug': 'startupupdate',
          'category': 'General',
        },
        {
          'id': 8,
          'name': 'Founders',
          'slug': 'founders',
          'category': 'General',
        },
      ],
      'timestampUtc': '2026-11-16T12:00:00.000Z',
    };

    test(
      '1. Successful response envelope parsing into List<TagModel>',
      () async {
        when(() => mockApiClient.get('/api/feed/tags'))
            .thenAnswer((_) async => sampleTagsEnvelope);

        final tags = await dataSource.getTags();

        expect(tags.length, 8);
        expect(tags.first.id, 1);
        expect(tags.first.name, 'FinTech');
        expect(tags.first.slug, 'fintech');
        expect(tags.first.category, 'Technology');
        expect(tags.first.displayName, '#FinTech');
        expect(tags.first.normalizedName, 'FinTech');

        expect(tags.last.id, 8);
        expect(tags.last.name, 'Founders');
        expect(tags.last.slug, 'founders');
        expect(tags.last.category, 'General');
        expect(tags.last.displayName, '#Founders');
        expect(tags.last.normalizedName, 'Founders');
      },
    );

    test('2. Response with success: false throws ApiException', () async {
      final failureEnvelope = {
        'success': false,
        'message': 'Unable to load tags catalog',
        'data': null,
      };

      when(() => mockApiClient.get('/api/feed/tags'))
          .thenAnswer((_) async => failureEnvelope);

      expect(
        () => dataSource.getTags(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Unable to load tags catalog'),
          ),
        ),
      );
    });

    test('3. Malformed data payload throws FormatException', () async {
      final malformedEnvelope = {
        'success': true,
        'data': {'not': 'a list'},
      };

      when(() => mockApiClient.get('/api/feed/tags'))
          .thenAnswer((_) async => malformedEnvelope);

      expect(() => dataSource.getTags(), throwsA(isA<FormatException>()));
    });

    test(
      '4. Network/ApiException error propagation without fallback',
      () async {
        when(() => mockApiClient.get('/api/feed/tags'))
            .thenThrow(const ApiException('Connection reset', statusCode: 503));

        expect(
          () => dataSource.getTags(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 503),
          ),
        );
      },
    );
  });

  group('FeedRemoteDataSourceImpl.toggleLike', () {
    test('1. Successful Like returns isLiked true and updated count', () async {
      when(() => mockApiClient.post('/api/posts/101/like')).thenAnswer(
        (_) async => {
          'success': true,
          'message': null,
          'data': {'isLiked': true, 'likeCount': 46},
          'timestampUtc': '2026-11-16T10:00:00Z',
        },
      );

      final result = await dataSource.toggleLike(101);

      expect(result.isLiked, isTrue);
      expect(result.likeCount, 46);
      verify(() => mockApiClient.post('/api/posts/101/like')).called(1);
    });

    test(
      '2. Successful Unlike returns isLiked false and decremented count',
      () async {
        when(() => mockApiClient.post('/api/posts/101/like')).thenAnswer(
          (_) async => {
            'success': true,
            'message': null,
            'data': {'isLiked': false, 'likeCount': 45},
            'timestampUtc': '2026-11-16T10:00:00Z',
          },
        );

        final result = await dataSource.toggleLike(101);

        expect(result.isLiked, isFalse);
        expect(result.likeCount, 45);
      },
    );

    test('3. API failure propagates ApiException without fallback', () async {
      when(() => mockApiClient.post('/api/posts/101/like'))
          .thenThrow(const ApiException('Post not found', statusCode: 404));

      expect(
        () => dataSource.toggleLike(101),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.toggleBookmark', () {
    test('1. Successful Save returns isSaved true', () async {
      when(() => mockApiClient.post('/api/posts/101/save')).thenAnswer(
        (_) async => {
          'success': true,
          'message': null,
          'data': {'isSaved': true},
          'timestampUtc': '2026-11-16T10:00:00Z',
        },
      );

      final result = await dataSource.toggleBookmark(101);

      expect(result, isTrue);
      verify(() => mockApiClient.post('/api/posts/101/save')).called(1);
    });

    test('2. Successful Unsave returns isSaved false', () async {
      when(() => mockApiClient.post('/api/posts/101/save')).thenAnswer(
        (_) async => {
          'success': true,
          'message': null,
          'data': {'isSaved': false},
          'timestampUtc': '2026-11-16T10:00:00Z',
        },
      );

      final result = await dataSource.toggleBookmark(101);

      expect(result, isFalse);
    });

    test('3. API failure propagates ApiException', () async {
      when(() => mockApiClient.post('/api/posts/101/save'))
          .thenThrow(const ApiException('Unauthorized', statusCode: 401));

      expect(
        () => dataSource.toggleBookmark(101),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.toggleCommentLike', () {
    test('calls the comment-like endpoint and parses its authoritative state', () async {
      when(
        () => mockApiClient.post('/api/posts/15/comments/26/like'),
      ).thenAnswer(
        (_) async => {
          'success': true,
          'data': {
            'commentId': 26,
            'likeCount': 3,
            'isLikedByCurrentUser': true,
          },
        },
      );

      final result = await dataSource.toggleCommentLike(
        postId: 15,
        commentId: 26,
      );

      expect(result.commentId, 26);
      expect(result.likeCount, 3);
      expect(result.isLikedByCurrentUser, isTrue);
      verify(
        () => mockApiClient.post('/api/posts/15/comments/26/like'),
      ).called(1);
    });

    test('rejects a response missing the reaction state', () async {
      when(
        () => mockApiClient.post('/api/posts/15/comments/26/like'),
      ).thenAnswer(
        (_) async => {
          'success': true,
          'data': {'commentId': 26, 'likeCount': 3},
        },
      );

      expect(
        () => dataSource.toggleCommentLike(postId: 15, commentId: 26),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.getComments', () {
    final sampleCommentsEnvelope = {
      'success': true,
      'message': null,
      'data': {
        'items': [
          {
            'id': 1,
            'postId': 101,
            'authorUserId': 5,
            'authorName': 'Sarah Founder',
            'authorTitle': 'CEO',
            'authorAvatarUrl': 'https://example.com/avatar.png',
            'authorFirmName': null,
            'authorInvestorType': null,
            'content': 'Great milestone update!',
            'likeCount': 3,
            'isLikedByCurrentUser': true,
            'createdAt': '2026-11-16T10:00:00Z',
            'updatedAt': null,
            'parentCommentId': null,
            'replies': [
              {
                'id': 2,
                'postId': 101,
                'authorUserId': 6,
                'authorName': 'Omar Investor',
                'authorTitle': 'Partner',
                'authorAvatarUrl': 'https://example.com/omar.png',
                'authorFirmName': 'Wamda',
                'authorInvestorType': 'VentureCapital',
                'content': 'Congrats team!',
                'likeCount': 2,
                'isLikedByCurrentUser': false,
                'createdAt': '2026-11-16T10:05:00Z',
                'updatedAt': null,
                'parentCommentId': 1,
                'replies': [],
              },
            ],
          },
        ],
        'pageNumber': 1,
        'pageSize': 10,
        'totalCount': 1,
        'totalPages': 1,
        'hasPreviousPage': false,
        'hasNextPage': false,
      },
      'timestampUtc': '2026-11-16T10:10:00Z',
    };

    test('1. Successful comments loading with nested replies', () async {
      when(
        () => mockApiClient.get(
          '/api/posts/101/comments',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => sampleCommentsEnvelope);

      final comments = await dataSource.getComments(101);

      expect(comments.length, 1);
      final comment = comments.first;
      expect(comment.id, 1);
      expect(comment.postId, 101);
      expect(comment.authorName, 'Sarah Founder');
      expect(comment.authorRole, 'CEO');
      expect(comment.content, 'Great milestone update!');
      expect(comment.likeCount, 3);
      expect(comment.isLiked, isTrue);
      expect(comment.replies.length, 1);

      final reply = comment.replies.first;
      expect(reply.id, 2);
      expect(reply.postId, 101);
      expect(reply.authorName, 'Omar Investor');
      expect(reply.authorFirmName, 'Wamda');
      expect(reply.authorInvestorType, 'VentureCapital');
      expect(reply.parentCommentId, 1);
      expect(reply.likeCount, 2);
      expect(reply.isLiked, isFalse);
    });

    test('2. Empty comments response returns empty list', () async {
      when(
        () => mockApiClient.get(
          '/api/posts/101/comments',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => {
          'success': true,
          'message': null,
          'data': {
            'items': [],
            'pageNumber': 1,
            'pageSize': 10,
            'totalCount': 0,
          },
        },
      );

      final comments = await dataSource.getComments(101);
      expect(comments, isEmpty);
    });

    test('3. API failure propagates ApiException', () async {
      when(
        () => mockApiClient.get(
          '/api/posts/101/comments',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(const ApiException('Server error 500', statusCode: 500));

      expect(
        () => dataSource.getComments(101),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.addComment', () {
    test('1. Successful top-level comment creation', () async {
      Map<String, dynamic>? capturedBody;
      when(
        () => mockApiClient.post(
          '/api/posts/101/comments',
          data: any(named: 'data'),
        ),
      ).thenAnswer((invocation) async {
        capturedBody =
            invocation.namedArguments[#data] as Map<String, dynamic>?;
        return {
          'success': true,
          'message': 'Comment created successfully.',
          'data': {
            'id': 10,
            'postId': 101,
            'authorUserId': 42,
            'authorName': 'Tariq',
            'authorTitle': 'Engineer',
            'authorAvatarUrl': 'https://example.com/t.png',
            'content': 'Impressive tech stack!',
            'createdAt': '2026-11-16T11:00:00Z',
            'parentCommentId': null,
            'replies': [],
          },
        };
      });

      final comment = await dataSource.addComment(
        postId: 101,
        content: '  Impressive tech stack!  ',
      );

      expect(comment.id, 10);
      expect(comment.postId, 101);
      expect(comment.content, 'Impressive tech stack!');
      expect(capturedBody!['content'], 'Impressive tech stack!');
      expect(capturedBody!.containsKey('parentCommentId'), isFalse);
    });

    test('2. Successful reply creation with parentCommentId', () async {
      Map<String, dynamic>? capturedBody;
      when(
        () => mockApiClient.post(
          '/api/posts/101/comments',
          data: any(named: 'data'),
        ),
      ).thenAnswer((invocation) async {
        capturedBody =
            invocation.namedArguments[#data] as Map<String, dynamic>?;
        return {
          'success': true,
          'message': 'Comment created successfully.',
          'data': {
            'id': 11,
            'postId': 101,
            'authorUserId': 42,
            'authorName': 'Tariq',
            'content': 'Thanks!',
            'createdAt': '2026-11-16T11:05:00Z',
            'parentCommentId': 10,
            'replies': [],
          },
        };
      });

      final reply = await dataSource.addComment(
        postId: 101,
        content: 'Thanks!',
        parentCommentId: 10,
      );

      expect(reply.id, 11);
      expect(reply.parentCommentId, 10);
      expect(capturedBody!['parentCommentId'], 10);
    });

    test('3. API failure propagates ApiException', () async {
      when(
        () => mockApiClient.post(
          '/api/posts/101/comments',
          data: any(named: 'data'),
        ),
      ).thenThrow(const ApiException('Validation failure', statusCode: 400));

      expect(
        () => dataSource.addComment(postId: 101, content: ''),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
    });
  });

  group('FeedRemoteDataSourceImpl.deleteComment', () {
    test('returns the updated active comment count', () async {
      when(() => mockApiClient.delete('/api/posts/101/comments/10')).thenAnswer(
        (_) async => {
          'success': true,
          'message': 'Comment deleted successfully.',
          'data': 4,
        },
      );

      final count = await dataSource.deleteComment(postId: 101, commentId: 10);

      expect(count, 4);
    });

    test('does not report success when the count is missing', () async {
      when(() => mockApiClient.delete('/api/posts/101/comments/10')).thenAnswer(
        (_) async => {
          'success': true,
          'message': 'Comment deleted successfully.',
          'data': null,
        },
      );

      expect(
        () => dataSource.deleteComment(postId: 101, commentId: 10),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
