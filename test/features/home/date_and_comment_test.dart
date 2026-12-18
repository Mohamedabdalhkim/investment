import 'package:fikraty/core/utils/date_time_utils.dart';
import 'package:fikraty/features/home/data/models/story_model.dart';
import 'package:fikraty/features/home/domain/entities/comment_tree.dart';
import 'package:fikraty/features/home/domain/entities/post.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('API date and relative time handling', () {
    test('parses naive API timestamps as UTC without double conversion', () {
      final parsed = parseApiDateTime(
        '2026-11-22T13:13:29',
        fieldName: 'createdAt',
      );
      expect(parsed.isUtc, isFalse);
      expect(parsed.toUtc(), DateTime.utc(2026, 11, 22, 13, 13, 29));
    });

    test('formats immediate and minute timestamps consistently', () {
      final now = DateTime(2026, 11, 22, 15, 13, 29);
      expect(formatRelativeTime(now, now: now), 'Just now');
      expect(
        formatRelativeTime(now.subtract(const Duration(minutes: 1)), now: now),
        '1 minute ago',
      );
    });

    test('parses story viewer timestamps using the API UTC convention', () {
      final viewer = StoryViewerModel.fromJson({
        'userId': 7,
        'fullName': 'Viewer',
        'viewedAt': '2026-11-22T13:13:29',
      });

      expect(
        viewer.viewedAt.toUtc(),
        DateTime.utc(2026, 11, 22, 13, 13, 29),
      );
    });
  });

  group('comment tree updates', () {
    Comment comment(int id, {bool isLiked = false, int likeCount = 0}) {
      return Comment(
        id: id,
        postId: 10,
        authorUserId: 20,
        authorName: 'Author',
        authorRole: 'Founder',
        authorAvatar: '',
        content: 'Comment',
        likeCount: likeCount,
        isLiked: isLiked,
        createdAt: DateTime.utc(2026, 11, 22),
      );
    }

    test('updates exactly the selected nested comment', () {
      final nested = comment(2);
      final parent = comment(1).copyWith(replies: [nested]);
      final updated = nested.copyWith(isLiked: true, likeCount: 1);

      final result = replaceCommentInTree([parent], 2, updated);

      expect(result.single.replies.single.isLiked, isTrue);
      expect(result.single.replies.single.likeCount, 1);
      expect(result.single.isLiked, isFalse);
    });

    test('unlike decreases count without going below zero', () {
      final liked = comment(3, isLiked: true, likeCount: 1);
      final unliked = liked.copyWith(
        isLiked: false,
        likeCount: (liked.likeCount - 1).clamp(0, 999999),
      );
      expect(unliked.isLiked, isFalse);
      expect(unliked.likeCount, 0);
    });
  });

  test('story slide view count uses the selected slide story', () {
    final story = Story(
      id: 1,
      authorUserId: 9,
      name: 'Your Story',
      avatarUrl: '',
      storyImageUrl: '',
      caption: '',
      createdAt: DateTime.utc(2026, 11, 22),
      isUserStory: true,
      viewsCount: 30,
      slideStoryIds: const [101, 102, 103],
      slideViewsCounts: const [3, 8, 19],
    );

    expect(story.getSlideStoryId(1), 102);
    expect(story.getSlideViewsCount(1), 8);
  });
}
