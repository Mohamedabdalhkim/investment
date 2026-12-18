import 'dart:typed_data';

import '../models/story_model.dart';
import '../models/tag_model.dart';
import '../../domain/entities/feed_mode.dart';
import '../../domain/entities/post.dart';
import '../../domain/entities/post_author_profile.dart';
import '../../domain/entities/comment_tree.dart';
import '../../domain/repositories/feed_repository.dart';
import '../datasources/feed_local_data_source.dart';
import '../datasources/feed_remote_data_source.dart';

class FeedRepositoryImpl implements FeedRepository {
  final FeedLocalDataSource localDataSource;
  final FeedRemoteDataSource? remoteDataSource;

  final Map<int, Post> _postCache = {};
  final Map<_FeedRequestKey, Future<List<Post>>> _feedRequests = {};
  final Map<_StoryTrayRequestKey, Future<List<Story>>> _storyTrayRequests = {};
  int _cacheEpoch = 0;

  FeedRepositoryImpl({required this.localDataSource, this.remoteDataSource});

  /// Allows pre-populating or updating the in-memory post cache.
  void cachePost(Post post) {
    _postCache[post.id] = post;
  }

  @override
  Future<List<Post>> getFeed({
    FeedMode mode = FeedMode.general,
    String? tag,
    PostType? type,
    int pageNumber = 1,
    int pageSize = 10,
    int? industryId,
    int? tagId,
    bool forceRefresh = false,
  }) async {
    if (remoteDataSource == null) {
      return await localDataSource.getFeed(tag: tag, type: type);
    }

    final key = _FeedRequestKey(
      mode: mode,
      tag: tag,
      type: type,
      pageNumber: pageNumber,
      pageSize: pageSize,
      industryId: industryId,
      tagId: tagId,
      epoch: _cacheEpoch,
    );
    final existingRequest = forceRefresh ? null : _feedRequests[key];
    if (existingRequest != null) return existingRequest;

    final request = _fetchRemoteFeed(
      mode: mode,
      tag: tag,
      type: type,
      pageNumber: pageNumber,
      pageSize: pageSize,
      industryId: industryId,
      tagId: tagId,
      epoch: key.epoch,
    );
    if (!forceRefresh) _feedRequests[key] = request;

    try {
      return await request;
    } finally {
      if (identical(_feedRequests[key], request)) {
        _feedRequests.remove(key);
      }
    }
  }

  @override
  Future<PostAuthorProfile> getPostAuthorProfile(int userId) {
    final remote = remoteDataSource;
    if (remote == null) {
      throw StateError('Author profiles require the remote data source.');
    }
    return remote.getPostAuthorProfile(userId);
  }

  @override
  Future<List<Story>> getStories({
    FeedMode mode = FeedMode.general,
    bool forceRefresh = false,
  }) async {
    if (remoteDataSource == null) {
      return await localDataSource.getStories();
    }

    final key = _StoryTrayRequestKey(mode: mode, epoch: _cacheEpoch);
    final existingRequest = forceRefresh ? null : _storyTrayRequests[key];
    if (existingRequest != null) return existingRequest;

    final request = remoteDataSource!.getStoryTray(mode: mode);
    if (!forceRefresh) _storyTrayRequests[key] = request;

    try {
      return await request;
    } finally {
      if (identical(_storyTrayRequests[key], request)) {
        _storyTrayRequests.remove(key);
      }
    }
  }

  Future<List<Post>> _fetchRemoteFeed({
    required FeedMode mode,
    required String? tag,
    required PostType? type,
    required int pageNumber,
    required int pageSize,
    required int? industryId,
    required int? tagId,
    required int epoch,
  }) async {
    // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
    var posts = await remoteDataSource!.getFeed(
      mode: mode.apiKey,
      pageNumber: pageNumber,
      pageSize: pageSize,
      industryId: industryId,
      tagId: tagId,
    );
    if (epoch == _cacheEpoch) {
      for (final post in posts) {
        _postCache[post.id] = post;
      }
    }
    if (tag != null && tag.isNotEmpty && tag != 'All') {
      final normalizedFilter = tag
          .trim()
          .replaceFirst(RegExp(r'^#'), '')
          .toLowerCase();
      posts = posts.where((post) {
        return post.tags.any(
          (postTag) =>
              postTag.trim().replaceFirst(RegExp(r'^#'), '').toLowerCase() ==
              normalizedFilter,
        );
      }).toList();
    }
    if (type != null) {
      posts = posts.where((post) => post.postType == type).toList();
    }
    return posts;
  }

  @override
  Future<List<RecommendedInvestor>> getRecommendedInvestors() async {
    return await localDataSource.getRecommendedInvestors();
  }

  @override
  Future<List<RecommendedFounder>> getRecommendedFounders() async {
    return await localDataSource.getRecommendedFounders();
  }

  @override
  Future<Post> toggleLike(int postId) async {
    if (remoteDataSource != null) {
      // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
      final result = await remoteDataSource!.toggleLike(postId);
      Post? post = _postCache[postId];
      if (post == null) {
        try {
          post = await remoteDataSource!.getPostById(postId);
        } catch (_) {
          post = Post(
            id: postId,
            authorUserId: 0,
            authorName: '',
            authorRole: '',
            authorAvatar: '',
            postType: PostType.update,
            content: '',
            createdAt: DateTime.now(),
          );
        }
      }
      final updated = post.copyWith(
        isLiked: result.isLiked,
        likeCount: result.likeCount,
      );
      _postCache[postId] = updated;
      return updated;
    }
    return await localDataSource.toggleLike(postId);
  }

  @override
  Future<Post> toggleBookmark(int postId) async {
    if (remoteDataSource != null) {
      // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
      final isSaved = await remoteDataSource!.toggleBookmark(postId);
      Post? post = _postCache[postId];
      if (post == null) {
        try {
          post = await remoteDataSource!.getPostById(postId);
        } catch (_) {
          post = Post(
            id: postId,
            authorUserId: 0,
            authorName: '',
            authorRole: '',
            authorAvatar: '',
            postType: PostType.update,
            content: '',
            createdAt: DateTime.now(),
          );
        }
      }
      final updated = post.copyWith(isBookmarked: isSaved);
      _postCache[postId] = updated;
      return updated;
    }
    return await localDataSource.toggleBookmark(postId);
  }

  @override
  Future<Post> votePoll(int postId, int pollOptionId) async {
    if (remoteDataSource != null) {
      var post = _postCache[postId];
      post ??= await remoteDataSource!.getPostById(postId);
      if (post.poll == null) {
        throw StateError('Post $postId does not contain a poll.');
      }

      final updatedPoll = await remoteDataSource!.votePoll(
        postId: postId,
        optionId: pollOptionId,
      );
      final updatedPost = post.copyWith(
        poll: updatedPoll.copyWith(expiresAt: post.poll!.expiresAt),
      );
      _postCache[postId] = updatedPost;
      return updatedPost;
    }

    return await localDataSource.votePoll(postId, pollOptionId);
  }

  @override
  Future<Post> createPost({
    required String content,
    required PostType postType,
    List<String>? tags,
    List<String>? mediaUrls,
    List<Uint8List>? mediaBytes,
    List<String>? mediaNames,
    String? pollQuestion,
    List<String>? pollOptions,
  }) async {
    if (remoteDataSource != null) {
      // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
      final post = await remoteDataSource!.createPost(
        content: content,
        postType: postType,
        tags: tags,
        mediaUrls: mediaUrls,
        mediaBytes: mediaBytes,
        mediaNames: mediaNames,
        pollQuestion: pollQuestion,
        pollOptions: pollOptions,
      );
      _postCache[post.id] = post;
      return post;
    }
    return await localDataSource.createPost(
      content: content,
      postType: postType,
      tags: tags,
      mediaUrls: mediaUrls,
      pollQuestion: pollQuestion,
      pollOptions: pollOptions,
    );
  }

  @override
  Future<Post> updatePost({
    required int postId,
    required String content,
  }) async {
    if (remoteDataSource != null) {
      final updated = await remoteDataSource!.updatePost(
        postId: postId,
        content: content,
      );
      _postCache[postId] = updated;
      return updated;
    }
    final updated = await localDataSource.updatePost(
      postId: postId,
      content: content,
    );
    _postCache[postId] = updated;
    return updated;
  }

  @override
  Future<void> deletePost(int postId) async {
    if (remoteDataSource != null) {
      await remoteDataSource!.deletePost(postId);
      _postCache.remove(postId);
      return;
    }
    await localDataSource.deletePost(postId);
    _postCache.remove(postId);
  }

  @override
  Future<List<Comment>> getComments(
    int postId, {
    int pageNumber = 1,
    int pageSize = 10,
  }) async {
    if (remoteDataSource != null) {
      // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
      final comments = await remoteDataSource!.getComments(
        postId,
        pageNumber: pageNumber,
        pageSize: pageSize,
      );
      final cached = _postCache[postId];
      if (cached != null) {
        final updated = cached.copyWith(comments: comments);
        _postCache[postId] = updated;
      }
      return comments;
    }
    return await localDataSource.getComments(
      postId,
      pageNumber: pageNumber,
      pageSize: pageSize,
    );
  }

  @override
  Future<Comment> addComment({
    required int postId,
    required String content,
    int? parentCommentId,
  }) async {
    if (remoteDataSource != null) {
      // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
      final comment = await remoteDataSource!.addComment(
        postId: postId,
        content: content,
        parentCommentId: parentCommentId,
      );
      final cached = _postCache[postId];
      if (cached != null) {
        final responseMatchesParent =
            parentCommentId == null ||
            comment.parentCommentId == parentCommentId;
        final insertion = responseMatchesParent
            ? insertCommentIntoTree(cached.comments, comment)
            : CommentTreeInsertionResult(
                comments: cached.comments,
                parentFound: false,
                inserted: false,
                alreadyPresent: containsCommentId(cached.comments, comment.id),
              );
        final updated = cached.copyWith(
          comments: insertion.comments,
          commentCount:
              cached.commentCount + (insertion.alreadyPresent ? 0 : 1),
        );
        _postCache[postId] = updated;
      }
      return comment;
    }
    return await localDataSource.addComment(
      postId: postId,
      content: content,
      parentCommentId: parentCommentId,
    );
  }

  @override
  Future<CommentLikeResult> toggleCommentLike({
    required int postId,
    required int commentId,
  }) async {
    if (remoteDataSource != null) {
      final updated = await remoteDataSource!.toggleCommentLike(
        postId: postId,
        commentId: commentId,
      );
      final cached = _postCache[postId];
      final cachedComment = cached == null
          ? null
          : _findComment(cached.comments, updated.commentId);
      if (cached != null && cachedComment != null) {
        final updatedComments = replaceCommentInTree(
          cached.comments,
          updated.commentId,
          cachedComment.copyWith(
            likeCount: updated.likeCount,
            isLiked: updated.isLikedByCurrentUser,
          ),
        );
        _postCache[postId] = cached.copyWith(comments: updatedComments);
      }
      return updated;
    }
    throw StateError('Comment likes require the remote API data source.');
  }

  Comment? _findComment(List<Comment> comments, int commentId) {
    for (final comment in comments) {
      if (comment.id == commentId) return comment;
      final nested = _findComment(comment.replies, commentId);
      if (nested != null) return nested;
    }
    return null;
  }

  @override
  Future<Comment> updateComment({
    required int postId,
    required int commentId,
    required String content,
  }) async {
    if (remoteDataSource != null) {
      final updated = await remoteDataSource!.updateComment(
        postId: postId,
        commentId: commentId,
        content: content,
      );
      // Update the in-memory post cache: replace comment/reply by ID
      final cached = _postCache[postId];
      if (cached != null) {
        final updatedComments = _replaceCommentInList(cached.comments, updated);
        _postCache[postId] = cached.copyWith(comments: updatedComments);
      }
      return updated;
    }
    return await localDataSource.updateComment(
      postId: postId,
      commentId: commentId,
      content: content,
    );
  }

  @override
  Future<int> deleteComment({
    required int postId,
    required int commentId,
  }) async {
    if (remoteDataSource != null) {
      final commentCount = await remoteDataSource!.deleteComment(
        postId: postId,
        commentId: commentId,
      );
      // Remove from post cache
      final cached = _postCache[postId];
      if (cached != null) {
        final updatedComments = _removeCommentFromList(
          cached.comments,
          commentId,
        );
        _postCache[postId] = cached.copyWith(
          comments: updatedComments,
          commentCount: commentCount,
        );
      }
      return commentCount;
    }
    return await localDataSource.deleteComment(
      postId: postId,
      commentId: commentId,
    );
  }

  /// Recursively replaces the comment/reply with matching ID anywhere in the tree.
  List<Comment> _replaceCommentInList(List<Comment> comments, Comment updated) {
    return comments.map((c) {
      if (c.id == updated.id) return updated;
      if (c.replies.isNotEmpty) {
        final updatedReplies = _replaceCommentInList(c.replies, updated);
        return c.copyWith(replies: updatedReplies);
      }
      return c;
    }).toList();
  }

  /// Recursively removes the comment/reply with matching ID anywhere in the tree.
  List<Comment> _removeCommentFromList(List<Comment> comments, int commentId) {
    final result = <Comment>[];
    for (final c in comments) {
      if (c.id == commentId) continue; // remove it
      if (c.replies.isNotEmpty) {
        final updatedReplies = _removeCommentFromList(c.replies, commentId);
        result.add(c.copyWith(replies: updatedReplies));
      } else {
        result.add(c);
      }
    }
    return result;
  }

  @override
  Future<Story> addStory({
    required String caption,
    required String imageUrl,
    Uint8List? imageBytes,
    String? fileName,
    int? startupId,
  }) async {
    if (remoteDataSource != null) {
      // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
      String mediaUrl = imageUrl;
      if (imageBytes != null ||
          (!imageUrl.startsWith('http://') &&
              !imageUrl.startsWith('https://'))) {
        final uploadResult = await remoteDataSource!.uploadStoryMedia(
          fileBytes: imageBytes,
          filePath: (imageBytes == null && !imageUrl.startsWith('data:'))
              ? imageUrl
              : null,
          fileName:
              fileName ?? 'story_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        mediaUrl = uploadResult.mediaUrl;
      }
      return await remoteDataSource!.createStory(
        startupId: startupId,
        slides: [
          CreateStorySlideModel(
            mediaUrl: mediaUrl,
            caption: caption.isNotEmpty ? caption : null,
            slideOrder: 0,
          ),
        ],
      );
    }
    return await localDataSource.addStory(
      caption: caption,
      imageUrl: imageUrl,
      imageBytes: imageBytes,
      fileName: fileName,
      startupId: startupId,
    );
  }

  @override
  Future<int> recordStoryView(int storyId) async {
    if (remoteDataSource != null) {
      return await remoteDataSource!.recordStoryView(storyId);
    }
    return await localDataSource.recordStoryView(storyId);
  }

  @override
  Future<StorySlideSeenResult> markStorySlideSeen(int slideId) async {
    if (remoteDataSource != null) {
      return await remoteDataSource!.markStorySlideSeen(slideId);
    }
    return await localDataSource.markStorySlideSeen(slideId);
  }

  @override
  Future<StoryLikeResult> toggleStoryLike(int storyId) async {
    if (remoteDataSource != null) {
      return await remoteDataSource!.toggleStoryLike(storyId);
    }
    return await localDataSource.toggleStoryLike(storyId);
  }

  @override
  Future<List<StoryViewerModel>> getStoryViewers(
    int storyId, {
    int pageNumber = 1,
    int pageSize = 10,
  }) async {
    if (remoteDataSource != null) {
      return await remoteDataSource!.getStoryViewers(
        storyId,
        pageNumber: pageNumber,
        pageSize: pageSize,
      );
    }
    return await localDataSource.getStoryViewers(
      storyId,
      pageNumber: pageNumber,
      pageSize: pageSize,
    );
  }

  @override
  Future<void> deleteStory(int storyId) async {
    if (remoteDataSource != null) {
      return await remoteDataSource!.deleteStory(storyId);
    }
    return await localDataSource.deleteStory(storyId);
  }

  @override
  Future<List<TagModel>> getTags() async {
    if (remoteDataSource != null) {
      // Remote failures must propagate to the caller; NEVER silently fall back to mock data.
      return await remoteDataSource!.getTags();
    }
    return await localDataSource.getTags();
  }

  @override
  void clearCache() {
    _cacheEpoch++;
    _postCache.clear();
    _feedRequests.clear();
    _storyTrayRequests.clear();
  }
}

class _FeedRequestKey {
  final FeedMode mode;
  final String? tag;
  final PostType? type;
  final int pageNumber;
  final int pageSize;
  final int? industryId;
  final int? tagId;
  final int epoch;

  const _FeedRequestKey({
    required this.mode,
    required this.tag,
    required this.type,
    required this.pageNumber,
    required this.pageSize,
    required this.industryId,
    required this.tagId,
    required this.epoch,
  });

  @override
  bool operator ==(Object other) =>
      other is _FeedRequestKey &&
      other.mode == mode &&
      other.tag == tag &&
      other.type == type &&
      other.pageNumber == pageNumber &&
      other.pageSize == pageSize &&
      other.industryId == industryId &&
      other.tagId == tagId &&
      other.epoch == epoch;

  @override
  int get hashCode => Object.hash(
    mode,
    tag,
    type,
    pageNumber,
    pageSize,
    industryId,
    tagId,
    epoch,
  );
}

class _StoryTrayRequestKey {
  final FeedMode mode;
  final int epoch;

  const _StoryTrayRequestKey({required this.mode, required this.epoch});

  @override
  bool operator ==(Object other) =>
      other is _StoryTrayRequestKey &&
      other.mode == mode &&
      other.epoch == epoch;

  @override
  int get hashCode => Object.hash(mode, epoch);
}
