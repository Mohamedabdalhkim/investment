import 'dart:typed_data';

import 'package:dio/dio.dart';
// ignore: depend_on_referenced_packages
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:fikraty/core/network/api_client.dart';
import 'package:fikraty/core/network/network_exceptions.dart';

import '../../domain/entities/feed_mode.dart';
import '../../domain/entities/post.dart';
import '../../domain/entities/post_author_profile.dart';
import '../models/create_post_request_model.dart';
import '../models/post_author_profile_model.dart';
import '../models/post_model.dart';
import '../models/story_model.dart';
import '../models/tag_model.dart';

/// Detects and validates an image MIME type from byte magic numbers or file name/path.
/// Backend strictly accepts: image/jpeg, image/png, image/gif, image/webp.
String detectStoryImageMimeType({
  Uint8List? bytes,
  String? filePath,
  String? fileName,
  String? explicitMimeType,
}) {
  String? detectedFormat;

  if (bytes != null && bytes.length >= 3) {
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      detectedFormat = 'image/jpeg';
    } else if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      detectedFormat = 'image/png';
    } else if (bytes.length >= 4 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      detectedFormat = 'image/gif';
    } else if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      detectedFormat = 'image/webp';
    }
  }

  // Reject unsupported or corrupted bytes
  if (bytes != null && bytes.isNotEmpty && detectedFormat == null) {
    throw const FormatException(
      'Unsupported media type or corrupted image file header. Accepted formats: JPEG, PNG, GIF, WEBP.',
    );
  }

  // If detected from bytes, verify against declared MIME type if provided
  if (detectedFormat != null) {
    if (explicitMimeType != null && explicitMimeType.trim().isNotEmpty) {
      final normalizedExplicit = explicitMimeType.trim().toLowerCase();
      final isJpegMatch =
          detectedFormat == 'image/jpeg' &&
          (normalizedExplicit == 'image/jpeg' ||
              normalizedExplicit == 'image/jpg');
      if (!isJpegMatch && normalizedExplicit != detectedFormat) {
        throw FormatException(
          "Declared MIME type '$explicitMimeType' does not match detected format '$detectedFormat'.",
        );
      }
    }
    return detectedFormat;
  }

  // Fallback to explicit MIME type if bytes were not provided
  if (explicitMimeType != null && explicitMimeType.trim().isNotEmpty) {
    final normalized = explicitMimeType.trim().toLowerCase();
    if (normalized == 'image/jpeg' || normalized == 'image/jpg')
      return 'image/jpeg';
    if (normalized == 'image/png') return 'image/png';
    if (normalized == 'image/gif') return 'image/gif';
    if (normalized == 'image/webp') return 'image/webp';
    throw FormatException(
      "Unsupported MIME type '$explicitMimeType'. Accepted formats: JPEG, PNG, GIF, WEBP.",
    );
  }

  // Fallback to file extension
  final name = (filePath ?? fileName ?? '').toLowerCase();
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) {
    return 'image/jpeg';
  } else if (name.endsWith('.png')) {
    return 'image/png';
  } else if (name.endsWith('.gif')) {
    return 'image/gif';
  } else if (name.endsWith('.webp')) {
    return 'image/webp';
  }

  throw FormatException(
    'Unable to determine image MIME type for "$name". Supported formats: JPEG, PNG, GIF, WEBP.',
  );
}

/// Detects and validates media MIME type for post attachments.
/// Backend strictly accepts: image/jpeg, image/png, image/gif, image/webp, and application/pdf.
String detectPostMediaMimeType({
  Uint8List? bytes,
  String? filePath,
  String? fileName,
  String? explicitMimeType,
}) {
  String? detectedFormat;

  if (bytes != null && bytes.length >= 3) {
    // PDF: %PDF (25 50 44 46)
    if (bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46) {
      detectedFormat = 'application/pdf';
    } else if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      detectedFormat = 'image/jpeg';
    } else if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      detectedFormat = 'image/png';
    } else if (bytes.length >= 4 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x38) {
      detectedFormat = 'image/gif';
    } else if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      detectedFormat = 'image/webp';
    }
  }

  // Reject unsupported or corrupted bytes
  if (bytes != null && bytes.isNotEmpty && detectedFormat == null) {
    throw const FormatException(
      'Unsupported media type or corrupted file header. Accepted formats: PDF, JPEG, PNG, GIF, WEBP.',
    );
  }

  // If detected from bytes, verify against declared MIME type if provided
  if (detectedFormat != null) {
    if (explicitMimeType != null && explicitMimeType.trim().isNotEmpty) {
      final normalizedExplicit = explicitMimeType.trim().toLowerCase();
      final isJpegMatch =
          detectedFormat == 'image/jpeg' &&
          (normalizedExplicit == 'image/jpeg' ||
              normalizedExplicit == 'image/jpg');
      final isPdfMatch =
          detectedFormat == 'application/pdf' &&
          (normalizedExplicit == 'application/pdf' ||
              normalizedExplicit == 'application/x-pdf');
      if (!isJpegMatch && !isPdfMatch && normalizedExplicit != detectedFormat) {
        throw FormatException(
          "Declared MIME type '$explicitMimeType' does not match detected format '$detectedFormat'.",
        );
      }
    }
    return detectedFormat;
  }

  // Fallback to explicit MIME type if bytes were not provided
  if (explicitMimeType != null && explicitMimeType.trim().isNotEmpty) {
    final normalized = explicitMimeType.trim().toLowerCase();
    if (normalized == 'application/pdf' || normalized == 'application/x-pdf')
      return 'application/pdf';
    if (normalized == 'image/jpeg' || normalized == 'image/jpg')
      return 'image/jpeg';
    if (normalized == 'image/png') return 'image/png';
    if (normalized == 'image/gif') return 'image/gif';
    if (normalized == 'image/webp') return 'image/webp';
    throw FormatException(
      "Unsupported MIME type '$explicitMimeType'. Accepted formats: PDF, JPEG, PNG, GIF, WEBP.",
    );
  }

  // Fallback to file extension
  final name = (filePath ?? fileName ?? '').toLowerCase();
  if (name.endsWith('.pdf')) {
    return 'application/pdf';
  } else if (name.endsWith('.jpg') || name.endsWith('.jpeg')) {
    return 'image/jpeg';
  } else if (name.endsWith('.png')) {
    return 'image/png';
  } else if (name.endsWith('.gif')) {
    return 'image/gif';
  } else if (name.endsWith('.webp')) {
    return 'image/webp';
  }

  throw FormatException(
    'Unable to determine media MIME type for "$name". Supported formats: PDF, JPEG, PNG, GIF, WEBP.',
  );
}

/// Metadata for a paginated feed response from the backend.
class PagedFeedResult {
  final List<PostModel> posts;
  final int pageNumber;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasPreviousPage;
  final bool hasNextPage;

  const PagedFeedResult({
    required this.posts,
    required this.pageNumber,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });
}

/// Result of toggling like status on a post.
class LikeToggleResult {
  final bool isLiked;
  final int likeCount;

  const LikeToggleResult({required this.isLiked, required this.likeCount});
}

abstract class FeedRemoteDataSource {
  /// Fetches a paginated feed from `GET /api/feed`.
  Future<List<PostModel>> getFeed({
    String mode = 'personalized',
    int pageNumber = 1,
    int pageSize = 10,
    int? industryId,
    int? tagId,
  });

  /// The most recently parsed page metadata, preserved internally.
  PagedFeedResult? get lastPageResult;

  /// Creates a new post on `POST /api/posts` and attaches any provided media via `POST /api/posts/{id}/media`.
  Future<PostModel> createPost({
    required String content,
    required PostType postType,
    List<String>? tags,
    List<String>? mediaUrls,
    List<Uint8List>? mediaBytes,
    List<String>? mediaNames,
    String? pollQuestion,
    List<String>? pollOptions,
    DateTime? pollExpiresAt,
  });

  /// Uploads and attaches a single media file to an existing post via `POST /api/posts/{postId}/media`.
  Future<PostMediaModel> uploadPostMedia({
    required int postId,
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  });

  /// Retrieves a single post by ID from `GET /api/posts/{id}`.
  Future<PostModel> getPostById(int postId);

  /// Retrieves an author's profile from `GET /api/profiles/{userId}`.
  Future<PostAuthorProfile> getPostAuthorProfile(int userId);

  /// Submits one vote to `POST /api/posts/{postId}/poll/vote`.
  Future<PollModel> votePoll({required int postId, required int optionId});

  /// Updates an existing post's text content via `PUT /api/posts/{id}`.
  Future<PostModel> updatePost({required int postId, required String content});

  /// Deletes a post via `DELETE /api/posts/{id}`.
  Future<void> deletePost(int postId);

  /// Toggles like on a post via `POST /api/posts/{postId}/like`.
  Future<LikeToggleResult> toggleLike(int postId);

  /// Toggles bookmark (save) on a post via `POST /api/posts/{postId}/save`.
  Future<bool> toggleBookmark(int postId);

  /// Fetches comments for a post via `GET /api/posts/{postId}/comments`.
  Future<List<CommentModel>> getComments(
    int postId, {
    int pageNumber = 1,
    int pageSize = 10,
  });

  /// Adds a comment or reply to a post via `POST /api/posts/{postId}/comments`.
  Future<CommentModel> addComment({
    required int postId,
    required String content,
    int? parentCommentId,
  });

  /// Requires a backend comment-reaction contract before it can send a request.
  Future<CommentLikeResult> toggleCommentLike({
    required int postId,
    required int commentId,
  });

  /// Updates an existing comment or reply via `PUT /api/posts/{postId}/comments/{commentId}`.
  Future<CommentModel> updateComment({
    required int postId,
    required int commentId,
    required String content,
  });

  /// Deletes a comment or reply via `DELETE /api/posts/{postId}/comments/{commentId}`.
  Future<int> deleteComment({required int postId, required int commentId});

  /// Fetches approved predefined tags from `GET /api/feed/tags`.
  Future<List<TagModel>> getTags();

  /// Fetches active stories tray for authenticated user from `GET /api/stories/tray`.
  Future<List<Story>> getStoryTray({FeedMode mode = FeedMode.general});

  /// Uploads a story slide media file via `POST /api/stories/media`.
  Future<StorySlideUploadResult> uploadStoryMedia({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
    String? mimeType,
  });

  /// Creates a story with one or more slides via `POST /api/stories`.
  Future<Story> createStory({
    int? startupId,
    required List<CreateStorySlideModel> slides,
  });

  /// Records a view on a story idempotently via `POST /api/stories/{id}/view`.
  Future<int> recordStoryView(int storyId);

  /// Persists a view of one displayed slide for the authenticated user.
  Future<StorySlideSeenResult> markStorySlideSeen(int slideId);

  /// Toggles like reaction on a story via `POST /api/stories/{id}/like`.
  Future<StoryLikeResult> toggleStoryLike(int storyId);

  /// Retrieves paginated viewers for author's story via `GET /api/stories/{id}/viewers`.
  Future<List<StoryViewerModel>> getStoryViewers(
    int storyId, {
    int pageNumber = 1,
    int pageSize = 10,
  });

  /// Deletes a story and cleans up records via `DELETE /api/stories/{id}`.
  Future<void> deleteStory(int storyId);
}

class FeedRemoteDataSourceImpl implements FeedRemoteDataSource {
  final ApiClient apiClient;

  PagedFeedResult? _lastPageResult;

  FeedRemoteDataSourceImpl({required this.apiClient});

  @override
  PagedFeedResult? get lastPageResult => _lastPageResult;

  @override
  Future<List<PostModel>> getFeed({
    String mode = 'personalized',
    int pageNumber = 1,
    int pageSize = 10,
    int? industryId,
    int? tagId,
  }) async {
    final queryParameters = <String, dynamic>{
      'mode': mode,
      'pageNumber': pageNumber,
      'pageSize': pageSize,
    };
    if (industryId != null) {
      queryParameters['industryId'] = industryId;
    }
    if (tagId != null) {
      queryParameters['tagId'] = tagId;
    }

    final dynamic response = await apiClient.get(
      '/api/feed',
      queryParameters: queryParameters,
    );

    final Map<String, dynamic> dataMap;
    if (response is Map<String, dynamic>) {
      if (response.containsKey('success')) {
        final success = response['success'] as bool? ?? false;
        if (!success) {
          final message =
              response['message'] as String? ?? 'Failed to load feed';
          throw ApiException(message);
        }
        final rawData = response['data'];
        if (rawData is! Map<String, dynamic>) {
          throw const FormatException(
            'Malformed feed response: missing data envelope',
          );
        }
        dataMap = rawData;
      } else if (response.containsKey('items')) {
        dataMap = response;
      } else {
        throw const FormatException(
          'Malformed feed response: unrecognized envelope',
        );
      }
    } else {
      throw const FormatException(
        'Malformed feed response: expected JSON object',
      );
    }

    final rawItems = dataMap['items'];
    if (rawItems is! List) {
      throw const FormatException(
        'Malformed feed response: missing items list',
      );
    }

    final pageNum = (dataMap['pageNumber'] as num?)?.toInt() ?? pageNumber;
    final pSize = (dataMap['pageSize'] as num?)?.toInt() ?? pageSize;
    final totalCount =
        (dataMap['totalCount'] as num?)?.toInt() ?? rawItems.length;
    final totalPages = (dataMap['totalPages'] as num?)?.toInt() ?? 1;
    final hasPrev = dataMap['hasPreviousPage'] as bool? ?? false;
    final hasNext = dataMap['hasNextPage'] as bool? ?? false;

    final posts = rawItems
        .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
        .toList();

    _lastPageResult = PagedFeedResult(
      posts: posts,
      pageNumber: pageNum,
      pageSize: pSize,
      totalCount: totalCount,
      totalPages: totalPages,
      hasPreviousPage: hasPrev,
      hasNextPage: hasNext,
    );

    return posts;
  }

  @override
  Future<PostModel> createPost({
    required String content,
    required PostType postType,
    List<String>? tags,
    List<String>? mediaUrls,
    List<Uint8List>? mediaBytes,
    List<String>? mediaNames,
    String? pollQuestion,
    List<String>? pollOptions,
    DateTime? pollExpiresAt,
  }) async {
    CreatePollRequestModel? pollModel;
    if (postType == PostType.poll &&
        pollQuestion != null &&
        pollQuestion.trim().isNotEmpty &&
        pollOptions != null &&
        pollOptions.isNotEmpty) {
      pollModel = CreatePollRequestModel(
        question: pollQuestion,
        options: pollOptions,
        expiresAt: pollExpiresAt,
      );
    }

    final requestModel = CreatePostRequestModel(
      content: content,
      postType: postType,
      tags: tags ?? const [],
      poll: pollModel,
    );

    final dynamic response = await apiClient.post(
      '/api/posts',
      data: requestModel.toJson(),
    );

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to create post',
    );

    var createdPost = PostModel.fromJson(dataMap);

    // If media attachments exist, upload them sequentially to POST /api/posts/{postId}/media
    final uploadedMedia = <PostMediaModel>[];

    if (mediaBytes != null && mediaBytes.isNotEmpty) {
      for (int i = 0; i < mediaBytes.length; i++) {
        final fileName = mediaNames != null && i < mediaNames.length
            ? mediaNames[i]
            : 'media_$i.jpg';
        final media = await uploadPostMedia(
          postId: createdPost.id,
          fileBytes: mediaBytes[i],
          fileName: fileName,
        );
        uploadedMedia.add(media);
      }
    } else if (mediaUrls != null && mediaUrls.isNotEmpty) {
      for (int i = 0; i < mediaUrls.length; i++) {
        final path = mediaUrls[i];
        final fileName = mediaNames != null && i < mediaNames.length
            ? mediaNames[i]
            : path.split(RegExp(r'[/\\]')).last;
        final media = await uploadPostMedia(
          postId: createdPost.id,
          filePath: path,
          fileName: fileName,
        );
        uploadedMedia.add(media);
      }
    }

    if (uploadedMedia.isNotEmpty) {
      createdPost = PostModel(
        id: createdPost.id,
        authorUserId: createdPost.authorUserId,
        authorName: createdPost.authorName,
        authorRole: createdPost.authorRole,
        authorAvatar: createdPost.authorAvatar,
        authorFirmName: createdPost.authorFirmName,
        authorInvestorType: createdPost.authorInvestorType,
        isVerified: createdPost.isVerified,
        postType: createdPost.postType,
        content: createdPost.content,
        tags: createdPost.tags,
        media: [...createdPost.media, ...uploadedMedia],
        poll: createdPost.poll,
        likeCount: createdPost.likeCount,
        commentCount: createdPost.commentCount,
        shareCount: createdPost.shareCount,
        isLiked: createdPost.isLiked,
        isBookmarked: createdPost.isBookmarked,
        createdAt: createdPost.createdAt,
        comments: createdPost.comments,
      );
    }

    return createdPost;
  }

  @override
  Future<PostMediaModel> uploadPostMedia({
    required int postId,
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
  }) async {
    final resolvedMime = detectPostMediaMimeType(
      bytes: fileBytes,
      filePath: filePath,
      fileName: fileName,
    );
    final parts = resolvedMime.split('/');
    final contentType = http_parser.MediaType(parts[0], parts[1]);

    final MultipartFile multipartFile;
    if (fileBytes != null) {
      multipartFile = MultipartFile.fromBytes(
        fileBytes,
        filename: fileName,
        contentType: contentType,
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      multipartFile = await MultipartFile.fromFile(
        filePath,
        filename: fileName,
        contentType: contentType,
      );
    } else {
      throw const FormatException(
        'uploadPostMedia requires filePath or fileBytes',
      );
    }

    final formData = FormData.fromMap({'file': multipartFile});

    final dynamic response = await apiClient.post(
      '/api/posts/$postId/media',
      data: formData,
    );

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to upload media',
    );

    return PostMediaModel.fromJson(dataMap, parentPostId: postId);
  }

  @override
  Future<PostModel> getPostById(int postId) async {
    final dynamic response = await apiClient.get('/api/posts/$postId');

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to retrieve post',
    );

    return PostModel.fromJson(dataMap);
  }

  @override
  Future<PostAuthorProfile> getPostAuthorProfile(int userId) async {
    final dynamic response = await apiClient.get('/api/profiles/$userId');
    final dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to retrieve author profile',
    );
    return PostAuthorProfileModel.fromJson(dataMap);
  }

  @override
  Future<PollModel> votePoll({
    required int postId,
    required int optionId,
  }) async {
    final response = await apiClient.post(
      '/api/posts/$postId/poll/vote',
      data: {'optionId': optionId},
    );

    final data = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to vote on poll in post $postId',
    );
    final pollData = Map<String, dynamic>.from(data)
      ..['id'] = data['pollId'] ?? data['id']
      ..['postId'] = postId;

    return PollModel.fromJson(pollData, parentPostId: postId);
  }

  @override
  Future<PostModel> updatePost({
    required int postId,
    required String content,
  }) async {
    final dynamic response = await apiClient.put(
      '/api/posts/$postId',
      data: {'content': content},
    );

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to update post',
    );

    return PostModel.fromJson(dataMap);
  }

  @override
  Future<void> deletePost(int postId) async {
    final dynamic response = await apiClient.delete('/api/posts/$postId');

    if (response is Map<String, dynamic> && response.containsKey('success')) {
      final success = response['success'] as bool? ?? false;
      if (!success) {
        final message =
            response['message'] as String? ?? 'Failed to delete post $postId';
        throw ApiException(message);
      }
    }
  }

  @override
  Future<List<TagModel>> getTags() async {
    final dynamic response = await apiClient.get('/api/feed/tags');

    final List<dynamic> list;
    if (response is Map<String, dynamic>) {
      if (response.containsKey('success')) {
        final success = response['success'] as bool? ?? false;
        if (!success) {
          final message =
              response['message'] as String? ?? 'Failed to load tags';
          throw ApiException(message);
        }
        final rawData = response['data'];
        if (rawData is! List) {
          throw const FormatException(
            'Malformed tags response: missing data list',
          );
        }
        list = rawData;
      } else if (response.containsKey('data') && response['data'] is List) {
        list = response['data'] as List;
      } else {
        throw const FormatException(
          'Malformed tags response: unrecognized envelope',
        );
      }
    } else if (response is List) {
      list = response;
    } else {
      throw const FormatException(
        'Malformed tags response: expected JSON object or list',
      );
    }

    return list
        .map((item) => TagModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<LikeToggleResult> toggleLike(int postId) async {
    final response = await apiClient.post('/api/posts/$postId/like');
    final data = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to toggle like on post $postId',
    );
    final isLiked =
        data['isLiked'] as bool? ?? data['is_liked'] as bool? ?? false;
    final likeCount =
        (data['likeCount'] as num? ?? data['like_count'] as num? ?? 0).toInt();
    return LikeToggleResult(isLiked: isLiked, likeCount: likeCount);
  }

  @override
  Future<bool> toggleBookmark(int postId) async {
    final response = await apiClient.post('/api/posts/$postId/save');
    final data = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to toggle bookmark on post $postId',
    );
    final isSaved =
        data['isSaved'] as bool? ?? data['is_saved'] as bool? ?? false;
    return isSaved;
  }

  @override
  Future<List<CommentModel>> getComments(
    int postId, {
    int pageNumber = 1,
    int pageSize = 10,
  }) async {
    final response = await apiClient.get(
      '/api/posts/$postId/comments',
      queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
    );

    final List<dynamic> items;
    if (response is Map<String, dynamic>) {
      if (response.containsKey('success')) {
        final success = response['success'] as bool? ?? false;
        if (!success) {
          final message =
              response['message'] as String? ??
              'Failed to retrieve comments for post $postId';
          throw ApiException(message);
        }
        final data = response['data'];
        if (data is Map<String, dynamic> && data['items'] is List) {
          items = data['items'] as List<dynamic>;
        } else if (data is List) {
          items = data;
        } else {
          throw const FormatException(
            'Malformed comments response: missing items list',
          );
        }
      } else if (response['items'] is List) {
        items = response['items'] as List<dynamic>;
      } else {
        throw const FormatException(
          'Malformed comments response: expected items list',
        );
      }
    } else if (response is List) {
      items = response;
    } else {
      throw const FormatException(
        'Malformed comments response: expected JSON object or list',
      );
    }

    return items
        .map((e) => CommentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<CommentModel> addComment({
    required int postId,
    required String content,
    int? parentCommentId,
  }) async {
    final payload = <String, dynamic>{'content': content.trim()};
    if (parentCommentId != null) {
      payload['parentCommentId'] = parentCommentId;
    }

    final response = await apiClient.post(
      '/api/posts/$postId/comments',
      data: payload,
    );

    final data = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to add comment to post $postId',
    );

    return CommentModel.fromJson(data);
  }

  @override
  Future<CommentLikeResult> toggleCommentLike({
    required int postId,
    required int commentId,
  }) async {
    final response = await apiClient.post(
      '/api/posts/$postId/comments/$commentId/like',
    );
    final data = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to toggle like on comment $commentId',
    );
    return CommentLikeResultModel.fromJson(data);
  }

  @override
  Future<CommentModel> updateComment({
    required int postId,
    required int commentId,
    required String content,
  }) async {
    final response = await apiClient.put(
      '/api/posts/$postId/comments/$commentId',
      data: {'content': content.trim()},
    );

    final data = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to update comment $commentId',
    );

    return CommentModel.fromJson(data);
  }

  @override
  Future<int> deleteComment({
    required int postId,
    required int commentId,
  }) async {
    final response = await apiClient.delete(
      '/api/posts/$postId/comments/$commentId',
    );

    if (response is! Map<String, dynamic>) {
      throw FormatException(
        'Failed to delete comment $commentId: expected JSON object',
      );
    }

    if (response.containsKey('success')) {
      final success = response['success'] as bool? ?? false;
      if (!success) {
        final message =
            response['message'] as String? ??
            'Failed to delete comment $commentId';
        throw ApiException(message);
      }

      final data = response['data'];
      if (data is num) return data.toInt();
      throw FormatException(
        'Failed to delete comment $commentId: missing updated comment count',
      );
    }

    final count = response['commentCount'] ?? response['comment_count'];
    if (count is num) return count.toInt();
    throw FormatException(
      'Failed to delete comment $commentId: missing updated comment count',
    );
  }

  @override
  Future<List<Story>> getStoryTray({FeedMode mode = FeedMode.general}) async {
    final dynamic response = await apiClient.get(
      '/api/stories/tray',
      queryParameters: {'includeGlobal': mode == FeedMode.general},
    );

    final List<dynamic> list = _extractResponseDataList(
      response,
      fallbackErrorMessage: 'Failed to retrieve story tray',
    );

    return list
        .map(
          (item) =>
              StoryTrayItemModel.fromJson(item as Map<String, dynamic>)
                  .toEntity(),
        )
        .toList();
  }

  @override
  Future<StorySlideUploadResult> uploadStoryMedia({
    String? filePath,
    Uint8List? fileBytes,
    required String fileName,
    String? mimeType,
  }) async {
    final resolvedMime = detectStoryImageMimeType(
      bytes: fileBytes,
      filePath: filePath,
      fileName: fileName,
      explicitMimeType: mimeType,
    );
    final parts = resolvedMime.split('/');
    final contentType = http_parser.MediaType(parts[0], parts[1]);

    final MultipartFile multipartFile;
    if (fileBytes != null) {
      multipartFile = MultipartFile.fromBytes(
        fileBytes,
        filename: fileName,
        contentType: contentType,
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      multipartFile = await MultipartFile.fromFile(
        filePath,
        filename: fileName,
        contentType: contentType,
      );
    } else {
      throw const FormatException(
        'uploadStoryMedia requires filePath or fileBytes',
      );
    }

    final formData = FormData.fromMap({'file': multipartFile});

    final dynamic response = await apiClient.post(
      '/api/stories/media',
      data: formData,
    );

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to upload story media',
    );

    return StorySlideUploadResult.fromJson(dataMap);
  }

  @override
  Future<Story> createStory({
    int? startupId,
    required List<CreateStorySlideModel> slides,
  }) async {
    final payload = <String, dynamic>{
      'startupId': startupId,
      'slides': slides.map((s) => s.toJson()).toList(),
    };

    final dynamic response = await apiClient.post(
      '/api/stories',
      data: payload,
    );

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to create story',
    );

    return StoryTrayItemModel.fromJson(dataMap).toEntity();
  }

  @override
  Future<int> recordStoryView(int storyId) async {
    final dynamic response = await apiClient.post('/api/stories/$storyId/view');

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to record story view for $storyId',
    );

    return (dataMap['viewsCount'] ?? dataMap['views_count'] as num?)?.toInt() ??
        0;
  }

  @override
  Future<StorySlideSeenResult> markStorySlideSeen(int slideId) async {
    final response = await apiClient.post('/api/stories/slides/$slideId/seen');
    final dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to mark story slide $slideId as seen',
    );
    return StorySlideSeenResult.fromJson(dataMap);
  }

  @override
  Future<StoryLikeResult> toggleStoryLike(int storyId) async {
    final dynamic response = await apiClient.post('/api/stories/$storyId/like');

    final Map<String, dynamic> dataMap = _extractResponseData(
      response,
      fallbackErrorMessage: 'Failed to toggle story like for $storyId',
    );

    return StoryLikeResult.fromJson(dataMap);
  }

  @override
  Future<List<StoryViewerModel>> getStoryViewers(
    int storyId, {
    int pageNumber = 1,
    int pageSize = 10,
  }) async {
    final dynamic response = await apiClient.get(
      '/api/stories/$storyId/viewers',
      queryParameters: {'pageNumber': pageNumber, 'pageSize': pageSize},
    );

    final List<dynamic> items;
    if (response is Map<String, dynamic>) {
      if (response.containsKey('success')) {
        final success = response['success'] as bool? ?? false;
        if (!success) {
          final message =
              response['message'] as String? ??
              'Failed to retrieve viewers for story $storyId';
          throw ApiException(message);
        }
        final data = response['data'];
        if (data is Map<String, dynamic> && data['items'] is List) {
          items = data['items'] as List<dynamic>;
        } else if (data is List) {
          items = data;
        } else {
          throw const FormatException(
            'Malformed story viewers response: missing items list',
          );
        }
      } else if (response['items'] is List) {
        items = response['items'] as List<dynamic>;
      } else {
        throw const FormatException(
          'Malformed story viewers response: expected items list',
        );
      }
    } else if (response is List) {
      items = response;
    } else {
      throw const FormatException(
        'Malformed story viewers response: expected JSON object or list',
      );
    }

    return items
        .map((e) => StoryViewerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> deleteStory(int storyId) async {
    final dynamic response = await apiClient.delete('/api/stories/$storyId');

    if (response is Map<String, dynamic> && response.containsKey('success')) {
      final success = response['success'] as bool? ?? false;
      if (!success) {
        final message =
            response['message'] as String? ?? 'Failed to delete story $storyId';
        throw ApiException(message);
      }
    }
  }

  Map<String, dynamic> _extractResponseData(
    dynamic response, {
    required String fallbackErrorMessage,
  }) {
    if (response is! Map<String, dynamic>) {
      throw FormatException('$fallbackErrorMessage: expected JSON object');
    }

    if (response.containsKey('success')) {
      final success = response['success'] as bool? ?? false;
      if (!success) {
        final message = response['message'] as String? ?? fallbackErrorMessage;
        throw ApiException(message);
      }
      final rawData = response['data'];
      if (rawData is! Map<String, dynamic>) {
        throw FormatException('$fallbackErrorMessage: missing data envelope');
      }
      return rawData;
    }

    return response;
  }

  List<dynamic> _extractResponseDataList(
    dynamic response, {
    required String fallbackErrorMessage,
  }) {
    if (response is! Map<String, dynamic>) {
      if (response is List) return response;
      throw FormatException(
        '$fallbackErrorMessage: expected JSON object or list',
      );
    }

    if (response.containsKey('success')) {
      final success = response['success'] as bool? ?? false;
      if (!success) {
        final message = response['message'] as String? ?? fallbackErrorMessage;
        throw ApiException(message);
      }
      final rawData = response['data'];
      if (rawData is! List) {
        throw FormatException(
          '$fallbackErrorMessage: missing data list envelope',
        );
      }
      return rawData;
    }

    if (response.containsKey('data') && response['data'] is List) {
      return response['data'] as List;
    }

    throw FormatException('$fallbackErrorMessage: unrecognized envelope');
  }
}
