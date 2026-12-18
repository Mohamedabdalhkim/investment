import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/post.dart';
import '../bloc/feed_bloc.dart';
import '../bloc/feed_event.dart';
import '../../../startups/presentation/widgets/custom_startup_image.dart';

class EditPostPage extends StatefulWidget {
  final Post post;

  const EditPostPage({super.key, required this.post});

  @override
  State<EditPostPage> createState() => _EditPostPageState();
}

class _EditPostPageState extends State<EditPostPage> {
  late final TextEditingController _contentController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController(text: widget.post.content);
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    final text = _contentController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Post content cannot be empty.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (text.length > 4000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Post content must not exceed 4,000 characters.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (text == widget.post.content) {
      // Nothing changed
      Navigator.pop(context);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final completer = Completer<Post>();
    context.read<FeedBloc>().add(
          UpdatePostEvent(
            postId: widget.post.id,
            content: text,
            completer: completer,
          ),
        );

    try {
      await completer.future;
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update post: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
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
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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

  @override
  Widget build(BuildContext context) {
    final post = widget.post;

    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: AppColors.ink),
            onPressed: _isSaving ? null : () => Navigator.pop(context),
          ),
          title: const Text(
            'Edit Post',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  disabledBackgroundColor: AppColors.primaryPurple.withValues(alpha: 0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Text(
                        'Save',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Author row
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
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
                  const SizedBox(width: 12),
                  Expanded(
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
                          post.authorRole,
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
                ],
              ),
              const SizedBox(height: 16),
              // Content Text Field
              TextField(
                controller: _contentController,
                maxLines: null,
                minLines: 5,
                autofocus: true,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: AppColors.ink,
                ),
                decoration: InputDecoration(
                  hintText: 'What do you want to share?',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.borderSubtle),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primaryPurple, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              // Tags if present
              if (post.tags.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: post.tags.map((tag) {
                    final displayTag = tag.startsWith('#') ? tag : '#$tag';
                    return Chip(
                      label: Text(
                        displayTag,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryPurple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: AppColors.purpleLight,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    );
                  }).toList(),
                ),
              ],
              // Existing media read-only preview
              if (post.media.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Attached Media',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: post.media.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final item = post.media[idx];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CustomStartupImage(
                          imagePath: item.url,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          placeholder: Container(
                            width: 100,
                            height: 100,
                            color: AppColors.grayBg,
                            child: const Icon(Icons.image, color: AppColors.textMuted),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              // Existing poll read-only indicator
              if (post.poll != null) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.grayBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.poll_outlined, size: 18, color: AppColors.primaryPurple),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              post.poll!.question,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...post.poll!.options.map(
                        (opt) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '• ${opt.optionText}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
