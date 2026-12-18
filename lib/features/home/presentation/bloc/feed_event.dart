import 'dart:async';
import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import '../../domain/entities/feed_mode.dart';
import '../../domain/entities/post.dart';

abstract class FeedEvent extends Equatable {
  const FeedEvent();

  @override
  List<Object?> get props => [];
}

class LoadFeedEvent extends FeedEvent {
  final FeedMode? mode;
  final String? selectedTag;
  final bool isRefresh;
  final int pageNumber;

  const LoadFeedEvent({
    this.mode,
    this.selectedTag,
    this.isRefresh = false,
    this.pageNumber = 1,
  });

  @override
  List<Object?> get props => [mode, selectedTag, isRefresh, pageNumber];
}

class SwitchFeedModeEvent extends FeedEvent {
  final FeedMode mode;

  const SwitchFeedModeEvent(this.mode);

  @override
  List<Object?> get props => [mode];
}

class ResetFeedEvent extends FeedEvent {
  const ResetFeedEvent();
}

class SelectTagEvent extends FeedEvent {
  final String tag;

  const SelectTagEvent(this.tag);

  @override
  List<Object?> get props => [tag];
}

class ToggleLikeEvent extends FeedEvent {
  final int postId;

  const ToggleLikeEvent(this.postId);

  @override
  List<Object?> get props => [postId];
}

class ToggleBookmarkEvent extends FeedEvent {
  final int postId;

  const ToggleBookmarkEvent(this.postId);

  @override
  List<Object?> get props => [postId];
}

class VotePollEvent extends FeedEvent {
  final int postId;
  final int pollOptionId;

  const VotePollEvent({required this.postId, required this.pollOptionId});

  @override
  List<Object?> get props => [postId, pollOptionId];
}

class CreatePostEvent extends FeedEvent {
  final String content;
  final PostType postType;
  final List<String> tags;
  final List<String> mediaUrls;
  final List<Uint8List>? mediaBytes;
  final List<String>? mediaNames;
  final String? pollQuestion;
  final List<String>? pollOptions;

  const CreatePostEvent({
    required this.content,
    required this.postType,
    this.tags = const [],
    this.mediaUrls = const [],
    this.mediaBytes,
    this.mediaNames,
    this.pollQuestion,
    this.pollOptions,
  });

  @override
  List<Object?> get props => [
        content,
        postType,
        tags,
        mediaUrls,
        mediaBytes,
        mediaNames,
        pollQuestion,
        pollOptions,
      ];
}

class UpdatePostEvent extends FeedEvent {
  final int postId;
  final String content;
  final Completer<Post>? completer;

  const UpdatePostEvent({
    required this.postId,
    required this.content,
    this.completer,
  });

  @override
  List<Object?> get props => [postId, content];
}

class DeletePostEvent extends FeedEvent {
  final int postId;
  final Completer<void>? completer;

  const DeletePostEvent({
    required this.postId,
    this.completer,
  });

  @override
  List<Object?> get props => [postId];
}

class LoadCommentsEvent extends FeedEvent {
  final int postId;
  final int pageNumber;
  final int pageSize;

  const LoadCommentsEvent({
    required this.postId,
    this.pageNumber = 1,
    this.pageSize = 10,
  });

  @override
  List<Object?> get props => [postId, pageNumber, pageSize];
}

class AddCommentEvent extends FeedEvent {
  final int postId;
  final String content;
  final int? parentCommentId;

  const AddCommentEvent({
    required this.postId,
    required this.content,
    this.parentCommentId,
  });

  @override
  List<Object?> get props => [postId, content, parentCommentId];
}

class ToggleCommentLikeEvent extends FeedEvent {
  final int postId;
  final int commentId;

  const ToggleCommentLikeEvent({required this.postId, required this.commentId});

  @override
  List<Object?> get props => [postId, commentId];
}

class AddStoryEvent extends FeedEvent {
  final String caption;
  final String imageUrl;
  final Uint8List? imageBytes;
  final String? fileName;
  final int? startupId;
  final Completer<Story>? completer;

  const AddStoryEvent({
    required this.caption,
    required this.imageUrl,
    this.imageBytes,
    this.fileName,
    this.startupId,
    this.completer,
  });

  @override
  List<Object?> get props => [caption, imageUrl, imageBytes, fileName, startupId];
}

class MarkStoryAsViewedEvent extends FeedEvent {
  final int storyId;

  const MarkStoryAsViewedEvent(this.storyId);

  @override
  List<Object?> get props => [storyId];
}

class MarkStorySlideSeenEvent extends FeedEvent {
  final int slideId;

  const MarkStorySlideSeenEvent(this.slideId);

  @override
  List<Object?> get props => [slideId];
}

class ToggleStoryLikeEvent extends FeedEvent {
  final int storyId;

  const ToggleStoryLikeEvent(this.storyId);

  @override
  List<Object?> get props => [storyId];
}

class DeleteStoryEvent extends FeedEvent {
  final int storyId;

  const DeleteStoryEvent(this.storyId);

  @override
  List<Object?> get props => [storyId];
}

class LoadStoryViewersEvent extends FeedEvent {
  final int storyId;

  const LoadStoryViewersEvent(this.storyId);

  @override
  List<Object?> get props => [storyId];
}

/// Dispatched to update the content of an existing comment or reply.
class UpdateCommentEvent extends FeedEvent {
  final int postId;
  final int commentId;
  final String content;
  final int? parentCommentId;
  final Completer<void>? completer;

  const UpdateCommentEvent({
    required this.postId,
    required this.commentId,
    required this.content,
    this.parentCommentId,
    this.completer,
  });

  @override
  List<Object?> get props => [postId, commentId, content, parentCommentId];
}

/// Dispatched to delete a comment or reply.
class DeleteCommentEvent extends FeedEvent {
  final int postId;
  final int commentId;
  final int? parentCommentId;
  final Completer<void>? completer;

  const DeleteCommentEvent({
    required this.postId,
    required this.commentId,
    this.parentCommentId,
    this.completer,
  });

  @override
  List<Object?> get props => [postId, commentId, parentCommentId];
}
