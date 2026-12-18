import 'dart:typed_data';

import '../../data/models/story_model.dart';
import '../../data/models/tag_model.dart';
import '../entities/feed_mode.dart';
import '../entities/post.dart';
import '../entities/post_author_profile.dart';

abstract class FeedRepository {
  /// Fetches posts for the feed, optionally filtered by mode, tag, type, or pagination
  Future<List<Post>> getFeed({
    FeedMode mode = FeedMode.general,
    String? tag,
    PostType? type,
    int pageNumber = 1,
    int pageSize = 10,
    int? industryId,
    int? tagId,
    bool forceRefresh = false,
  });

  /// Fetches the persisted public profile of a post author.
  Future<PostAuthorProfile> getPostAuthorProfile(int userId);

  /// Fetches top stories
  Future<List<Story>> getStories({
    FeedMode mode = FeedMode.general,
    bool forceRefresh = false,
  });

  /// Fetches recommended investors matching user profile
  Future<List<RecommendedInvestor>> getRecommendedInvestors();

  /// Fetches recommended founders matching user profile
  Future<List<RecommendedFounder>> getRecommendedFounders();

  /// Toggle like on a post (post_likes)
  Future<Post> toggleLike(int postId);

  /// Toggle bookmark on a post (user_bookmarks)
  Future<Post> toggleBookmark(int postId);

  /// Vote on a poll option (poll_votes)
  Future<Post> votePoll(int postId, int pollOptionId);

  /// Create a new post (posts, post_tags, post_media, polls)
  Future<Post> createPost({
    required String content,
    required PostType postType,
    List<String>? tags,
    List<String>? mediaUrls,
    List<Uint8List>? mediaBytes,
    List<String>? mediaNames,
    String? pollQuestion,
    List<String>? pollOptions,
  });

  /// Updates an existing post's content
  Future<Post> updatePost({required int postId, required String content});

  /// Deletes an existing post
  Future<void> deletePost(int postId);

  /// Fetches comments for a post via remote or local source
  Future<List<Comment>> getComments(
    int postId, {
    int pageNumber = 1,
    int pageSize = 10,
  });

  /// Add a comment or reply to a post (comments)
  Future<Comment> addComment({
    required int postId,
    required String content,
    int? parentCommentId,
  });

  /// Update an existing comment or reply
  Future<Comment> updateComment({
    required int postId,
    required int commentId,
    required String content,
  });

  /// Delete a comment or reply
  Future<int> deleteComment({required int postId, required int commentId});

  /// Toggle like on a comment
  Future<CommentLikeResult> toggleCommentLike({
    required int postId,
    required int commentId,
  });

  /// Add a new story to stories tray
  Future<Story> addStory({
    required String caption,
    required String imageUrl,
    Uint8List? imageBytes,
    String? fileName,
    int? startupId,
  });

  /// Records a view on a story
  Future<int> recordStoryView(int storyId);

  /// Persists that one specific story slide was displayed to the current user.
  Future<StorySlideSeenResult> markStorySlideSeen(int slideId);

  /// Toggles like on a story
  Future<StoryLikeResult> toggleStoryLike(int storyId);

  /// Fetches viewers for a story
  Future<List<StoryViewerModel>> getStoryViewers(
    int storyId, {
    int pageNumber = 1,
    int pageSize = 10,
  });

  /// Deletes a story
  Future<void> deleteStory(int storyId);

  /// Fetches approved predefined tags
  Future<List<TagModel>> getTags();

  /// Clears in-memory caches (e.g. post details cache on logout or account switch)
  void clearCache();
}
