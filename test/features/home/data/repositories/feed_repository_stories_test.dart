import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fikraty/core/network/network_exceptions.dart';
import 'package:fikraty/features/home/data/datasources/feed_local_data_source.dart';
import 'package:fikraty/features/home/data/datasources/feed_remote_data_source.dart';
import 'package:fikraty/features/home/data/models/story_model.dart';
import 'package:fikraty/features/home/data/repositories/feed_repository_impl.dart';
import 'package:fikraty/features/home/domain/entities/feed_mode.dart';
import 'package:fikraty/features/home/domain/entities/post.dart';

class MockFeedLocalDataSource extends Mock implements FeedLocalDataSource {}
class MockFeedRemoteDataSource extends Mock implements FeedRemoteDataSource {}

void main() {
  late MockFeedLocalDataSource mockLocalDataSource;
  late MockFeedRemoteDataSource mockRemoteDataSource;
  late FeedRepositoryImpl repoWithRemote;
  late FeedRepositoryImpl repoLocalOnly;

  final sampleStory = Story(
    id: 10,
    name: 'TechMENA',
    avatarUrl: 'https://example.com/avatar.jpg',
    storyImageUrl: 'https://example.com/story.jpg',
    caption: 'Big launch today',
    createdAt: DateTime.now(),
    isUserStory: false,
    hasUnviewed: true,
    viewsCount: 25,
    slides: const ['https://example.com/story.jpg'],
    slideCaptions: const ['Big launch today'],
    isLiked: false,
  );

  setUp(() {
    mockLocalDataSource = MockFeedLocalDataSource();
    mockRemoteDataSource = MockFeedRemoteDataSource();
    repoWithRemote = FeedRepositoryImpl(
      localDataSource: mockLocalDataSource,
      remoteDataSource: mockRemoteDataSource,
    );
    repoLocalOnly = FeedRepositoryImpl(
      localDataSource: mockLocalDataSource,
      remoteDataSource: null,
    );
  });

  group('FeedRepositoryImpl.getStories', () {
    test('1. Delegates to remoteDataSource.getStoryTray when remoteDataSource is configured', () async {
      when(() => mockRemoteDataSource.getStoryTray(mode: FeedMode.general))
          .thenAnswer((_) async => [sampleStory]);

      final result = await repoWithRemote.getStories(mode: FeedMode.general);

      expect(result.length, 1);
      expect(result.first.id, 10);
      verify(() => mockRemoteDataSource.getStoryTray(mode: FeedMode.general))
          .called(1);
      verifyZeroInteractions(mockLocalDataSource);
    });

    test('Deduplicates concurrent tray requests for the same mode', () async {
      final response = Completer<List<Story>>();
      when(() => mockRemoteDataSource.getStoryTray(mode: FeedMode.general))
          .thenAnswer((_) => response.future);

      final firstRequest = repoWithRemote.getStories(mode: FeedMode.general);
      final secondRequest = repoWithRemote.getStories(mode: FeedMode.general);
      response.complete([sampleStory]);

      final results = await Future.wait([firstRequest, secondRequest]);

      expect(results[0].single.id, 10);
      expect(results[1].single.id, 10);
      verify(() => mockRemoteDataSource.getStoryTray(mode: FeedMode.general))
          .called(1);

      await repoWithRemote.getStories(
        mode: FeedMode.general,
        forceRefresh: true,
      );
      verify(() => mockRemoteDataSource.getStoryTray(mode: FeedMode.general))
          .called(1);
    });

    test('2. Delegates to localDataSource.getStories when remoteDataSource is null', () async {
      when(() => mockLocalDataSource.getStories())
          .thenAnswer((_) async => [sampleStory]);

      final result = await repoLocalOnly.getStories();

      expect(result.length, 1);
      expect(result.first.id, 10);
      verify(() => mockLocalDataSource.getStories()).called(1);
      verifyZeroInteractions(mockRemoteDataSource);
    });

    test('3. Propagates remote exception without local fallback', () async {
      when(() => mockRemoteDataSource.getStoryTray(mode: FeedMode.general))
          .thenThrow(const ApiException('Server error'));

      expect(
        () => repoWithRemote.getStories(mode: FeedMode.general),
        throwsA(isA<ApiException>()),
      );
      verifyZeroInteractions(mockLocalDataSource);
    });
  });

  group('FeedRepositoryImpl.addStory', () {
    test('1. Uploads media with bytes first, then creates remote story', () async {
      when(() => mockRemoteDataSource.uploadStoryMedia(
            fileBytes: any(named: 'fileBytes'),
            fileName: any(named: 'fileName'),
          )).thenAnswer((_) async => const StorySlideUploadResult(
            mediaUrl: 'https://api.fikraty.com/media/uploaded.jpg',
            fileId: 101,
            storagePath: 'stories/uploaded.jpg',
            mimeType: 'image/jpeg',
          ));

      when(() => mockRemoteDataSource.createStory(
            startupId: any(named: 'startupId'),
            slides: any(named: 'slides'),
          )).thenAnswer((_) async => sampleStory);

      final story = await repoWithRemote.addStory(
        caption: 'My story caption',
        imageUrl: 'local_cache_path.jpg',
        imageBytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'my_photo.jpg',
      );

      expect(story.id, 10);
      verify(() => mockRemoteDataSource.uploadStoryMedia(
            fileBytes: Uint8List.fromList([1, 2, 3]),
            fileName: 'my_photo.jpg',
          )).called(1);
      verify(() => mockRemoteDataSource.createStory(
            startupId: null,
            slides: any(named: 'slides'),
          )).called(1);
      verifyZeroInteractions(mockLocalDataSource);
    });

    test('2. Skips upload when imageUrl is already http/https', () async {
      when(() => mockRemoteDataSource.createStory(
            startupId: any(named: 'startupId'),
            slides: any(named: 'slides'),
          )).thenAnswer((_) async => sampleStory);

      final story = await repoWithRemote.addStory(
        caption: 'Remote story',
        imageUrl: 'https://example.com/already_hosted.jpg',
      );

      expect(story.id, 10);
      verifyNever(() => mockRemoteDataSource.uploadStoryMedia(
            fileBytes: any(named: 'fileBytes'),
            filePath: any(named: 'filePath'),
            fileName: any(named: 'fileName'),
          ));
      verify(() => mockRemoteDataSource.createStory(
            startupId: null,
            slides: any(named: 'slides'),
          )).called(1);
    });

    test('3. Uses localDataSource.addStory when remoteDataSource is null', () async {
      when(() => mockLocalDataSource.addStory(
            caption: any(named: 'caption'),
            imageUrl: any(named: 'imageUrl'),
            imageBytes: any(named: 'imageBytes'),
            fileName: any(named: 'fileName'),
            startupId: any(named: 'startupId'),
          )).thenAnswer((_) async => sampleStory);

      final story = await repoLocalOnly.addStory(
        caption: 'Offline caption',
        imageUrl: 'local.jpg',
      );

      expect(story.id, 10);
      verify(() => mockLocalDataSource.addStory(
            caption: 'Offline caption',
            imageUrl: 'local.jpg',
            imageBytes: null,
            fileName: null,
            startupId: null,
          )).called(1);
      verifyZeroInteractions(mockRemoteDataSource);
    });

    test('4. Propagates remote upload exception without local fallback', () async {
      when(() => mockRemoteDataSource.uploadStoryMedia(
            fileBytes: any(named: 'fileBytes'),
            fileName: any(named: 'fileName'),
          )).thenThrow(const ApiException('Media upload rejected'));

      expect(
        () => repoWithRemote.addStory(
          caption: 'test',
          imageUrl: 'bad.jpg',
          imageBytes: Uint8List.fromList([1]),
        ),
        throwsA(isA<ApiException>()),
      );
      verifyZeroInteractions(mockLocalDataSource);
    });
  });

  group('FeedRepositoryImpl other story operations', () {
    test('1. recordStoryView delegates to remote', () async {
      when(() => mockRemoteDataSource.recordStoryView(10)).thenAnswer((_) async => 26);

      final views = await repoWithRemote.recordStoryView(10);
      expect(views, 26);
      verify(() => mockRemoteDataSource.recordStoryView(10)).called(1);
      verifyZeroInteractions(mockLocalDataSource);
    });

    test('2. toggleStoryLike delegates to remote', () async {
      when(() => mockRemoteDataSource.toggleStoryLike(10))
          .thenAnswer((_) async => const StoryLikeResult(isLiked: true, likesCount: 5));

      final result = await repoWithRemote.toggleStoryLike(10);
      expect(result.isLiked, true);
      expect(result.likesCount, 5);
      verify(() => mockRemoteDataSource.toggleStoryLike(10)).called(1);
      verifyZeroInteractions(mockLocalDataSource);
    });

    test('3. getStoryViewers delegates to remote', () async {
      final sampleViewers = [
        StoryViewerModel(
          userId: 5,
          fullName: 'Hassan',
          viewedAt: DateTime.now(),
        ),
      ];
      when(() => mockRemoteDataSource.getStoryViewers(10))
          .thenAnswer((_) async => sampleViewers);

      final viewers = await repoWithRemote.getStoryViewers(10);
      expect(viewers.length, 1);
      expect(viewers.first.fullName, 'Hassan');
      verify(() => mockRemoteDataSource.getStoryViewers(10, pageNumber: 1, pageSize: 10)).called(1);
      verifyZeroInteractions(mockLocalDataSource);
    });

    test('4. deleteStory delegates to remote', () async {
      when(() => mockRemoteDataSource.deleteStory(10)).thenAnswer((_) async {});

      await repoWithRemote.deleteStory(10);
      verify(() => mockRemoteDataSource.deleteStory(10)).called(1);
      verifyZeroInteractions(mockLocalDataSource);
    });

    test('5. Remote exceptions propagate for deleteStory', () async {
      when(() => mockRemoteDataSource.deleteStory(10))
          .thenThrow(const ApiException('Cannot delete'));

      expect(() => repoWithRemote.deleteStory(10), throwsA(isA<ApiException>()));
      verifyZeroInteractions(mockLocalDataSource);
    });
  });
}
