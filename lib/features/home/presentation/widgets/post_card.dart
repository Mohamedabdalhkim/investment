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
import '../pages/edit_post_page.dart';
import 'poll_widget.dart';
import 'share_post_modal.dart';
import '../pages/post_detail_page.dart';
import '../../../startups/presentation/widgets/custom_startup_image.dart';
import '../profile_navigation.dart';

class PostCard extends StatelessWidget {
  final Post post;
  final VoidCallback onLike;
  final VoidCallback onBookmark;
  final Function(int optionId) onVote;
  final bool isVoting;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onBookmark,
    required this.onVote,
    this.isVoting = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Header
          _buildHeader(context),
          const SizedBox(height: 12),
          // Post Content
          _buildContent(context),
          // Media Image if present
          if (post.media.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildMedia(context),
          ],
          // Poll Widget if present
          if (post.poll != null) ...[
            PollWidget(poll: post.poll!, onVote: onVote, isVoting: isVoting),
          ],
          const SizedBox(height: 14),
          // Actions Bar
          _buildActionsBar(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Avatar with verified badge
        GestureDetector(
          onTap: () => openPostAuthorProfile(context, post),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ClipOval(
                child: CustomStartupImage(
                  imagePath: post.authorAvatar,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  placeholder: const CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.purpleLight,
                    child: Icon(Icons.person, color: AppColors.primaryPurple),
                  ),
                ),
              ),
              if (post.isVerified)
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryPurple,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: AppColors.white,
                      size: 11,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Author Name & Role
        Expanded(
          child: GestureDetector(
            onTap: () => openPostAuthorProfile(context, post),
            behavior: HitTestBehavior.opaque,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        post.authorName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildPostTypeBadge(post.postType),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${post.authorRole} · ${_formatTimeAgo(post.createdAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
        // Three dots menu
        IconButton(
          onPressed: () => _showPostOptions(context),
          icon: const Icon(Icons.more_horiz, color: AppColors.textMuted),
          splashRadius: 20,
        ),
      ],
    );
  }

  Widget _buildPostTypeBadge(PostType type) {
    Color bg;
    Color text;

    switch (type) {
      case PostType.funding:
        bg = AppColors.emeraldBg;
        text = AppColors.emeraldText;
        break;
      case PostType.insight:
      case PostType.founderStory:
        bg = AppColors.violetBg;
        text = AppColors.violetText;
        break;
      case PostType.opportunity:
        bg = AppColors.roseBg;
        text = AppColors.roseText;
        break;
      case PostType.poll:
        bg = AppColors.purpleLight;
        text = AppColors.primaryPurple;
        break;
      default:
        bg = AppColors.borderSubtle;
        text = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type.displayName,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: text,
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<FeedBloc>(),
              child: PostDetailPage(post: post),
            ),
          ),
        );
      },
      child: Text(
        post.content,
        style: const TextStyle(
          fontSize: 14.5,
          color: AppColors.ink,
          height: 1.5,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }

  Widget _buildMedia(BuildContext context) {
    final media = post.media.first;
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
        margin: const EdgeInsets.only(top: 10),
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
                      size: 26,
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
                    size: 20,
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
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildMediaFallback(),
      );
    } else {
      if (!kIsWeb) {
        final f = File(url);
        if (f.existsSync()) {
          imageWidget = Image.file(
            f,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildMediaFallback(),
          );
        } else {
          imageWidget = _buildMediaFallback();
        }
      } else {
        imageWidget = _buildMediaFallback();
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 260),
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.slateBlack,
          border: Border.all(color: AppColors.borderLight),
        ),
        child: imageWidget,
      ),
    );
  }

  Widget _buildMediaFallback() {
    return Container(
      height: 180,
      color: AppColors.slateNavy,
      child: const Center(
        child: Icon(Icons.bar_chart_rounded, color: Colors.white54, size: 48),
      ),
    );
  }

  Widget _buildActionsBar(BuildContext context) {
    return Row(
      children: [
        // Like Button
        InkWell(
          onTap: onLike,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Row(
              children: [
                Icon(
                  post.isLiked ? Icons.favorite : Icons.favorite_border_rounded,
                  color: post.isLiked ? AppColors.error : AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  '${post.likeCount}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: post.isLiked
                        ? AppColors.error
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 18),
        // Comment Button
        InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<FeedBloc>(),
                  child: PostDetailPage(post: post),
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Row(
              children: [
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppColors.textMuted,
                  size: 19,
                ),
                const SizedBox(width: 6),
                Text(
                  '${post.commentCount}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 18),
        // Share Button
        InkWell(
          onTap: () => _sharePost(context),
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Icon(
              Icons.share_outlined,
              color: AppColors.textMuted,
              size: 20,
            ),
          ),
        ),
        const Spacer(),
        // Bookmark Button
        InkWell(
          onTap: onBookmark,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
            child: Icon(
              post.isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: post.isBookmarked
                  ? AppColors.primaryPurple
                  : AppColors.textMuted,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  void _sharePost(BuildContext context) {
    SharePostModal.show(context, post);
  }

  void _showPostOptions(BuildContext context) {
    bool isAuthor = false;
    try {
      final authState = context.read<AuthBloc>().state;
      final authUser = authState.user;
      final currentUserId = authUser != null ? int.tryParse(authUser.id) : null;
      isAuthor = currentUserId != null && currentUserId == post.authorUserId;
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
                  if (onEdit != null) {
                    onEdit!();
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditPostPage(post: post),
                      ),
                    );
                  }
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
                  if (onDelete != null) {
                    onDelete!();
                  } else {
                    _showDeleteConfirmationDialog(context);
                  }
                },
              ),
            ],
            ListTile(
              leading: const Icon(Icons.bookmark_outline),
              title: Text(post.isBookmarked ? 'Remove Bookmark' : 'Save Post'),
              onTap: () {
                Navigator.pop(ctx);
                onBookmark();
              },
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Copy Post Link'),
              onTap: () {
                Navigator.pop(ctx);
                _sharePost(context);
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

  void _showDeleteConfirmationDialog(BuildContext context) {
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
              context.read<FeedBloc>().add(DeletePostEvent(postId: post.id));
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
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
}
