import 'package:flutter_test/flutter_test.dart';
import 'package:fikraty/core/constants/api_constants.dart';
import 'package:fikraty/features/home/data/models/post_model.dart';
import 'package:fikraty/features/home/domain/entities/post.dart';

void main() {
  group('PostModel and CommentModel Phase 6B Contract Parsing', () {
    test('PostModel parses backend camelCase payload with InvestorProfile fields', () {
      final json = {
        'id': 101,
        'authorUserId': 42,
        'authorName': 'Omar Khalil',
        'authorTitle': 'Principal',
        'authorAvatarUrl': 'avatars/omar.png',
        'authorFirmName': 'Wamda Capital',
        'authorInvestorType': 'VentureCapital',
        'isVerified': false,
        'postType': 'update',
        'content': 'Excited to announce new portfolio investments across MENA!',
        'tags': ['#VentureCapital', '#MENA'],
        'media': [],
        'likeCount': 45,
        'commentCount': 12,
        'shareCount': 3,
        'isLiked': true,
        'isBookmarked': false,
        'createdAt': '2026-11-15T10:00:00.000Z',
        'comments': [],
      };

      final model = PostModel.fromJson(json);

      expect(model.id, 101);
      expect(model.authorUserId, 42);
      expect(model.authorName, 'Omar Khalil');
      expect(model.authorFirmName, 'Wamda Capital');
      expect(model.authorInvestorType, 'VentureCapital');
      expect(model.content, contains('Excited to announce'));
    });

    test('PostModel parses Flutter snake_case payload with InvestorProfile fields', () {
      final json = {
        'id': 202,
        'author_user_id': 55,
        'author_name': 'Ingrid Larsen',
        'author_role': 'Partner',
        'author_avatar': 'https://example.com/avatar.jpg',
        'author_firm_name': 'Nordic Ventures',
        'author_investor_type': 'Angel',
        'is_verified': true,
        'post_type': 'funding',
        'content': 'Leading the seed round for clean health tech.',
        'tags': ['#HealthTech'],
        'media': [],
        'like_count': 100,
        'comment_count': 8,
        'share_count': 5,
        'is_liked': false,
        'is_bookmarked': true,
        'created_at': '2026-11-15T11:00:00.000Z',
        'comments': [],
      };

      final model = PostModel.fromJson(json);

      expect(model.id, 202);
      expect(model.authorUserId, 55);
      expect(model.authorName, 'Ingrid Larsen');
      expect(model.authorRole, 'Partner');
      expect(model.authorAvatar, 'https://example.com/avatar.jpg');
      expect(model.authorFirmName, 'Nordic Ventures');
      expect(model.authorInvestorType, 'Angel');
      expect(model.isVerified, isTrue);
    });

    test('PostModel parses payload without InvestorProfile fields (null safety)', () {
      final json = {
        'id': 303,
        'author_user_id': 77,
        'author_name': 'Founder Jane',
        'author_role': 'CEO',
        'author_avatar': 'https://example.com/jane.jpg',
        'post_type': 'update',
        'content': 'Launching MVP today!',
        'created_at': '2026-11-15T12:00:00.000Z',
      };

      final model = PostModel.fromJson(json);

      expect(model.id, 303);
      expect(model.authorFirmName, isNull);
      expect(model.authorInvestorType, isNull);
    });

    test('CommentModel parses both camelCase and snake_case investor fields', () {
      final camelJson = {
        'id': 501,
        'postId': 101,
        'authorUserId': 42,
        'authorName': 'Omar Khalil',
        'authorFirmName': 'Wamda Capital',
        'authorInvestorType': 'VentureCapital',
        'content': 'Great insights!',
        'createdAt': '2026-11-15T10:30:00.000Z',
      };

      final camelModel = CommentModel.fromJson(camelJson);
      expect(camelModel.authorFirmName, 'Wamda Capital');
      expect(camelModel.authorInvestorType, 'VentureCapital');

      final snakeJson = {
        'id': 502,
        'post_id': 101,
        'author_user_id': 55,
        'author_name': 'Ingrid Larsen',
        'author_firm_name': 'Nordic Ventures',
        'author_investor_type': 'Angel',
        'content': 'Agreed completely.',
        'created_at': '2026-11-15T10:35:00.000Z',
      };

      final snakeModel = CommentModel.fromJson(snakeJson);
      expect(snakeModel.authorFirmName, 'Nordic Ventures');
      expect(snakeModel.authorInvestorType, 'Angel');
    });

    test('CommentModel without investor fields returns null without failing', () {
      final json = {
        'id': 503,
        'post_id': 101,
        'author_user_id': 99,
        'author_name': 'Standard User',
        'content': 'Nice post!',
        'created_at': '2026-11-15T10:40:00.000Z',
      };

      final model = CommentModel.fromJson(json);
      expect(model.authorFirmName, isNull);
      expect(model.authorInvestorType, isNull);
    });
  });

  group('Story Entity Phase 6B copyWith and Equatable', () {
    final baseStory = Story(
      id: 1,
      name: 'Sarah Connor',
      avatarUrl: 'https://example.com/avatar.jpg',
      storyImageUrl: 'https://example.com/story.jpg',
      caption: 'Pitch Day Highlights',
      createdAt: DateTime.parse('2026-11-15T09:00:00Z'),
      authorFirmName: 'Cyberdyne Ventures',
      authorInvestorType: 'VentureCapital',
      hasUnviewed: true,
      viewsCount: 10,
      isLiked: false,
    );

    test('Story copyWith preserves authorFirmName and authorInvestorType when unrelated properties change', () {
      final updatedStory = baseStory.copyWith(
        hasUnviewed: false,
        viewsCount: 11,
        isLiked: true,
        caption: 'Updated caption',
      );

      expect(updatedStory.hasUnviewed, isFalse);
      expect(updatedStory.viewsCount, 11);
      expect(updatedStory.isLiked, isTrue);
      expect(updatedStory.caption, 'Updated caption');
      expect(updatedStory.authorFirmName, 'Cyberdyne Ventures');
      expect(updatedStory.authorInvestorType, 'VentureCapital');
    });

    test('Story copyWith allows explicitly updating authorFirmName and authorInvestorType', () {
      final updatedInvestor = baseStory.copyWith(
        authorFirmName: 'New Horizon Capital',
        authorInvestorType: 'PrivateEquity',
      );

      expect(updatedInvestor.authorFirmName, 'New Horizon Capital');
      expect(updatedInvestor.authorInvestorType, 'PrivateEquity');
    });

    test('Story Equatable detects differences in authorFirmName or authorInvestorType', () {
      final identicalStory = Story(
        id: 1,
        name: 'Sarah Connor',
        avatarUrl: 'https://example.com/avatar.jpg',
        storyImageUrl: 'https://example.com/story.jpg',
        caption: 'Pitch Day Highlights',
        createdAt: DateTime.parse('2026-11-15T09:00:00Z'),
        authorFirmName: 'Cyberdyne Ventures',
        authorInvestorType: 'VentureCapital',
        hasUnviewed: true,
        viewsCount: 10,
        isLiked: false,
      );

      final differentFirmStory = Story(
        id: 1,
        name: 'Sarah Connor',
        avatarUrl: 'https://example.com/avatar.jpg',
        storyImageUrl: 'https://example.com/story.jpg',
        caption: 'Pitch Day Highlights',
        createdAt: DateTime.parse('2026-11-15T09:00:00Z'),
        authorFirmName: 'Different Ventures',
        authorInvestorType: 'VentureCapital',
        hasUnviewed: true,
        viewsCount: 10,
        isLiked: false,
      );

      final differentTypeStory = Story(
        id: 1,
        name: 'Sarah Connor',
        avatarUrl: 'https://example.com/avatar.jpg',
        storyImageUrl: 'https://example.com/story.jpg',
        caption: 'Pitch Day Highlights',
        createdAt: DateTime.parse('2026-11-15T09:00:00Z'),
        authorFirmName: 'Cyberdyne Ventures',
        authorInvestorType: 'Angel',
        hasUnviewed: true,
        viewsCount: 10,
        isLiked: false,
      );

      expect(baseStory == identicalStory, isTrue);
      expect(baseStory == differentFirmStory, isFalse);
      expect(baseStory == differentTypeStory, isFalse);
    });
  });

  group('Phase 3A Backend Contract Deserialization Tests', () {
    test('All ten backend PostType numeric values deserialize correctly', () {
      final expectedMappings = {
        1: PostType.update,
        2: PostType.milestone,
        3: PostType.launch,
        4: PostType.funding,
        5: PostType.founderStory,
        6: PostType.investorPost,
        7: PostType.opportunity,
        8: PostType.discussion,
        9: PostType.question,
        10: PostType.poll,
      };

      for (final entry in expectedMappings.entries) {
        final json = {
          'id': 100 + entry.key,
          'authorUserId': 1,
          'postType': entry.key,
          'content': 'Post type ${entry.key}',
          'createdAt': '2026-11-16T10:00:00.000Z',
        };

        final model = PostModel.fromJson(json);
        expect(model.postType, entry.value,
            reason: 'Numeric postType ${entry.key} should map to ${entry.value}');
      }
    });

    test('Unknown numeric and string PostType values throw FormatException safely', () {
      final unknownNumeric = {
        'id': 999,
        'authorUserId': 1,
        'postType': 99,
        'content': 'Unknown type test',
        'createdAt': '2026-11-16T10:00:00.000Z',
      };
      expect(() => PostModel.fromJson(unknownNumeric), throwsA(isA<FormatException>()));

      final unknownString = {
        'id': 998,
        'authorUserId': 1,
        'postType': 'unsupported_type',
        'content': 'Unknown string type test',
        'createdAt': '2026-11-16T10:00:00.000Z',
      };
      expect(() => PostModel.fromJson(unknownString), throwsA(isA<FormatException>()));
    });

    test('Legacy string enum compatibility is preserved', () {
      final stringMappings = {
        'update': PostType.update,
        'milestone': PostType.milestone,
        'launch': PostType.launch,
        'funding': PostType.funding,
        'fundingannouncement': PostType.funding,
        'founderstory': PostType.founderStory,
        'investorpost': PostType.investorPost,
        'opportunity': PostType.opportunity,
        'discussion': PostType.discussion,
        'question': PostType.question,
        'poll': PostType.poll,
        'insight': PostType.insight,
      };

      for (final entry in stringMappings.entries) {
        final json = {
          'id': 200,
          'authorUserId': 1,
          'post_type': entry.key,
          'content': 'Legacy test for ${entry.key}',
          'createdAt': '2026-11-16T10:00:00.000Z',
        };

        final model = PostModel.fromJson(json);
        expect(model.postType, entry.value);
      }
    });

    test('Nested PostMedia parsing propagates real parent Post ID and resolves media URL', () {
      final postJson = {
        'id': 700,
        'authorUserId': 42,
        'postType': 1,
        'content': 'Post with media',
        'createdAt': '2026-11-16T10:00:00.000Z',
        'media': [
          {
            'id': 50,
            'fileId': 1234,
            'storagePath': 'uploads/img.png',
            'mimeType': 'image/png',
            'sortOrder': 0,
          },
          {
            'id': 51,
            'fileId': 5678,
            'storagePath': 'uploads/doc.pdf',
            'mimeType': 'application/pdf',
            'sortOrder': 1,
          },
        ],
      };

      final post = PostModel.fromJson(postJson);
      expect(post.media.length, 2);

      // Verify real parent ID propagation
      expect(post.media[0].postId, 700);
      expect(post.media[0].id, 50);
      expect(post.media[0].url, '${ApiConstants.baseUrl}/api/media/1234');
      expect(post.media[0].mediaType, MediaType.image);
      expect(post.media[0].sortOrder, 0);

      expect(post.media[1].postId, 700);
      expect(post.media[1].id, 51);
      expect(post.media[1].url, '${ApiConstants.baseUrl}/api/media/5678');
      expect(post.media[1].mediaType, MediaType.businessDocument);
      expect(post.media[1].sortOrder, 1);
    });

    test('Standalone PostMedia parsing fails without parent context and succeeds with parentPostId', () {
      final mediaDtoJson = {
        'id': 10,
        'fileId': 888,
        'storagePath': 'posts/888.jpg',
        'mimeType': 'image/jpeg',
        'sortOrder': 0,
      };

      // Fails without parentPostId
      expect(() => PostMediaModel.fromJson(mediaDtoJson), throwsA(isA<FormatException>()));

      // Succeeds with explicit parentPostId
      final parsed = PostMediaModel.fromJson(mediaDtoJson, parentPostId: 999);
      expect(parsed.id, 10);
      expect(parsed.postId, 999);
      expect(parsed.url, '${ApiConstants.baseUrl}/api/media/888');
    });

    test('Nested Poll and PollOption parsing propagates real parent Post ID and Poll ID', () {
      final postJson = {
        'id': 850,
        'authorUserId': 10,
        'postType': 10,
        'content': 'Community Poll',
        'createdAt': '2026-11-16T10:00:00.000Z',
        'poll': {
          'id': 33,
          'question': 'Which platform should we support next?',
          'expiresAt': '2026-12-31T23:59:59.000Z',
          'totalVotes': 250,
          'isExpired': false,
          'userVotedOptionId': 101,
          'options': [
            {
              'id': 101,
              'optionText': 'iOS',
              'voteCount': 150,
              'percentage': 60.0,
            },
            {
              'id': 102,
              'optionText': 'Desktop Linux',
              'voteCount': 100,
              'percentage': 40.0,
            },
          ],
        },
      };

      final post = PostModel.fromJson(postJson);
      expect(post.poll, isNotNull);
      final poll = post.poll!;

      // Real parent post ID propagated
      expect(poll.postId, 850);
      expect(poll.id, 33);
      expect(poll.question, 'Which platform should we support next?');
      expect(poll.totalVotes, 250);
      expect(poll.userVotedOptionId, 101);
      expect(poll.options.length, 2);

      // Real parent poll ID propagated to nested options
      expect(poll.options[0].pollId, 33);
      expect(poll.options[0].id, 101);
      expect(poll.options[0].optionText, 'iOS');
      expect(poll.options[0].voteCount, 150);

      expect(poll.options[1].pollId, 33);
      expect(poll.options[1].id, 102);
      expect(poll.options[1].optionText, 'Desktop Linux');
      expect(poll.options[1].voteCount, 100);
    });

    test('Standalone Poll and PollOption fail without parent ID context and succeed with explicit parent IDs', () {
      final pollDtoJson = {
        'id': 44,
        'question': 'Standalone question?',
        'totalVotes': 10,
        'options': [
          {
            'id': 1,
            'optionText': 'Yes',
            'voteCount': 8,
          },
        ],
      };

      // Fails without parentPostId
      expect(() => PollModel.fromJson(pollDtoJson), throwsA(isA<FormatException>()));

      // Succeeds with parentPostId, and propagates poll id 44 to its option
      final poll = PollModel.fromJson(pollDtoJson, parentPostId: 600);
      expect(poll.postId, 600);
      expect(poll.id, 44);
      expect(poll.options.first.pollId, 44);

      // Standalone option fails without parentPollId
      final optionDtoJson = {
        'id': 2,
        'optionText': 'No',
        'voteCount': 2,
      };
      expect(() => PollOptionModel.fromJson(optionDtoJson), throwsA(isA<FormatException>()));

      // Succeeds with explicit parentPollId
      final option = PollOptionModel.fromJson(optionDtoJson, parentPollId: 44);
      expect(option.pollId, 44);
      expect(option.id, 2);
    });

    test('FeedPostDto complete backend payload with isSaved, investorPost, and media deserializes accurately', () {
      final backendJson = {
        'id': 990,
        'authorUserId': 50,
        'authorName': 'Tariq Mansour',
        'authorTitle': 'General Partner',
        'authorAvatarUrl': 'https://example.com/avatar.jpg',
        'authorFirmName': 'Middle East VC',
        'authorInvestorType': 'VentureCapital',
        'authorStartupId': 12,
        'startupName': 'FinTech MENA',
        'startupLogoUrl': 'https://example.com/logo.png',
        'postType': 6,
        'content': 'Proud to back next-gen financial infrastructure.',
        'industryId': 4,
        'likeCount': 350,
        'commentCount': 42,
        'shareCount': 19,
        'createdAt': '2026-11-16T09:00:00.000Z',
        'updatedAt': '2026-11-16T09:15:00.000Z',
        'isLiked': true,
        'isSaved': true,
        'tags': ['#FinTech', '#VentureCapital'],
        'media': [
          {
            'id': 101,
            'fileId': 777,
            'storagePath': 'media/777.png',
            'mimeType': 'image/png',
            'sortOrder': 0,
          }
        ],
        'poll': null,
      };

      final post = PostModel.fromJson(backendJson);

      expect(post.id, 990);
      expect(post.authorUserId, 50);
      expect(post.authorName, 'Tariq Mansour');
      expect(post.authorRole, 'General Partner');
      expect(post.authorAvatar, 'https://example.com/avatar.jpg');
      expect(post.authorFirmName, 'Middle East VC');
      expect(post.authorInvestorType, 'VentureCapital');
      expect(post.postType, PostType.investorPost);
      expect(post.content, contains('financial infrastructure'));
      expect(post.likeCount, 350);
      expect(post.commentCount, 42);
      expect(post.shareCount, 19);
      expect(post.isLiked, isTrue);
      expect(post.isBookmarked, isTrue);
      expect(post.tags, ['#FinTech', '#VentureCapital']);
      expect(post.media.length, 1);
      expect(post.media[0].postId, 990);
      expect(post.media[0].url, '${ApiConstants.baseUrl}/api/media/777');
      expect(post.poll, isNull);
    });

    test('Nullable and omitted backend fields deserialize safely without errors', () {
      final minimalJson = {
        'id': 1000,
        'authorUserId': 88,
        'postType': 1,
        'content': 'Minimal post',
        'createdAt': '2026-11-16T11:00:00.000Z',
      };

      final post = PostModel.fromJson(minimalJson);

      expect(post.id, 1000);
      expect(post.authorUserId, 88);
      expect(post.authorName, '');
      expect(post.authorRole, '');
      expect(post.authorAvatar, '');
      expect(post.authorFirmName, isNull);
      expect(post.authorInvestorType, isNull);
      expect(post.isVerified, isFalse);
      expect(post.postType, PostType.update);
      expect(post.content, 'Minimal post');
      expect(post.tags, isEmpty);
      expect(post.media, isEmpty);
      expect(post.poll, isNull);
      expect(post.likeCount, 0);
      expect(post.commentCount, 0);
      expect(post.shareCount, 0);
      expect(post.isLiked, isFalse);
      expect(post.isBookmarked, isFalse);
      expect(post.comments, isEmpty);
    });

    test('toJson and fromEntity serialization preserve model and entity data', () {
      final post = PostModel(
        id: 111,
        authorUserId: 22,
        authorName: 'Test Author',
        authorRole: 'Founder',
        authorAvatar: 'https://example.com/avatar.jpg',
        postType: PostType.investorPost,
        content: 'Entity test content',
        createdAt: DateTime.parse('2026-11-16T10:00:00.000Z'),
        media: const [
          PostMediaModel(
            id: 1,
            postId: 111,
            url: 'http://localhost:5254/api/media/50',
            sortOrder: 0,
          ),
        ],
        poll: const PollModel(
          id: 5,
          postId: 111,
          question: 'Are you raising capital?',
          totalVotes: 10,
          options: [
            PollOptionModel(
              id: 51,
              pollId: 5,
              optionText: 'Yes',
              voteCount: 7,
            ),
          ],
        ),
      );

      final json = post.toJson();
      expect(json['id'], 111);
      expect(json['post_type'], 'investorPost');
      expect((json['media'] as List).length, 1);
      expect(json['poll'], isNotNull);

      final fromEntityModel = PostModel.fromEntity(post);
      expect(fromEntityModel.id, post.id);
      expect(fromEntityModel.postType, PostType.investorPost);
      expect(fromEntityModel.media.first.url, post.media.first.url);
      expect(fromEntityModel.poll?.question, post.poll?.question);
    });
  });
}
