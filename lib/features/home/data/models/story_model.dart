import 'package:equatable/equatable.dart';
import 'package:fikraty/core/constants/api_constants.dart';
import 'package:fikraty/core/utils/date_time_utils.dart';

import '../../domain/entities/post.dart';

class StorySlideModel extends Equatable {
  final int id;
  final int storyId;
  final String mediaUrl;
  final String? caption;
  final String? drawingData;
  final int slideOrder;
  final bool isViewed;

  const StorySlideModel({
    required this.id,
    required this.storyId,
    required this.mediaUrl,
    this.caption,
    this.drawingData,
    this.slideOrder = 0,
    this.isViewed = false,
  });

  factory StorySlideModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['slideId'];
    final rawStoryId = json['storyId'] ?? json['story_id'];
    final rawUrl =
        (json['mediaUrl'] ?? json['media_url'] ?? json['url']) as String? ?? '';
    final url =
        (rawUrl.startsWith('http://') ||
            rawUrl.startsWith('https://') ||
            rawUrl.isEmpty)
        ? rawUrl
        : '${ApiConstants.baseUrl}${rawUrl.startsWith('/') ? '' : '/'}$rawUrl';

    return StorySlideModel(
      id: (rawId as num?)?.toInt() ?? 0,
      storyId: (rawStoryId as num?)?.toInt() ?? 0,
      mediaUrl: url,
      caption: json['caption'] as String?,
      drawingData:
          json['drawingData'] as String? ?? json['drawing_data'] as String?,
      slideOrder:
          (json['slideOrder'] ?? json['slide_order'] as num?)?.toInt() ?? 0,
      isViewed: (json['isViewed'] ?? json['is_viewed']) as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'storyId': storyId,
    'mediaUrl': mediaUrl,
    'caption': caption,
    'drawingData': drawingData,
    'slideOrder': slideOrder,
    'isViewed': isViewed,
  };

  @override
  List<Object?> get props => [
    id,
    storyId,
    mediaUrl,
    caption,
    drawingData,
    slideOrder,
    isViewed,
  ];
}

class StoryItemModel extends Equatable {
  final int id;
  final int authorUserId;
  final int? authorStartupId;
  final DateTime createdAt;
  final DateTime expiresAt;
  final int viewsCount;
  final int likesCount;
  final bool isLiked;
  final bool isViewed;
  final List<StorySlideModel> slides;

  const StoryItemModel({
    required this.id,
    required this.authorUserId,
    this.authorStartupId,
    required this.createdAt,
    required this.expiresAt,
    this.viewsCount = 0,
    this.likesCount = 0,
    this.isLiked = false,
    this.isViewed = false,
    this.slides = const [],
  });

  factory StoryItemModel.fromJson(Map<String, dynamic> json) {
    final rawSlides = json['slides'] as List<dynamic>? ?? [];
    return StoryItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      authorUserId:
          (json['authorUserId'] ?? json['author_user_id'] as num?)?.toInt() ??
          0,
      authorStartupId:
          (json['authorStartupId'] ?? json['author_startup_id'] as num?)
              ?.toInt(),
      createdAt: parseApiDateTime(
        json['createdAt'] ?? json['created_at'],
        fieldName: 'story.createdAt',
      ),
      expiresAt: parseApiDateTime(
        json['expiresAt'] ?? json['expires_at'],
        fieldName: 'story.expiresAt',
      ),
      viewsCount:
          (json['viewsCount'] ?? json['views_count'] as num?)?.toInt() ?? 0,
      likesCount:
          (json['likesCount'] ?? json['likes_count'] as num?)?.toInt() ?? 0,
      isLiked: (json['isLiked'] ?? json['is_liked']) as bool? ?? false,
      isViewed: (json['isViewed'] ?? json['is_viewed']) as bool? ?? false,
      slides: rawSlides
          .map((s) => StorySlideModel.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorUserId': authorUserId,
    'authorStartupId': authorStartupId,
    'createdAt': createdAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
    'viewsCount': viewsCount,
    'likesCount': likesCount,
    'isLiked': isLiked,
    'isViewed': isViewed,
    'slides': slides.map((s) => s.toJson()).toList(),
  };

  @override
  List<Object?> get props => [
    id,
    authorUserId,
    authorStartupId,
    createdAt,
    expiresAt,
    viewsCount,
    likesCount,
    isLiked,
    isViewed,
    slides,
  ];
}

class StoryTrayItemModel extends Equatable {
  final int authorUserId;
  final String authorName;
  final String? authorAvatarUrl;
  final String? authorFirmName;
  final String? authorInvestorType;
  final int? authorStartupId;
  final String? startupName;
  final String? startupLogoUrl;
  final bool hasUnviewed;
  final bool isYourStory;
  final DateTime latestStoryCreatedAt;
  final List<StoryItemModel> stories;

  const StoryTrayItemModel({
    required this.authorUserId,
    required this.authorName,
    this.authorAvatarUrl,
    this.authorFirmName,
    this.authorInvestorType,
    this.authorStartupId,
    this.startupName,
    this.startupLogoUrl,
    this.hasUnviewed = true,
    this.isYourStory = false,
    required this.latestStoryCreatedAt,
    this.stories = const [],
  });

  factory StoryTrayItemModel.fromJson(Map<String, dynamic> json) {
    final rawStories = json['stories'] as List<dynamic>? ?? [];
    return StoryTrayItemModel(
      authorUserId:
          (json['authorUserId'] ?? json['author_user_id'] as num?)?.toInt() ??
          0,
      authorName: (json['authorName'] ?? json['author_name'] ?? '') as String,
      authorAvatarUrl:
          json['authorAvatarUrl'] as String? ??
          json['author_avatar_url'] as String?,
      authorFirmName:
          json['authorFirmName'] as String? ??
          json['author_firm_name'] as String?,
      authorInvestorType:
          json['authorInvestorType'] as String? ??
          json['author_investor_type'] as String?,
      authorStartupId:
          (json['authorStartupId'] ?? json['author_startup_id'] as num?)
              ?.toInt(),
      startupName:
          json['startupName'] as String? ?? json['startup_name'] as String?,
      startupLogoUrl:
          json['startupLogoUrl'] as String? ??
          json['startup_logo_url'] as String?,
      hasUnviewed:
          (json['hasUnviewed'] ?? json['has_unviewed']) as bool? ?? true,
      isYourStory:
          (json['isYourStory'] ?? json['is_your_story']) as bool? ?? false,
      latestStoryCreatedAt: parseApiDateTime(
        json['latestStoryCreatedAt'] ?? json['latest_story_created_at'],
        fieldName: 'story latestStoryCreatedAt',
      ),
      stories: rawStories
          .map((s) => StoryItemModel.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'authorUserId': authorUserId,
    'authorName': authorName,
    'authorAvatarUrl': authorAvatarUrl,
    'authorFirmName': authorFirmName,
    'authorInvestorType': authorInvestorType,
    'authorStartupId': authorStartupId,
    'startupName': startupName,
    'startupLogoUrl': startupLogoUrl,
    'hasUnviewed': hasUnviewed,
    'isYourStory': isYourStory,
    'latestStoryCreatedAt': latestStoryCreatedAt.toIso8601String(),
    'stories': stories.map((s) => s.toJson()).toList(),
  };

  Story toEntity() {
    final allSlides = <String>[];
    final allSlideIds = <int>[];
    final allSlideSeen = <bool>[];
    final allCaptions = <String>[];
    final allStoryIds = <int>[];
    final allCreatedAts = <DateTime>[];
    final allViewsCounts = <int>[];
    int totalViews = 0;
    bool anyLiked = false;
    int primaryStoryId = 0;
    DateTime? resolvedLatestCreatedAt;

    for (final s in stories) {
      if (primaryStoryId == 0 && s.id != 0) {
        primaryStoryId = s.id;
      }
      totalViews += s.viewsCount;
      if (s.isLiked) anyLiked = true;

      if (resolvedLatestCreatedAt == null ||
          s.createdAt.isAfter(resolvedLatestCreatedAt)) {
        resolvedLatestCreatedAt = s.createdAt;
      }

      for (final slide in s.slides) {
        if (slide.mediaUrl.isNotEmpty) {
          allSlides.add(slide.mediaUrl);
          allSlideIds.add(slide.id);
          allSlideSeen.add(slide.isViewed);
          allCaptions.add(slide.caption ?? '');
          allStoryIds.add(s.id);
          allCreatedAts.add(s.createdAt);
          allViewsCounts.add(s.viewsCount);
        }
      }
    }

    final displayName = isYourStory
        ? 'Your Story'
        : (startupName != null && startupName!.isNotEmpty
              ? startupName!
              : (authorName.isNotEmpty ? authorName : 'Unknown'));

    final displayAvatar = startupLogoUrl != null && startupLogoUrl!.isNotEmpty
        ? startupLogoUrl!
        : (authorAvatarUrl ?? '');

    final primaryImage = allSlides.isNotEmpty ? allSlides.first : '';
    final primaryCaption = allCaptions.isNotEmpty ? allCaptions.first : '';

    return Story(
      id: primaryStoryId,
      authorUserId: authorUserId,
      name: displayName,
      avatarUrl: displayAvatar,
      storyImageUrl: primaryImage,
      caption: primaryCaption,
      createdAt: resolvedLatestCreatedAt ?? latestStoryCreatedAt,
      authorFirmName: authorFirmName,
      authorInvestorType: authorInvestorType,
      isUserStory: isYourStory,
      hasUnviewed: hasUnviewed,
      viewsCount: totalViews,
      slides: allSlides,
      slideIds: allSlideIds,
      slideSeen: allSlideSeen,
      slideCaptions: allCaptions,
      slideStoryIds: allStoryIds,
      slideCreatedAts: allCreatedAts,
      slideViewsCounts: allViewsCounts,
      isLiked: anyLiked,
    );
  }

  @override
  List<Object?> get props => [
    authorUserId,
    authorName,
    authorAvatarUrl,
    authorFirmName,
    authorInvestorType,
    authorStartupId,
    startupName,
    startupLogoUrl,
    hasUnviewed,
    isYourStory,
    latestStoryCreatedAt,
    stories,
  ];
}

class StoryViewerModel extends Equatable {
  final int userId;
  final String fullName;
  final String? professionalTitle;
  final String? avatarUrl;
  final String? authorFirmName;
  final String? authorInvestorType;
  final DateTime viewedAt;

  const StoryViewerModel({
    required this.userId,
    required this.fullName,
    this.professionalTitle,
    this.avatarUrl,
    this.authorFirmName,
    this.authorInvestorType,
    required this.viewedAt,
  });

  factory StoryViewerModel.fromJson(Map<String, dynamic> json) {
    return StoryViewerModel(
      userId: (json['userId'] ?? json['user_id'] as num?)?.toInt() ?? 0,
      fullName: (json['fullName'] ?? json['full_name'] ?? '') as String,
      professionalTitle:
          json['professionalTitle'] as String? ??
          json['professional_title'] as String?,
      avatarUrl: json['avatarUrl'] as String? ?? json['avatar_url'] as String?,
      authorFirmName:
          json['authorFirmName'] as String? ??
          json['author_firm_name'] as String?,
      authorInvestorType:
          json['authorInvestorType'] as String? ??
          json['author_investor_type'] as String?,
      viewedAt: parseApiDateTime(
        json['viewedAt'] ?? json['viewed_at'],
        fieldName: 'storyViewer.viewedAt',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'fullName': fullName,
    'professionalTitle': professionalTitle,
    'avatarUrl': avatarUrl,
    'authorFirmName': authorFirmName,
    'authorInvestorType': authorInvestorType,
    'viewedAt': viewedAt.toIso8601String(),
  };

  @override
  List<Object?> get props => [
    userId,
    fullName,
    professionalTitle,
    avatarUrl,
    authorFirmName,
    authorInvestorType,
    viewedAt,
  ];
}

class StorySlideSeenResult extends Equatable {
  final int slideId;
  final bool isViewed;
  final bool isStoryFullyViewed;

  const StorySlideSeenResult({
    required this.slideId,
    required this.isViewed,
    required this.isStoryFullyViewed,
  });

  factory StorySlideSeenResult.fromJson(Map<String, dynamic> json) {
    return StorySlideSeenResult(
      slideId: ((json['slideId'] ?? json['slide_id']) as num).toInt(),
      isViewed: (json['isViewed'] ?? json['is_viewed']) as bool? ?? false,
      isStoryFullyViewed:
          (json['isStoryFullyViewed'] ?? json['is_story_fully_viewed'])
              as bool? ??
          false,
    );
  }

  @override
  List<Object?> get props => [slideId, isViewed, isStoryFullyViewed];
}

class StorySlideUploadResult extends Equatable {
  final String mediaUrl;
  final int fileId;
  final String storagePath;
  final String mimeType;

  const StorySlideUploadResult({
    required this.mediaUrl,
    required this.fileId,
    required this.storagePath,
    required this.mimeType,
  });

  factory StorySlideUploadResult.fromJson(Map<String, dynamic> json) {
    return StorySlideUploadResult(
      mediaUrl: (json['mediaUrl'] ?? json['media_url'] ?? '') as String,
      fileId: (json['fileId'] ?? json['file_id'] as num?)?.toInt() ?? 0,
      storagePath:
          (json['storagePath'] ?? json['storage_path'] ?? '') as String,
      mimeType: (json['mimeType'] ?? json['mime_type'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'mediaUrl': mediaUrl,
    'fileId': fileId,
    'storagePath': storagePath,
    'mimeType': mimeType,
  };

  @override
  List<Object?> get props => [mediaUrl, fileId, storagePath, mimeType];
}

class StoryLikeResult extends Equatable {
  final bool isLiked;
  final int likesCount;

  const StoryLikeResult({required this.isLiked, required this.likesCount});

  factory StoryLikeResult.fromJson(Map<String, dynamic> json) {
    return StoryLikeResult(
      isLiked: (json['isLiked'] ?? json['is_liked']) as bool? ?? false,
      likesCount:
          (json['likesCount'] ?? json['likes_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'isLiked': isLiked,
    'likesCount': likesCount,
  };

  @override
  List<Object?> get props => [isLiked, likesCount];
}

class CreateStorySlideModel {
  final String mediaUrl;
  final String? caption;
  final String? drawingData;
  final int slideOrder;

  const CreateStorySlideModel({
    required this.mediaUrl,
    this.caption,
    this.drawingData,
    this.slideOrder = 0,
  });

  Map<String, dynamic> toJson() => {
    'mediaUrl': mediaUrl,
    if (caption != null) 'caption': caption,
    if (drawingData != null) 'drawingData': drawingData,
    'slideOrder': slideOrder,
  };
}
