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
  late MockFeedRepository mockFeedRepository;

  final sampleInitialStory = Story(
    id: 1,
    name: 'TechMENA',
    avatarUrl: 'https://example.com/avatar.jpg',
    storyImageUrl: 'https://example.com/story.jpg',
    caption: 'Initial story',
    createdAt: DateTime.now(),
    isUserStory: false,
    hasUnviewed: true,
    viewsCount: 10,
    isLiked: false,
  );

  final sampleUserStory = Story(
    id: 99,
    name: 'Your Story',
    avatarUrl: 'https://example.com/me.jpg',
    storyImageUrl: 'https://example.com/me_story.jpg',
    caption: 'My story',
    createdAt: DateTime.now(),
    isUserStory: true,
    hasUnviewed: false,
    viewsCount: 5,
    isLiked: false,
  );

  setUp(() {
    mockFeedRepository = MockFeedRepository();
  });

  group('FeedBloc Stories Operations', () {
    blocTest<FeedBloc, FeedState>(
      '1. AddStoryEvent successfully adds or updates user story and emits feedback',
      build: () {
        when(() => mockFeedRepository.addStory(
              caption: any(named: 'caption'),
              imageUrl: any(named: 'imageUrl'),
              imageBytes: any(named: 'imageBytes'),
              fileName: any(named: 'fileName'),
              startupId: any(named: 'startupId'),
            )).thenAnswer((_) async => sampleUserStory);
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const AddStoryEvent(
        caption: 'My story',
        imageUrl: 'https://example.com/me_story.jpg',
      )),
      expect: () => [
        isA<FeedLoadedState>()
            .having((s) => s.isPublishingStory, 'isPublishingStory', true),
        isA<FeedLoadedState>()
            .having((s) => s.isPublishingStory, 'isPublishingStory', false)
            .having((s) => s.stories.length, 'stories length', 2)
            .having((s) => s.stories.first.id, 'first story id', 99)
            .having((s) => s.actionFeedbackMessage, 'feedback', 'Story added successfully! 🚀'),
      ],
      verify: (_) {
        verify(() => mockFeedRepository.addStory(
              caption: 'My story',
              imageUrl: 'https://example.com/me_story.jpg',
            )).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '2. AddStoryEvent failure sets error feedback message without mutating stories',
      build: () {
        when(() => mockFeedRepository.addStory(
              caption: any(named: 'caption'),
              imageUrl: any(named: 'imageUrl'),
              imageBytes: any(named: 'imageBytes'),
              fileName: any(named: 'fileName'),
              startupId: any(named: 'startupId'),
            )).thenThrow(const ApiException('Upload failed'));
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const AddStoryEvent(
        caption: 'Fail story',
        imageUrl: 'fail.jpg',
      )),
      expect: () => [
        isA<FeedLoadedState>()
            .having((s) => s.isPublishingStory, 'isPublishingStory', true),
        isA<FeedLoadedState>()
            .having((s) => s.isPublishingStory, 'isPublishingStory', false)
            .having((s) => s.stories.length, 'stories length', 1)
            .having((s) => s.actionFeedbackMessage, 'feedback contains error', contains('Upload failed')),
      ],
    );
    blocTest<FeedBloc, FeedState>(
      '2b. AddStoryEvent completes completer with Story on success',
      build: () {
        when(() => mockFeedRepository.addStory(
              caption: any(named: 'caption'),
              imageUrl: any(named: 'imageUrl'),
              imageBytes: any(named: 'imageBytes'),
              fileName: any(named: 'fileName'),
              startupId: any(named: 'startupId'),
            )).thenAnswer((_) async => sampleUserStory);
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) async {
        final completer = Completer<Story>();
        bloc.add(AddStoryEvent(
          caption: 'Success',
          imageUrl: 'success.jpg',
          completer: completer,
        ));
        final story = await completer.future;
        expect(story.id, 99);
      },
      expect: () => [
        isA<FeedLoadedState>().having((s) => s.isPublishingStory, 'isPublishingStory', true),
        isA<FeedLoadedState>()
            .having((s) => s.isPublishingStory, 'isPublishingStory', false)
            .having((s) => s.stories.first.id, 'id', 99),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      '2c. AddStoryEvent completes completer with error on failure',
      build: () {
        when(() => mockFeedRepository.addStory(
              caption: any(named: 'caption'),
              imageUrl: any(named: 'imageUrl'),
              imageBytes: any(named: 'imageBytes'),
              fileName: any(named: 'fileName'),
              startupId: any(named: 'startupId'),
            )).thenThrow(const ApiException('Server error'));
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) async {
        final completer = Completer<Story>();
        bloc.add(AddStoryEvent(
          caption: 'Fail',
          imageUrl: 'fail.jpg',
          completer: completer,
        ));
        expect(() => completer.future, throwsA(isA<ApiException>()));
      },
      expect: () => [
        isA<FeedLoadedState>().having((s) => s.isPublishingStory, 'isPublishingStory', true),
        isA<FeedLoadedState>()
            .having((s) => s.isPublishingStory, 'isPublishingStory', false)
            .having((s) => s.actionFeedbackMessage, 'feedback', contains('Server error')),
      ],
    );
    blocTest<FeedBloc, FeedState>(
      '2c. AddStoryEvent prevents duplicate publishing when isPublishingStory is already true',
      build: () => FeedBloc(feedRepository: mockFeedRepository),
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
        isPublishingStory: true, // Already publishing
      ),
      act: (bloc) => bloc.add(const AddStoryEvent(
        caption: 'Duplicate',
        imageUrl: 'duplicate.jpg',
      )),
      expect: () => [], // No state transitions! Dropped!
      verify: (_) {
        verifyNever(() => mockFeedRepository.addStory(
              caption: any(named: 'caption'),
              imageUrl: any(named: 'imageUrl'),
            ));
      },
    );

    blocTest<FeedBloc, FeedState>(
      '3. MarkStoryAsViewedEvent applies the authoritative viewsCount',
      build: () {
        when(() => mockFeedRepository.recordStoryView(1))
            .thenAnswer((_) async => 11);
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const MarkStoryAsViewedEvent(1)),
      expect: () => [
        isA<FeedLoadedState>()
            .having((s) => s.stories.first.viewsCount, 'viewsCount', 11),
      ],
      verify: (_) {
        verify(() => mockFeedRepository.recordStoryView(1)).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      'MarkStoryAsViewedEvent updates view counts for a secondary story in a grouped tray item',
      build: () {
        when(() => mockFeedRepository.recordStoryView(2))
            .thenAnswer((_) async => 1);
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [
          Story(
            id: 1,
            name: 'Author',
            avatarUrl: '',
            storyImageUrl: 'slide-1.jpg',
            caption: '',
            createdAt: DateTime.utc(2026, 11, 22),
            viewsCount: 4,
            slides: const ['slide-1.jpg', 'slide-2.jpg', 'slide-3.jpg'],
            slideStoryIds: const [1, 1, 2],
            slideViewsCounts: const [4, 4, 0],
          ),
        ],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const MarkStoryAsViewedEvent(2)),
      expect: () => [
        isA<FeedLoadedState>()
            .having((state) => state.stories.single.viewsCount, 'total views', 5)
            .having(
              (state) => state.stories.single.slideViewsCounts,
              'per-slide story views',
              [4, 4, 1],
            )
            .having(
              (state) => state.stories.single.getSlideViewsCount(2),
              'secondary story views',
              1,
            ),
      ],
      verify: (_) {
        verify(() => mockFeedRepository.recordStoryView(2)).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '4. MarkStoryAsViewedEvent ignores own story',
      build: () => FeedBloc(feedRepository: mockFeedRepository),
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleUserStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const MarkStoryAsViewedEvent(99)),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockFeedRepository.recordStoryView(any()));
      },
    );

    blocTest<FeedBloc, FeedState>(
      '5. ToggleStoryLikeEvent optimistically toggles like and confirms with repository',
      build: () {
        when(() => mockFeedRepository.toggleStoryLike(1))
            .thenAnswer((_) async => const StoryLikeResult(isLiked: true, likesCount: 1));
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const ToggleStoryLikeEvent(1)),
      expect: () => [
        isA<FeedLoadedState>()
            .having((s) => s.stories.first.isLiked, 'optimistic isLiked', true),
      ],
      verify: (_) {
        verify(() => mockFeedRepository.toggleStoryLike(1)).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '6. ToggleStoryLikeEvent rolls back on repository failure',
      build: () {
        when(() => mockFeedRepository.toggleStoryLike(1))
            .thenThrow(const ApiException('Like failed'));
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const ToggleStoryLikeEvent(1)),
      expect: () => [
        // Optimistic toggle
        isA<FeedLoadedState>()
            .having((s) => s.stories.first.isLiked, 'optimistic isLiked', true),
        // Reverted
        isA<FeedLoadedState>()
            .having((s) => s.stories.first.isLiked, 'reverted isLiked', false),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      '7. DeleteStoryEvent removes story from state and confirms with repository',
      build: () {
        when(() => mockFeedRepository.deleteStory(1))
            .thenAnswer((_) async {});
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const DeleteStoryEvent(1)),
      expect: () => [
        isA<FeedLoadedState>()
            .having((s) => s.stories.isEmpty, 'stories empty', true)
            .having((s) => s.actionFeedbackMessage, 'feedback', 'Story deleted successfully.'),
      ],
      verify: (_) {
        verify(() => mockFeedRepository.deleteStory(1)).called(1);
      },
    );

    blocTest<FeedBloc, FeedState>(
      '8. DeleteStoryEvent rolls back if repository throws exception',
      build: () {
        when(() => mockFeedRepository.deleteStory(1))
            .thenThrow(const ApiException('Forbidden to delete'));
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const DeleteStoryEvent(1)),
      expect: () => [
        // Optimistic removal
        isA<FeedLoadedState>()
            .having((s) => s.stories.isEmpty, 'stories empty', true),
        // Rollback with error
        isA<FeedLoadedState>()
            .having((s) => s.stories.length, 'stories restored', 1)
            .having((s) => s.actionFeedbackMessage, 'feedback', contains('Forbidden to delete')),
      ],
    );

    blocTest<FeedBloc, FeedState>(
      '9. LoadStoryViewersEvent loads viewers into state',
      build: () {
        when(() => mockFeedRepository.getStoryViewers(1))
            .thenAnswer((_) async => [
                  StoryViewerModel(
                    userId: 44,
                    fullName: 'Laila',
                    viewedAt: DateTime.now(),
                  ),
                ]);
        return FeedBloc(feedRepository: mockFeedRepository);
      },
      seed: () => FeedLoadedState(
        posts: const [],
        stories: [sampleInitialStory],
        recommendedInvestors: const [],
      ),
      act: (bloc) => bloc.add(const LoadStoryViewersEvent(1)),
      expect: () => [
        // Loading state
        isA<FeedLoadedState>()
            .having((s) => s.loadingStoryViewers[1], 'loading', true),
        // Viewers loaded
        isA<FeedLoadedState>()
            .having((s) => s.loadingStoryViewers[1], 'loading', false)
            .having((s) => s.storyViewers[1]?.length, 'viewers length', 1)
            .having((s) => s.storyViewers[1]?.first.fullName, 'first viewer name', 'Laila'),
      ],
      verify: (_) {
        verify(() => mockFeedRepository.getStoryViewers(1)).called(1);
      },
    );
  });
}
