import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fikraty/core/network/network_exceptions.dart';
import 'package:fikraty/features/home/data/datasources/feed_local_data_source.dart';
import 'package:fikraty/features/home/data/datasources/feed_remote_data_source.dart';
import 'package:fikraty/features/home/data/models/post_model.dart';
import 'package:fikraty/features/home/data/repositories/feed_repository_impl.dart';
import 'package:fikraty/features/home/domain/entities/post.dart';
import 'package:fikraty/features/home/data/models/tag_model.dart';
import 'package:fikraty/features/home/presentation/widgets/trending_tags_bar.dart';

class MockFeedLocalDataSource extends Mock implements FeedLocalDataSource {}
class MockFeedRemoteDataSource extends Mock implements FeedRemoteDataSource {}

void main() {
  setUpAll(() {
    registerFallbackValue(PostType.update);
  });

  late MockFeedLocalDataSource mockLocalDataSource;
  late MockFeedRemoteDataSource mockRemoteDataSource;

  setUp(() {
    mockLocalDataSource = MockFeedLocalDataSource();
    mockRemoteDataSource = MockFeedRemoteDataSource();
  });

  final testRemotePost = PostModel(
    id: 101,
    authorUserId: 42,
    authorName: 'Remote Author',
    authorRole: 'CTO',
    authorAvatar: 'https://example.com/avatar.png',
    postType: PostType.update,
    content: 'Remote post content',
    tags: const ['#AI', '#Cloud'],
    createdAt: DateTime.parse('2026-11-16T10:00:00Z'),
  );

  final testLocalPost = PostModel(
    id: 202,
    authorUserId: 99,
    authorName: 'Local Author',
    authorRole: 'Founder',
    authorAvatar: 'https://example.com/local.png',
    postType: PostType.milestone,
    content: 'Local mock content',
    tags: const ['#Local'],
    createdAt: DateTime.parse('2026-11-16T09:00:00Z'),
  );

  group('FeedRepositoryImpl', () {
    test('deduplicates concurrent identical feed requests by page and mode', () async {
      final response = Completer<List<PostModel>>();
      when(() => mockRemoteDataSource.getFeed(
            mode: 'general',
            pageNumber: 1,
            pageSize: 10,
            industryId: null,
            tagId: null,
          )).thenAnswer((_) => response.future);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );
      final firstRequest = repository.getFeed();
      final duplicateRequest = repository.getFeed();
      response.complete([testRemotePost]);

      final results = await Future.wait([firstRequest, duplicateRequest]);

      expect(results.map((posts) => posts.single.id), [101, 101]);
      verify(() => mockRemoteDataSource.getFeed(
            mode: 'general',
            pageNumber: 1,
            pageSize: 10,
            industryId: null,
            tagId: null,
          )).called(1);
    });

    test('1. Remote data source is used when explicitly injected', () async {
      when(() => mockRemoteDataSource.getFeed())
          .thenAnswer((_) async => [testRemotePost]);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      final result = await repository.getFeed();

      expect(result.length, 1);
      expect(result.first.id, 101);
      expect(result.first.authorName, 'Remote Author');
      verify(() => mockRemoteDataSource.getFeed()).called(1);
      verifyNever(() => mockLocalDataSource.getFeed(tag: any(named: 'tag'), type: any(named: 'type')));
    });

    test('2. Local data source is used when remote data source is absent', () async {
      when(() => mockLocalDataSource.getFeed(tag: any(named: 'tag'), type: any(named: 'type')))
          .thenAnswer((_) async => [testLocalPost]);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        // remoteDataSource intentionally omitted
      );

      final result = await repository.getFeed();

      expect(result.length, 1);
      expect(result.first.id, 202);
      expect(result.first.authorName, 'Local Author');
      verify(() => mockLocalDataSource.getFeed(tag: any(named: 'tag'), type: any(named: 'type'))).called(1);
    });

    test('3. Remote exceptions propagate without local fallback', () async {
      when(() => mockRemoteDataSource.getFeed())
          .thenThrow(const ApiException('Server error 500', statusCode: 500));

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      expect(
        () => repository.getFeed(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
      );

      // Verify that local mock data source is NEVER silently called on remote failure
      verifyNever(() => mockLocalDataSource.getFeed(tag: any(named: 'tag'), type: any(named: 'type')));
    });

    test('4. Existing non-feed repository methods continue delegating to the local source', () async {
      const sampleInvestor = RecommendedInvestor(
        id: 1,
        name: 'Sarah',
        role: 'Angel Investor',
        avatarUrl: 'https://example.com/s.jpg',
        matchPercentage: 95,
      );

      when(() => mockLocalDataSource.getRecommendedInvestors())
          .thenAnswer((_) async => [sampleInvestor]);
      when(() => mockLocalDataSource.votePoll(101, 1))
          .thenAnswer((_) async => testLocalPost);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      final investors = await repository.getRecommendedInvestors();
      expect(investors.length, 1);
      expect(investors.first.id, 1);
      verify(() => mockLocalDataSource.getRecommendedInvestors()).called(1);

      final votedPost = await repository.votePoll(101, 1);
      expect(votedPost.id, 202);
      verify(() => mockLocalDataSource.votePoll(101, 1)).called(1);
    });

    test('5. Existing repository behavior remains compatible with tag and type filters', () async {
      final post1 = testRemotePost;
      final post2 = PostModel(
        id: 102,
        authorUserId: 43,
        authorName: 'Another Author',
        authorRole: 'Lead',
        authorAvatar: '',
        postType: PostType.milestone,
        content: 'Milestone post',
        tags: const ['#FinTech'],
        createdAt: DateTime.parse('2026-11-16T11:00:00Z'),
      );

      when(() => mockRemoteDataSource.getFeed())
          .thenAnswer((_) async => [post1, post2]);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      // Filter by tag
      final tagFiltered = await repository.getFeed(tag: '#FinTech');
      expect(tagFiltered.length, 1);
      expect(tagFiltered.first.id, 102);

      // Filter by type
      final typeFiltered = await repository.getFeed(type: PostType.update);
      expect(typeFiltered.length, 1);
      expect(typeFiltered.first.id, 101);
    });

    test('6. createPost delegates to remoteDataSource when configured', () async {
      when(() => mockRemoteDataSource.createPost(
            content: any(named: 'content'),
            postType: any(named: 'postType'),
            tags: any(named: 'tags'),
            mediaUrls: any(named: 'mediaUrls'),
            pollQuestion: any(named: 'pollQuestion'),
            pollOptions: any(named: 'pollOptions'),
          )).thenAnswer((_) async => testRemotePost);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      final result = await repository.createPost(
        content: 'Remote post content',
        postType: PostType.update,
        tags: ['#AI'],
      );

      expect(result.id, 101);
      expect(result.content, 'Remote post content');
      verify(() => mockRemoteDataSource.createPost(
            content: 'Remote post content',
            postType: PostType.update,
            tags: ['#AI'],
            mediaUrls: null,
            pollQuestion: null,
            pollOptions: null,
          )).called(1);
      verifyNever(() => mockLocalDataSource.createPost(
            content: any(named: 'content'),
            postType: any(named: 'postType'),
            tags: any(named: 'tags'),
            mediaUrls: any(named: 'mediaUrls'),
            pollQuestion: any(named: 'pollQuestion'),
            pollOptions: any(named: 'pollOptions'),
          ));
    });

    test('7. createPost uses localDataSource when remoteDataSource is null', () async {
      when(() => mockLocalDataSource.createPost(
            content: any(named: 'content'),
            postType: any(named: 'postType'),
            tags: any(named: 'tags'),
            mediaUrls: any(named: 'mediaUrls'),
            pollQuestion: any(named: 'pollQuestion'),
            pollOptions: any(named: 'pollOptions'),
          )).thenAnswer((_) async => testLocalPost);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
      );

      final result = await repository.createPost(
        content: 'Local mock content',
        postType: PostType.milestone,
      );

      expect(result.id, 202);
      verify(() => mockLocalDataSource.createPost(
            content: 'Local mock content',
            postType: PostType.milestone,
            tags: null,
            mediaUrls: null,
            pollQuestion: null,
            pollOptions: null,
          )).called(1);
    });

    test('8. createPost remote exceptions propagate without local fallback', () async {
      when(() => mockRemoteDataSource.createPost(
            content: any(named: 'content'),
            postType: any(named: 'postType'),
            tags: any(named: 'tags'),
            mediaUrls: any(named: 'mediaUrls'),
            pollQuestion: any(named: 'pollQuestion'),
            pollOptions: any(named: 'pollOptions'),
          )).thenThrow(const ApiException('One or more specified tags do not exist.', statusCode: 400));

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      expect(
        () => repository.createPost(
          content: 'Failing post',
          postType: PostType.update,
          tags: ['BadTag'],
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400)),
      );

      verifyNever(() => mockLocalDataSource.createPost(
            content: any(named: 'content'),
            postType: any(named: 'postType'),
            tags: any(named: 'tags'),
            mediaUrls: any(named: 'mediaUrls'),
            pollQuestion: any(named: 'pollQuestion'),
            pollOptions: any(named: 'pollOptions'),
          ));
    });

    test('9. getTags delegates to remoteDataSource when configured', () async {
      const sampleTags = [
        TagModel(id: 1, name: 'FinTech', slug: 'fintech', category: 'Technology'),
        TagModel(id: 2, name: 'SeedRound', slug: 'seedround', category: 'Funding'),
      ];

      when(() => mockRemoteDataSource.getTags()).thenAnswer((_) async => sampleTags);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      final result = await repository.getTags();

      expect(result.length, 2);
      expect(result.first.name, 'FinTech');
      verify(() => mockRemoteDataSource.getTags()).called(1);
      verifyNever(() => mockLocalDataSource.getTags());
    });

    test('10. getTags remote exceptions propagate without local fallback', () async {
      when(() => mockRemoteDataSource.getTags())
          .thenThrow(const ApiException('Server error 500', statusCode: 500));

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      expect(
        () => repository.getTags(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
      );

      verifyNever(() => mockLocalDataSource.getTags());
    });

    test('11. getTags uses localDataSource when remoteDataSource is null', () async {
      const sampleLocalTags = [
        TagModel(id: 1, name: 'LocalTag', slug: 'localtag', category: 'General'),
      ];

      when(() => mockLocalDataSource.getTags()).thenAnswer((_) async => sampleLocalTags);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
      );

      final result = await repository.getTags();

      expect(result.length, 1);
      expect(result.first.name, 'LocalTag');
      verify(() => mockLocalDataSource.getTags()).called(1);
    });

    test('12. getFeed tag filter normalizes leading # and matches case-insensitively', () async {
      final postWithTag = PostModel(
        id: 301,
        authorUserId: 10,
        authorName: 'Founder',
        authorRole: 'CEO',
        authorAvatar: 'https://example.com/avatar.png',
        postType: PostType.update,
        content: 'Post about FinTech',
        tags: const ['FinTech'],
        createdAt: DateTime.parse('2026-11-16T10:00:00Z'),
      );
      final postWithOtherTag = PostModel(
        id: 302,
        authorUserId: 11,
        authorName: 'Other',
        authorRole: 'CTO',
        authorAvatar: 'https://example.com/avatar.png',
        postType: PostType.update,
        content: 'Post about HealthTech',
        tags: const ['HealthTech'],
        createdAt: DateTime.parse('2026-11-16T10:00:00Z'),
      );

      when(() => mockRemoteDataSource.getFeed())
          .thenAnswer((_) async => [postWithTag, postWithOtherTag]);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      // Filtering with '#FinTech' should match post with ['FinTech']
      final filteredWithHash = await repository.getFeed(tag: '#FinTech');
      expect(filteredWithHash.length, 1);
      expect(filteredWithHash.first.id, 301);

      // Filtering with lowercase 'fintech' should match post with ['FinTech']
      final filteredLower = await repository.getFeed(tag: 'fintech');
      expect(filteredLower.length, 1);
      expect(filteredLower.first.id, 301);
    });

    test('13. TrendingTagsBar.areTagsEqual normalizes leading # and case', () {
      expect(TrendingTagsBar.areTagsEqual('#FinTech', 'FinTech'), isTrue);
      expect(TrendingTagsBar.areTagsEqual('fintech', '#FinTech'), isTrue);
      expect(TrendingTagsBar.areTagsEqual(' #SeedRound ', 'seedround'), isTrue);
      expect(TrendingTagsBar.areTagsEqual('FinTech', 'SeedRound'), isFalse);
    });

    test('14. toggleLike delegates to remoteDataSource when configured and updates post', () async {
      when(() => mockRemoteDataSource.toggleLike(101))
          .thenAnswer((_) async => const LikeToggleResult(isLiked: true, likeCount: 50));

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );
      repository.cachePost(testRemotePost);

      final updated = await repository.toggleLike(101);

      expect(updated.id, 101);
      expect(updated.isLiked, isTrue);
      expect(updated.likeCount, 50);
      verify(() => mockRemoteDataSource.toggleLike(101)).called(1);
      verifyNever(() => mockLocalDataSource.toggleLike(any()));
    });

    test('15. toggleLike remote exceptions propagate without local fallback', () async {
      when(() => mockRemoteDataSource.toggleLike(101))
          .thenThrow(const ApiException('Server error 500', statusCode: 500));

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      expect(
        () => repository.toggleLike(101),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
      );

      verifyNever(() => mockLocalDataSource.toggleLike(any()));
    });

    test('16. toggleLike delegates to localDataSource when remoteDataSource is null', () async {
      when(() => mockLocalDataSource.toggleLike(202))
          .thenAnswer((_) async => testLocalPost);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
      );

      final result = await repository.toggleLike(202);

      expect(result.id, 202);
      verify(() => mockLocalDataSource.toggleLike(202)).called(1);
    });

    test('17. toggleBookmark delegates to remoteDataSource when configured and updates post', () async {
      when(() => mockRemoteDataSource.toggleBookmark(101))
          .thenAnswer((_) async => true);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );
      repository.cachePost(testRemotePost);

      final updated = await repository.toggleBookmark(101);

      expect(updated.id, 101);
      expect(updated.isBookmarked, isTrue);
      verify(() => mockRemoteDataSource.toggleBookmark(101)).called(1);
      verifyNever(() => mockLocalDataSource.toggleBookmark(any()));
    });

    test('18. toggleBookmark remote exceptions propagate without local fallback', () async {
      when(() => mockRemoteDataSource.toggleBookmark(101))
          .thenThrow(const ApiException('Unauthorized', statusCode: 401));

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      expect(
        () => repository.toggleBookmark(101),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );

      verifyNever(() => mockLocalDataSource.toggleBookmark(any()));
    });

    test('19. toggleBookmark delegates to localDataSource when remoteDataSource is null', () async {
      when(() => mockLocalDataSource.toggleBookmark(202))
          .thenAnswer((_) async => testLocalPost);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
      );

      final result = await repository.toggleBookmark(202);

      expect(result.id, 202);
      verify(() => mockLocalDataSource.toggleBookmark(202)).called(1);
    });

    test('20. getComments delegates to remoteDataSource and propagates failure', () async {
      final sampleComments = [
        CommentModel(
          id: 1,
          postId: 101,
          authorUserId: 42,
          authorName: 'Commenter',
          authorRole: 'CEO',
          authorAvatar: 'https://example.com/c.png',
          content: 'Nice update!',
          createdAt: DateTime.parse('2026-11-16T10:00:00Z'),
        ),
      ];

      when(() => mockRemoteDataSource.getComments(101, pageNumber: 1, pageSize: 10))
          .thenAnswer((_) async => sampleComments);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );
      repository.cachePost(testRemotePost);

      final comments = await repository.getComments(101);

      expect(comments.length, 1);
      expect(comments.first.content, 'Nice update!');
      verify(() => mockRemoteDataSource.getComments(101, pageNumber: 1, pageSize: 10)).called(1);
      verifyNever(() => mockLocalDataSource.getComments(any()));

      when(() => mockRemoteDataSource.getComments(999, pageNumber: 1, pageSize: 10))
          .thenThrow(const ApiException('Comments unavailable', statusCode: 503));

      expect(
        () => repository.getComments(999),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 503)),
      );
    });

    test('21. getComments delegates to localDataSource when remoteDataSource is null', () async {
      when(() => mockLocalDataSource.getComments(202, pageNumber: 1, pageSize: 10))
          .thenAnswer((_) async => []);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
      );

      final comments = await repository.getComments(202);
      expect(comments, isEmpty);
      verify(() => mockLocalDataSource.getComments(202, pageNumber: 1, pageSize: 10)).called(1);
    });

    test('22. addComment delegates to remoteDataSource and updates cached post commentCount', () async {
      final newComment = CommentModel(
        id: 2,
        postId: 101,
        authorUserId: 42,
        authorName: 'Author',
        authorRole: 'CTO',
        authorAvatar: 'https://example.com/c.png',
        content: 'New feedback',
        createdAt: DateTime.parse('2026-11-16T11:00:00Z'),
        parentCommentId: null,
      );

      when(() => mockRemoteDataSource.addComment(
            postId: 101,
            content: 'New feedback',
            parentCommentId: null,
          )).thenAnswer((_) async => newComment);

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );
      repository.cachePost(testRemotePost);

      final comment = await repository.addComment(
        postId: 101,
        content: 'New feedback',
      );

      expect(comment.id, 2);
      expect(comment.content, 'New feedback');
      verify(() => mockRemoteDataSource.addComment(
            postId: 101,
            content: 'New feedback',
            parentCommentId: null,
          )).called(1);
      verifyNever(() => mockLocalDataSource.addComment(
            postId: any(named: 'postId'),
            content: any(named: 'content'),
          ));
    });

    test('23. addComment remote exceptions propagate without local fallback', () async {
      when(() => mockRemoteDataSource.addComment(
            postId: 101,
            content: 'Fail',
            parentCommentId: null,
          )).thenThrow(const ApiException('Validation failed', statusCode: 400));

      final repository = FeedRepositoryImpl(
        localDataSource: mockLocalDataSource,
        remoteDataSource: mockRemoteDataSource,
      );

      expect(
        () => repository.addComment(postId: 101, content: 'Fail'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400)),
      );

      verifyNever(() => mockLocalDataSource.addComment(
            postId: any(named: 'postId'),
            content: any(named: 'content'),
          ));
    });
  });
}
