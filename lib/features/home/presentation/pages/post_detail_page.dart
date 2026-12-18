import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/date_time_utils.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/post.dart';
import '../bloc/feed_bloc.dart';
import '../bloc/feed_event.dart';
import '../bloc/feed_state.dart';
import '../widgets/share_post_modal.dart';
import 'edit_post_page.dart';
import '../profile_navigation.dart';

class PostDetailPage extends StatefulWidget {
  final Post post;

  const PostDetailPage({super.key, required this.post});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int? _replyToCommentId;
  String? _replyToAuthorName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FeedBloc>().add(LoadCommentsEvent(postId: widget.post.id));
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    context.read<FeedBloc>().add(
      AddCommentEvent(
        postId: widget.post.id,
        content: text,
        parentCommentId: _replyToCommentId,
      ),
    );

    _commentController.clear();
    setState(() {
      _replyToCommentId = null;
      _replyToAuthorName = null;
    });
    FocusScope.of(context).unfocus();

    // Smooth scroll down to new comment
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FeedBloc, FeedState>(
      builder: (context, state) {
        // Find latest post state from BLoC if available
        Post currentPost = widget.post;
        if (state is FeedLoadedState) {
          final found = state.posts.where((p) => p.id == widget.post.id);
          if (found.isNotEmpty) {
            currentPost = found.first;
          }
        }

        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            backgroundColor: AppColors.white,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.borderSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: AppColors.ink,
                    size: 20,
                  ),
                ),
              ),
            ),
            title: const Text(
              'Post',
              style: TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            centerTitle: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.more_horiz, color: AppColors.ink),
                onPressed: () => _showPostOptions(context, currentPost),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () =>
                            openPostAuthorProfile(context, currentPost),
                        behavior: HitTestBehavior.opaque,
                        child: Row(
                          children: [
                            ClipOval(
                              child: Image.network(
                                currentPost.authorAvatar,
                                width: 46,
                                height: 46,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const CircleAvatar(
                                  radius: 23,
                                  backgroundColor: AppColors.purpleLight,
                                  child: Icon(
                                    Icons.person,
                                    color: AppColors.primaryPurple,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          currentPost.authorName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: AppColors.ink,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          color: AppColors.success,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    currentPost.authorRole,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    _formatTimeAgo(currentPost.createdAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Post Content
                      Text(
                        currentPost.content,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: AppColors.ink,
                        ),
                      ),
                      if (currentPost.media.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildDetailMedia(currentPost.media.first),
                      ],
                      const SizedBox(height: 16),
                      // Actions Bar
                      Row(
                        children: [
                          InkWell(
                            onTap: () {
                              context.read<FeedBloc>().add(
                                ToggleLikeEvent(currentPost.id),
                              );
                            },
                            child: Row(
                              children: [
                                Icon(
                                  currentPost.isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: currentPost.isLiked
                                      ? AppColors.error
                                      : AppColors.textMuted,
                                  size: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${currentPost.likeCount}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: currentPost.isLiked
                                        ? AppColors.error
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          InkWell(
                            onTap: () {
                              // Scroll to the comment input section when comment icon tapped
                              if (_scrollController.hasClients) {
                                _scrollController.animateTo(
                                  _scrollController.position.maxScrollExtent,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOut,
                                );
                              }
                            },
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: AppColors.textMuted,
                                  size: 19,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${currentPost.commentCount}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          InkWell(
                            onTap: () =>
                                SharePostModal.show(context, currentPost),
                            borderRadius: BorderRadius.circular(8),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 6,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.share_outlined,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Share',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {
                              context.read<FeedBloc>().add(
                                ToggleBookmarkEvent(currentPost.id),
                              );
                            },
                            icon: Icon(
                              currentPost.isBookmarked
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              color: currentPost.isBookmarked
                                  ? AppColors.primaryPurple
                                  : AppColors.textMuted,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: AppColors.borderSubtle, height: 28),
                      // Comments Header
                      Text(
                        '${currentPost.commentCount} Comments',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Comments List with loading, error/retry, and empty states
                      Builder(
                        builder: (context) {
                          final isLoadingComments =
                              state is FeedLoadedState &&
                              state.loadingCommentsPostIds[currentPost.id] ==
                                  true;
                          final commentsError = state is FeedLoadedState
                              ? state.commentsErrors[currentPost.id]
                              : null;

                          if (isLoadingComments &&
                              currentPost.comments.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }

                          if (commentsError != null &&
                              currentPost.comments.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Column(
                                  children: [
                                    Text(
                                      commentsError,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        context.read<FeedBloc>().add(
                                          LoadCommentsEvent(
                                            postId: currentPost.id,
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.refresh, size: 16),
                                      label: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          if (currentPost.comments.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Text(
                                  'No comments yet. Be the first to share your thoughts!',
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                              ),
                            );
                          }

                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: currentPost.comments.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                              final comment = currentPost.comments[index];
                              return _buildCommentItem(
                                context,
                                currentPost.id,
                                comment,
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              // Sticky Comment Input Bar matching Figma Image 3
              _buildCommentInputBar(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommentItem(BuildContext context, int postId, Comment comment) {
    // Determine if the current user owns this comment (UI-only guard).
    int? currentUserId;
    try {
      final authState = context.read<AuthBloc>().state;
      currentUserId = authState.user != null
          ? int.tryParse(authState.user!.id)
          : null;
    } catch (_) {}
    final isOwner =
        currentUserId != null && currentUserId == comment.authorUserId;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipOval(
          child: Image.network(
            comment.authorAvatar,
            width: 38,
            height: 38,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.purpleLight,
              child: Icon(
                Icons.person,
                color: AppColors.primaryPurple,
                size: 20,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.grayBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              text: comment.authorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppColors.ink,
                              ),
                              children: [
                                const TextSpan(text: ' '),
                                TextSpan(
                                  text: comment.authorRole,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.normal,
                                    fontSize: 12,
                                    color: AppColors.primaryPurple,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (isOwner)
                          GestureDetector(
                            onTap: () =>
                                _showCommentOptions(context, postId, comment),
                            child: const Padding(
                              padding: EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.more_horiz,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      comment.content,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.ink,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              // Actions row: time ago · Likes count · Reply
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Text(
                      _formatTimeAgo(comment.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        context.read<FeedBloc>().add(
                          ToggleCommentLikeEvent(
                            postId: postId,
                            commentId: comment.id,
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          Icon(
                            comment.isLiked
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 13,
                            color: comment.isLiked
                                ? AppColors.error
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${comment.likeCount} Likes',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: comment.isLiked
                                  ? AppColors.error
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _replyToCommentId = comment.id;
                          _replyToAuthorName = comment.authorName;
                          _commentController.text = '@${comment.authorName} ';
                        });
                      },
                      child: const Text(
                        'Reply',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (comment.replies.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    children: comment.replies
                        .map(
                          (reply) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _buildCommentItem(context, postId, reply),
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showCommentOptions(BuildContext context, int postId, Comment comment) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: AppColors.ink),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(ctx);
                _showEditCommentDialog(context, postId, comment);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: const Text(
                'Delete',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showDeleteCommentDialog(context, postId, comment);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showEditCommentDialog(
    BuildContext context,
    int postId,
    Comment comment,
  ) {
    final editController = TextEditingController(text: comment.content);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Edit Comment'),
          content: TextField(
            controller: editController,
            autofocus: true,
            maxLines: 5,
            minLines: 2,
            decoration: const InputDecoration(
              hintText: 'Edit your comment...',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final newContent = editController.text.trim();
                      if (newContent.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Comment cannot be empty.'),
                          ),
                        );
                        return;
                      }
                      if (newContent == comment.content) {
                        Navigator.pop(dialogCtx);
                        return;
                      }
                      setDialogState(() => isSaving = true);
                      final completer = Completer<void>();
                      context.read<FeedBloc>().add(
                        UpdateCommentEvent(
                          postId: postId,
                          commentId: comment.id,
                          content: newContent,
                          parentCommentId: comment.parentCommentId,
                          completer: completer,
                        ),
                      );
                      try {
                        await completer.future;
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                      } catch (e) {
                        if (dialogCtx.mounted) {
                          setDialogState(() => isSaving = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to update comment: $e'),
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteCommentDialog(
    BuildContext context,
    int postId,
    Comment comment,
  ) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Comment?'),
        content: const Text(
          'Are you sure you want to delete this comment? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              context.read<FeedBloc>().add(
                DeleteCommentEvent(
                  postId: postId,
                  commentId: comment.id,
                  parentCommentId: comment.parentCommentId,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInputBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.borderLight, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_replyToCommentId != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Text(
                      'Replying to @$_replyToAuthorName',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _replyToCommentId = null;
                          _replyToAuthorName = null;
                          _commentController.clear();
                        });
                      },
                      child: const Icon(
                        Icons.close,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                ClipOval(
                  child: Image.network(
                    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.purpleLight,
                      child: Icon(Icons.person, color: AppColors.primaryPurple),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.borderSubtle,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: 'Add a comment...',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13.5,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                      onSubmitted: (_) => _sendComment(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _sendComment,
                  icon: const Icon(
                    Icons.send_rounded,
                    color: AppColors.primaryPurple,
                    size: 22,
                  ),
                  tooltip: 'Send',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailMedia(PostMedia media) {
    final url = media.url;
    final isPdf =
        media.mediaType == MediaType.businessDocument ||
        media.mediaType == MediaType.pitchDeck ||
        url.toLowerCase().endsWith('.pdf') ||
        url.toLowerCase().contains('.pdf');
    final isDoc =
        url.toLowerCase().endsWith('.doc') ||
        url.toLowerCase().endsWith('.docx') ||
        url.toLowerCase().endsWith('.xls') ||
        url.toLowerCase().endsWith('.xlsx') ||
        url.toLowerCase().endsWith('.txt');

    if (isPdf || isDoc) {
      final String displayName;
      if (media.fileName != null && media.fileName!.isNotEmpty) {
        displayName = media.fileName!;
      } else {
        final lastSegment = url.split('/').last.split('\\').last;
        displayName = lastSegment.contains('.')
            ? lastSegment
            : (isPdf ? 'Document.pdf' : 'Document');
      }

      return Container(
        decoration: BoxDecoration(
          color: AppColors.grayBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openDocument(context, url, displayName),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isPdf
                          ? AppColors.error.withValues(alpha: 0.1)
                          : AppColors.primaryPurple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isPdf
                          ? Icons.picture_as_pdf_rounded
                          : Icons.insert_drive_file_rounded,
                      color: isPdf ? AppColors.error : AppColors.primaryPurple,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isPdf
                              ? 'PDF Document · Tap to open'
                              : 'Document File · Tap to open',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.open_in_new_rounded,
                    color: AppColors.primaryPurple,
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget imageWidget;
    if (url.startsWith('http') || url.startsWith('blob:')) {
      imageWidget = Image.network(
        url,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          height: 180,
          color: AppColors.slateNavy,
          child: const Center(
            child: Icon(Icons.image, color: Colors.white54, size: 48),
          ),
        ),
      );
    } else {
      if (!kIsWeb) {
        final f = File(url);
        if (f.existsSync()) {
          imageWidget = Image.file(
            f,
            width: double.infinity,
            fit: BoxFit.cover,
          );
        } else {
          imageWidget = Container(
            height: 180,
            color: AppColors.slateNavy,
            child: const Center(
              child: Icon(Icons.image, color: Colors.white54, size: 48),
            ),
          );
        }
      } else {
        imageWidget = Container(
          height: 180,
          color: AppColors.slateNavy,
          child: const Center(
            child: Icon(Icons.image, color: Colors.white54, size: 48),
          ),
        );
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: imageWidget,
    );
  }

  Future<void> _openDocument(
    BuildContext context,
    String rawUrl,
    String title,
  ) async {
    try {
      final Uri uri;
      if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
        uri = Uri.parse(rawUrl);
      } else {
        uri = Uri.file(rawUrl);
      }

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    } catch (_) {}

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Opening document: $title'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    return formatRelativeTime(dateTime);
  }

  void _showPostOptions(BuildContext context, Post currentPost) {
    bool isAuthor = false;
    try {
      final authState = context.read<AuthBloc>().state;
      final authUser = authState.user;
      final currentUserId = authUser != null ? int.tryParse(authUser.id) : null;
      isAuthor =
          currentUserId != null && currentUserId == currentPost.authorUserId;
    } catch (_) {
      isAuthor = false;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            if (isAuthor) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: AppColors.ink),
                title: const Text('Edit Post'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditPostPage(post: currentPost),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Delete Post',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showDeleteConfirmationDialog(context, currentPost);
                },
              ),
            ],
            ListTile(
              leading: const Icon(Icons.bookmark_outline),
              title: Text(
                currentPost.isBookmarked ? 'Remove Bookmark' : 'Save Post',
              ),
              onTap: () {
                Navigator.pop(ctx);
                context.read<FeedBloc>().add(
                  ToggleBookmarkEvent(currentPost.id),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Copy Post Link'),
              onTap: () {
                Navigator.pop(ctx);
                SharePostModal.show(context, currentPost);
              },
            ),
            if (!isAuthor)
              ListTile(
                leading: const Icon(
                  Icons.report_problem_outlined,
                  color: Colors.red,
                ),
                title: const Text(
                  'Report Post',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Report submitted for review.'),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, Post currentPost) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete Post?'),
        content: const Text(
          'Are you sure you want to delete this post? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              context.read<FeedBloc>().add(
                DeletePostEvent(postId: currentPost.id),
              );
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
