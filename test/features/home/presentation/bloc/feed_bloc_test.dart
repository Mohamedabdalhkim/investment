import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fikraty/core/network/network_exceptions.dart';
import 'package:fikraty/features/home/data/models/story_model.dart';
import 'package:fikraty/features/home/domain/entities/post.dart';
import 'package:fikraty/features/home/domain/repositories/feed_repository.dart';
import 'package:fikraty/features/home/presentation/bloc/feed_bloc.dart';
import 'package:fikraty/features/home/presentation/bloc/feed_event.dart';
import 'package:fikraty/features/home/presentation/bloc/feed_state.dart';

class MockFeedRepository extends Mock implements FeedRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(PostType.update);
  });

  late MockFeedRepository mockRepository;

  setUp(() {
    mockRepository = MockFeedRepository();
  });

  final initialPost = Post(
    id: 1,
    authorUserId: 10,
    authorName: 'Existing Author',
    authorRole: 'Founder',
    authorAvatar: 'https://example.com/avatar.png',
    postType: PostType.update,
    content: 'Initial existing post',
    tags: const ['#Startup'],
    createdAt: DateTime.parse('2026-11-16T08:00:00Z'),
  );

  final newlyCreatedPost = Post(
    id: 2,
    authorUserId: 20,
    authorName: 'New Author',
    authorRole: 'CEO',
    authorAvatar: 'https://example.com/avatar2.png',
    postType: PostType.funding,
    content: 'Just raised \$500k!',
    tags: const ['#Funding'],
    createdAt: DateTime.parse('2026-11-16T12:00:00Z'),
  );

  final testStories = [
    Story(
      id: 1,
      name: 'Story Author',
      avatarUrl: 'https://example.com/s.jpg',
      storyImageUrl: 'https://example.com/s_img.jpg',
      caption: 'Demo Day',
      createdAt: DateTime.parse('2026-11-16T09:00:00Z'),
    ),
  ];

  group('FeedBloc CreatePostEvent', () {
    blocTest<FeedBloc, FeedState>(
      '1. Post creation success triggers feed update with new post at index 0 and feedback message',
      build: () {
        when(() => mockRepository.createPost(
              content: any(named: 'content'),
              postType: any(named: 'postType'),
              tags: any(named: 'tags'),
              mediaUrls: any(named: 'mediaUrls'),
              pollQuestion: any(named: 'pollQuestion'),
              pollOptions: any(named: 'pollOptions'),
            )).thenAnswer((_) async => newlyCreatedPost);
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(
        const CreatePostEvent(
          content: 'Just raised \$500k!',
          postType: PostType.funding,
          tags: ['#Funding'],
        ),
      ),
      expect: () => [
        // 1. Loading state during creation
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          isCreatingPost: true,
          actionFeedbackMessage: null,
        ),
        // 2. Success state with new post prepended
        FeedLoadedState(
          posts: [newlyCreatedPost, initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          isCreatingPost: false,
          actionFeedbackMessage: 'Post published successfully!',
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.createPost(
              content: 'Just raised \$500k!',
              postType: PostType.funding,
              tags: ['#Funding'],
              mediaUrls: const [],
              pollQuestion: null,
              pollOptions: null,
            )).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '2. Post creation success from FeedEmptyState transitions to FeedLoadedState',
      build: () {
        when(() => mockRepository.createPost(
              content: any(named: 'content'),
              postType: any(named: 'postType'),
              tags: any(named: 'tags'),
              mediaUrls: any(named: 'mediaUrls'),
              pollQuestion: any(named: 'pollQuestion'),
              pollOptions: any(named: 'pollOptions'),
            )).thenAnswer((_) async => newlyCreatedPost);
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedEmptyState(
        message: 'No posts available',
        stories: testStories,
      ),
      act: (bloc) => bloc.add(
        const CreatePostEvent(
          content: 'Just raised \$500k!',
          postType: PostType.funding,
          tags: ['#Funding'],
        ),
      ),
      expect: () => [
        // 1. Transitions to FeedLoadedState with isCreatingPost: true
        FeedLoadedState(
          posts: const [],
          stories: testStories,
          recommendedInvestors: const [],
          recommendedFounders: const [],
          selectedTag: 'All',
          isCreatingPost: true,
        ),
        // 2. Transitions to FeedLoadedState with new post
        FeedLoadedState(
          posts: [newlyCreatedPost],
          stories: testStories,
          recommendedInvestors: const [],
          recommendedFounders: const [],
          selectedTag: 'All',
          isCreatingPost: false,
          actionFeedbackMessage: 'Post published successfully!',
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.createPost(
              content: 'Just raised \$500k!',
              postType: PostType.funding,
              tags: ['#Funding'],
              mediaUrls: const [],
              pollQuestion: null,
              pollOptions: null,
            )).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '3. Post creation failure updates state with error message, keeping existing posts intact',
      build: () {
        when(() => mockRepository.createPost(
              content: any(named: 'content'),
              postType: any(named: 'postType'),
              tags: any(named: 'tags'),
              mediaUrls: any(named: 'mediaUrls'),
              pollQuestion: any(named: 'pollQuestion'),
              pollOptions: any(named: 'pollOptions'),
            )).thenThrow(const ApiException('One or more specified tags do not exist.', statusCode: 400));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(
        const CreatePostEvent(
          content: 'Failing post content',
          postType: PostType.update,
          tags: ['#InvalidTag'],
        ),
      ),
      expect: () => [
        // 1. Loading state during creation
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          isCreatingPost: true,
          actionFeedbackMessage: null,
        ),
        // 2. Error state with existing posts preserved
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          isCreatingPost: false,
          actionFeedbackMessage: 'One or more specified tags do not exist.',
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.createPost(
              content: 'Failing post content',
              postType: PostType.update,
              tags: ['#InvalidTag'],
              mediaUrls: const [],
              pollQuestion: null,
              pollOptions: null,
            )).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '4. Duplicate submit prevention: cannot trigger second repository call while already creating',
      build: () => FeedBloc(feedRepository: mockRepository),
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
        isCreatingPost: true, // Already in progress!
      ),
      act: (bloc) => bloc.add(
        const CreatePostEvent(
          content: 'Duplicate attempt',
          postType: PostType.update,
        ),
      ),
      expect: () => [], // No state emitted because request was blocked
      verify: (_) {
        verifyNever(() => mockRepository.createPost(
              content: any(named: 'content'),
              postType: any(named: 'postType'),
              tags: any(named: 'tags'),
              mediaUrls: any(named: 'mediaUrls'),
              pollQuestion: any(named: 'pollQuestion'),
              pollOptions: any(named: 'pollOptions'),
            ));
      },
    );
  });

  final testComment = Comment(
    id: 10,
    postId: 1,
    authorUserId: 42,
    authorName: 'Commenter',
    authorRole: 'CEO',
    authorAvatar: 'https://example.com/c.png',
    content: 'First comment!',
    createdAt: DateTime.parse('2026-11-16T10:00:00Z'),
  );

  final testReply = Comment(
    id: 11,
    postId: 1,
    authorUserId: 43,
    authorName: 'Replier',
    authorRole: 'CTO',
    authorAvatar: 'https://example.com/r.png',
    content: 'Reply comment!',
    createdAt: DateTime.parse('2026-11-16T10:05:00Z'),
    parentCommentId: 10,
  );

  group('FeedBloc ToggleCommentLikeEvent', () {
    final nestedPost = initialPost.copyWith(
      comments: [testComment.copyWith(replies: [testReply])],
    );
    Completer<CommentLikeResult>? response;

    blocTest<FeedBloc, FeedState>(
      'applies the server reaction state to a nested reply',
      build: () {
        when(
          () => mockRepository.toggleCommentLike(postId: 1, commentId: 11),
        ).thenAnswer(
          (_) async => const CommentLikeResult(
            commentId: 11,
            likeCount: 6,
            isLikedByCurrentUser: true,
          ),
        );
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [nestedPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(
        const ToggleCommentLikeEvent(postId: 1, commentId: 11),
      ),
      expect: () => [
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [
                testComment.copyWith(
                  replies: [testReply.copyWith(isLiked: true, likeCount: 1)],
                ),
              ],
            ),
          ],
          stories: testStories,
          recommendedInvestors: const [],
        ),
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [
                testComment.copyWith(
                  replies: [testReply.copyWith(isLiked: true, likeCount: 6)],
                ),
              ],
            ),
          ],
          stories: testStories,
          recommendedInvestors: const [],
        ),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      'rolls back optimistic state when the request fails',
      build: () {
        when(
          () => mockRepository.toggleCommentLike(postId: 1, commentId: 10),
        ).thenThrow(const ApiException('Unauthorized', statusCode: 401));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost.copyWith(comments: [testComment])],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(
        const ToggleCommentLikeEvent(postId: 1, commentId: 10),
      ),
      expect: () => [
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [testComment.copyWith(isLiked: true, likeCount: 1)],
            ),
          ],
          stories: testStories,
          recommendedInvestors: const [],
        ),
        FeedLoadedState(
          posts: [initialPost.copyWith(comments: [testComment])],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage:
              'Failed to update comment like: Unauthorized',
        ),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      'ignores rapid duplicate taps while one request is pending',
      build: () {
        response = Completer<CommentLikeResult>();
        when(
          () => mockRepository.toggleCommentLike(postId: 1, commentId: 10),
        ).thenAnswer((_) => response!.future);
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost.copyWith(comments: [testComment])],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) async {
        bloc.add(const ToggleCommentLikeEvent(postId: 1, commentId: 10));
        bloc.add(const ToggleCommentLikeEvent(postId: 1, commentId: 10));
        await Future<void>.delayed(Duration.zero);
        response!.complete(
          const CommentLikeResult(
            commentId: 10,
            likeCount: 1,
            isLikedByCurrentUser: true,
          ),
        );
      },
      expect: () => [
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [testComment.copyWith(isLiked: true, likeCount: 1)],
            ),
          ],
          stories: testStories,
          recommendedInvestors: const [],
        ),
      ],
      verify: (_) {
        verify(
          () => mockRepository.toggleCommentLike(postId: 1, commentId: 10),
        ).called(1);
      },
    );
  });

  group('FeedBloc ToggleLikeEvent', () {
    blocTest<FeedBloc, FeedState>(
      '1. Successful Like updates post optimistically then confirms with repository result',
      build: () {
        when(() => mockRepository.toggleLike(1))
            .thenAnswer((_) async => initialPost.copyWith(isLiked: true, likeCount: 5));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const ToggleLikeEvent(1)),
      expect: () => [
        // 1. Optimistic like (count incremented to 1)
        FeedLoadedState(
          posts: [initialPost.copyWith(isLiked: true, likeCount: 1)],
          stories: testStories,
          recommendedInvestors: const [],
        ),
        // 2. Confirmed like from repository (confirmed server count 5)
        FeedLoadedState(
          posts: [initialPost.copyWith(isLiked: true, likeCount: 5)],
          stories: testStories,
          recommendedInvestors: const [],
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.toggleLike(1)).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '2. Like failure rolls back optimistic like state',
      build: () {
        when(() => mockRepository.toggleLike(1))
            .thenThrow(const ApiException('Network timeout', statusCode: 408));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const ToggleLikeEvent(1)),
      expect: () => [
        // 1. Optimistic like
        FeedLoadedState(
          posts: [initialPost.copyWith(isLiked: true, likeCount: 1)],
          stories: testStories,
          recommendedInvestors: const [],
        ),
        // 2. Reverted like state with feedback message
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage: 'Failed to update like: Network timeout',
        ),
      ],
    );
  });

  group('FeedBloc ToggleBookmarkEvent', () {
    blocTest<FeedBloc, FeedState>(
      '1. Successful Bookmark updates post optimistically and confirms with feedback message',
      build: () {
        when(() => mockRepository.toggleBookmark(1))
            .thenAnswer((_) async => initialPost.copyWith(isBookmarked: true));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const ToggleBookmarkEvent(1)),
      expect: () => [
        // 1. Optimistic save
        FeedLoadedState(
          posts: [initialPost.copyWith(isBookmarked: true)],
          stories: testStories,
          recommendedInvestors: const [],
        ),
        // 2. Confirmed save
        FeedLoadedState(
          posts: [initialPost.copyWith(isBookmarked: true)],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage: 'Post saved to bookmarks',
        ),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      '2. Bookmark failure rolls back optimistic bookmark state',
      build: () {
        when(() => mockRepository.toggleBookmark(1))
            .thenThrow(const ApiException('Server error', statusCode: 500));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const ToggleBookmarkEvent(1)),
      expect: () => [
        // 1. Optimistic save
        FeedLoadedState(
          posts: [initialPost.copyWith(isBookmarked: true)],
          stories: testStories,
          recommendedInvestors: const [],
        ),
        // 2. Reverted bookmark state
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage: 'Failed to save bookmark: Server error',
        ),
      ],
    );
  });

  group('FeedBloc LoadCommentsEvent', () {
    blocTest<FeedBloc, FeedState>(
      '1. Successful comments load updates comments list on target post',
      build: () {
        when(() => mockRepository.getComments(1, pageNumber: 1, pageSize: 10))
            .thenAnswer((_) async => [testComment]);
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const LoadCommentsEvent(postId: 1)),
      expect: () => [
        // 1. Loading comments indicator set
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          loadingCommentsPostIds: const {1: true},
          commentsErrors: const {},
        ),
        // 2. Comments loaded
        FeedLoadedState(
          posts: [initialPost.copyWith(comments: [testComment])],
          stories: testStories,
          recommendedInvestors: const [],
          loadingCommentsPostIds: const {},
          commentsErrors: const {},
        ),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      '2. Comments load failure updates commentsErrors on target post',
      build: () {
        when(() => mockRepository.getComments(1, pageNumber: 1, pageSize: 10))
            .thenThrow(const ApiException('Service unavailable', statusCode: 503));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const LoadCommentsEvent(postId: 1)),
      expect: () => [
        // 1. Loading comments indicator set
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          loadingCommentsPostIds: const {1: true},
          commentsErrors: const {},
        ),
        // 2. Error captured
        FeedLoadedState(
          posts: [initialPost],
          stories: testStories,
          recommendedInvestors: const [],
          loadingCommentsPostIds: const {},
          commentsErrors: const {1: 'Service unavailable'},
        ),
      ],
    );
  });

  group('FeedBloc AddCommentEvent', () {
    blocTest<FeedBloc, FeedState>(
      '1. Successful comment addition appends to post comments and increments commentCount',
      build: () {
        when(() => mockRepository.addComment(
              postId: 1,
              content: 'First comment!',
              parentCommentId: null,
            )).thenAnswer((_) async => testComment);
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const AddCommentEvent(
        postId: 1,
        content: 'First comment!',
      )),
      expect: () => [
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [testComment],
              commentCount: 1,
            )
          ],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage: 'Comment added',
        ),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      '2. Successful reply addition with parentCommentId emits Reply added feedback',
      build: () {
        when(() => mockRepository.addComment(
              postId: 1,
              content: 'Reply comment!',
              parentCommentId: 10,
            )).thenAnswer((_) async => testReply);
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [initialPost.copyWith(comments: [testComment], commentCount: 1)],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const AddCommentEvent(
        postId: 1,
        content: 'Reply comment!',
        parentCommentId: 10,
      )),
      expect: () => [
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [testComment.copyWith(replies: [testReply])],
              commentCount: 2,
            )
          ],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage: 'Reply added',
        ),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      'inserts a nested reply under its exact parent',
      build: () {
        when(() => mockRepository.addComment(
              postId: 1,
              content: 'Nested reply!',
              parentCommentId: 11,
            )).thenAnswer((_) async => Comment(
              id: 12,
              postId: 1,
              authorUserId: 44,
              authorName: 'Nested author',
              authorRole: 'Founder',
              authorAvatar: '',
              content: 'Nested reply!',
              createdAt: DateTime.parse('2026-11-16T10:06:00Z'),
              parentCommentId: 11,
            ));
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [
          initialPost.copyWith(
            comments: [
              testComment.copyWith(replies: [testReply]),
            ],
            commentCount: 2,
          ),
        ],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const AddCommentEvent(
        postId: 1,
        content: 'Nested reply!',
        parentCommentId: 11,
      )),
      expect: () => [
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [
                testComment.copyWith(
                  replies: [
                    testReply.copyWith(
                      replies: [
                        Comment(
                          id: 12,
                          postId: 1,
                          authorUserId: 44,
                          authorName: 'Nested author',
                          authorRole: 'Founder',
                          authorAvatar: '',
                          content: 'Nested reply!',
                          createdAt: DateTime.parse('2026-11-16T10:06:00Z'),
                          parentCommentId: 11,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
              commentCount: 3,
            ),
          ],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage: 'Reply added',
        ),
      ],
    );
  });

  group('FeedBloc DeleteCommentEvent', () {
    blocTest<FeedBloc, FeedState>(
      'uses the server total and removes the deleted reply subtree',
      build: () {
        when(() => mockRepository.deleteComment(postId: 1, commentId: 11))
            .thenAnswer((_) async => 1);
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: [
          initialPost.copyWith(
            comments: [
              testComment.copyWith(
                replies: [
                  testReply.copyWith(
                    replies: [
                      Comment(
                        id: 12,
                        postId: 1,
                        authorUserId: 44,
                        authorName: 'Nested replier',
                        authorRole: 'Founder',
                        authorAvatar: '',
                        content: 'Nested reply',
                        createdAt: DateTime.parse('2026-11-16T10:06:00Z'),
                        parentCommentId: 11,
                      ),
                    ],
                  ),
                ],
              ),
            ],
            commentCount: 3,
          ),
        ],
        stories: testStories,
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(
        const DeleteCommentEvent(postId: 1, commentId: 11),
      ),
      expect: () => [
        FeedLoadedState(
          posts: [
            initialPost.copyWith(
              comments: [testComment.copyWith(replies: const [])],
              commentCount: 1,
            ),
          ],
          stories: testStories,
          recommendedInvestors: const [],
          actionFeedbackMessage: 'Comment deleted',
        ),
      ],
      verify: (_) {
        verify(() => mockRepository.deleteComment(postId: 1, commentId: 11))
            .called(1);
      },
    );
  });

  group('FeedBloc MarkStorySlideSeenEvent', () {
    final storyWithTwoSlides = Story(
      id: 20,
      name: 'Story Author',
      avatarUrl: '',
      storyImageUrl: 'slide-1.jpg',
      caption: '',
      createdAt: DateTime.parse('2026-11-16T09:00:00Z'),
      slides: const ['slide-1.jpg', 'slide-2.jpg'],
      slideIds: const [201, 202],
      slideSeen: const [false, false],
    );

    blocTest<FeedBloc, FeedState>(
      'keeps the unseen ring until every slide is confirmed seen',
      build: () {
        when(() => mockRepository.markStorySlideSeen(201)).thenAnswer(
          (_) async => const StorySlideSeenResult(
            slideId: 201,
            isViewed: true,
            isStoryFullyViewed: false,
          ),
        );
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [storyWithTwoSlides],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const MarkStorySlideSeenEvent(201)),
      expect: () => [
        FeedLoadedState(
          posts: const [],
          stories: [
            storyWithTwoSlides.copyWith(
              slideSeen: const [true, false],
              hasUnviewed: true,
            ),
          ],
          recommendedInvestors: const [],
        ),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      'clears the unseen ring after the last slide is confirmed seen',
      build: () {
        when(() => mockRepository.markStorySlideSeen(202)).thenAnswer(
          (_) async => const StorySlideSeenResult(
            slideId: 202,
            isViewed: true,
            isStoryFullyViewed: true,
          ),
        );
        return FeedBloc(feedRepository: mockRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [
          storyWithTwoSlides.copyWith(slideSeen: const [true, false]),
        ],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const MarkStorySlideSeenEvent(202)),
      expect: () => [
        FeedLoadedState(
          posts: const [],
          stories: [
            storyWithTwoSlides.copyWith(
              slideSeen: const [true, true],
              hasUnviewed: false,
            ),
          ],
          recommendedInvestors: const [],
        ),
      ],
    );
  });
}
