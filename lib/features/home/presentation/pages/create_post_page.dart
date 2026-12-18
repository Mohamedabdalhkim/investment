import '../../data/models/tag_model.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/post.dart';
import '../bloc/feed_bloc.dart';
import '../bloc/feed_event.dart';
import '../bloc/feed_state.dart';

class PostAttachment {
  final String path;
  final String name;
  final int sizeInBytes;
  final bool isImage;
  final bool isPdf;
  final Uint8List? bytes;

  PostAttachment({
    required this.path,
    required this.name,
    required this.sizeInBytes,
    required this.isImage,
    required this.isPdf,
    this.bytes,
  });

  String get formattedSize {
    if (sizeInBytes < 1024) return '$sizeInBytes B';
    if (sizeInBytes < 1024 * 1024) {
      return '${(sizeInBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeInBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _pollQuestionController = TextEditingController();
  final List<TextEditingController> _pollOptionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  PostType _selectedType = PostType.update;
  final List<String> _selectedTags = [];
  bool _isSubmitting = false;
  final List<PostAttachment> _attachedFiles = [];
  final List<String> _attachedMedia = [];

  List<TagModel> _availableTags = [];
  bool _isLoadingTags = true;
  String? _tagsError;

  @override
  void initState() {
    super.initState();
    _fetchTags();
  }

  Future<void> _fetchTags() async {
    setState(() {
      _isLoadingTags = true;
      _tagsError = null;
    });

    try {
      final repository = context.read<FeedBloc>().feedRepository;
      final tags = await repository.getTags();
      if (!mounted) return;
      setState(() {
        _availableTags = tags;
        _isLoadingTags = false;
        _tagsError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingTags = false;
        _tagsError = e.toString();
        _availableTags = [];
      });
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    _pollQuestionController.dispose();
    for (var c in _pollOptionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _attachedFiles.add(
            PostAttachment(
              path: image.path,
              name: image.name,
              sizeInBytes: bytes.length,
              isImage: true,
              isPdf: false,
              bytes: bytes,
            ),
          );
        });
      }
    } catch (_) {
      _pickFilesFallback(FileType.image);
    }
  }

  Future<void> _pickPdf() async {
    try {
      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (files.isNotEmpty) {
        final f = files.first;
        final ext = f.extension?.toLowerCase() ??
            (f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '');
        if (ext != 'pdf') {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Only PDF documents (.pdf) are supported.'),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        final bytes = await f.readAsBytes();
        final len = await f.length() ?? bytes.length;

        const maxPdfSize = 25 * 1024 * 1024; // 25 MB
        if (len > maxPdfSize) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PDF file size must not exceed 25 MB.'),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        setState(() {
          _attachedFiles.add(
            PostAttachment(
              path: f.path ?? f.name,
              name: f.name,
              sizeInBytes: len,
              isImage: false,
              isPdf: true,
              bytes: bytes,
            ),
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick PDF: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _pickAnyFile() async {
    try {
      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: FileType.any,
      );
      if (files.isNotEmpty) {
        final f = files.first;
        final ext = f.extension?.toLowerCase() ?? '';
        final isImg = ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext);
        final isPdf = ext == 'pdf';
        final bytes = await f.readAsBytes();
        final len = await f.length() ?? bytes.length;
        setState(() {
          _attachedFiles.add(
            PostAttachment(
              path: f.path ?? f.name,
              name: f.name,
              sizeInBytes: len,
              isImage: isImg,
              isPdf: isPdf,
              bytes: bytes,
            ),
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick file: $e')),
      );
    }
  }

  Future<void> _pickFilesFallback(FileType type) async {
    try {
      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: type,
      );
      if (files.isNotEmpty) {
        final f = files.first;
        final ext = f.extension?.toLowerCase() ?? '';
        final isImg = ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext);
        final isPdf = ext == 'pdf';
        final bytes = await f.readAsBytes();
        final len = await f.length() ?? bytes.length;
        setState(() {
          _attachedFiles.add(
            PostAttachment(
              path: f.path ?? f.name,
              name: f.name,
              sizeInBytes: len,
              isImage: isImg,
              isPdf: isPdf,
              bytes: bytes,
            ),
          );
        });
      }
    } catch (_) {}
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.borderSlate,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const Text(
                  'Add Attachment to Post',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.purpleLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.image_rounded,
                        color: AppColors.primaryPurple),
                  ),
                  title: const Text('Photo / Image',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('JPG, PNG, WebP from gallery or files',
                      style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage();
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.picture_as_pdf_rounded,
                        color: AppColors.error),
                  ),
                  title: const Text('PDF Document',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Pitch deck, financial model, reports',
                      style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickPdf();
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.attach_file_rounded,
                        color: AppColors.success),
                  ),
                  title: const Text('Any Device File',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Documents, spreadsheets, zip archives',
                      style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAnyFile();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _submitPost() {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter post content')),
      );
      return;
    }

    String? pollQuestion;
    List<String>? pollOptions;

    if (_selectedType == PostType.poll) {
      pollQuestion = _pollQuestionController.text.trim();
      if (pollQuestion.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a poll question')),
        );
        return;
      }
      if (pollQuestion.length > 300) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Poll questions can be at most 300 characters')),
        );
        return;
      }
      pollOptions = _pollOptionControllers
          .map((c) => c.text.trim())
          .toList();

      if (pollOptions.length < 2 || pollOptions.length > 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Polls require 2 to 6 options')),
        );
        return;
      }
      if (pollOptions.any((option) => option.isEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fill in or remove every poll option')),
        );
        return;
      }
      if (pollOptions.any((option) => option.length > 200)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Poll options can be at most 200 characters')),
        );
        return;
      }
    }

    final mediaUrls = <String>[];
    final mediaBytes = <Uint8List>[];
    final mediaNames = <String>[];

    for (final att in _attachedFiles) {
      if (att.bytes != null && att.bytes!.isNotEmpty) {
        mediaBytes.add(att.bytes!);
        mediaNames.add(att.name);
      } else if (att.path.isNotEmpty) {
        mediaUrls.add(att.path);
        mediaNames.add(att.name);
      }
    }

    if (_attachedFiles.isEmpty && _attachedMedia.isNotEmpty) {
      mediaUrls.addAll(_attachedMedia);
    }

    setState(() {
      _isSubmitting = true;
    });

    context.read<FeedBloc>().add(
          CreatePostEvent(
            content: content,
            postType: _selectedType,
            tags: _selectedTags,
            mediaUrls: mediaUrls,
            mediaBytes: mediaBytes.isNotEmpty ? mediaBytes : null,
            mediaNames: mediaNames.isNotEmpty ? mediaNames : null,
            pollQuestion: pollQuestion,
            pollOptions: pollOptions,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<FeedBloc, FeedState>(
      listenWhen: (previous, current) => _isSubmitting,
      listener: (context, state) {
        if (state is FeedLoadedState && !state.isCreatingPost) {
          setState(() {
            _isSubmitting = false;
          });
          if (state.actionFeedbackMessage == 'Post published successfully!') {
            Navigator.pop(context);
          } else if (state.actionFeedbackMessage != null &&
              state.actionFeedbackMessage!.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.actionFeedbackMessage!),
                backgroundColor: AppColors.error,
              ),
            );
          }
        } else if (state is FeedErrorState) {
          setState(() {
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          title: const Text(
            'Create Post',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.close, color: AppColors.ink),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            BlocBuilder<FeedBloc, FeedState>(
              builder: (context, state) {
                final isCreating =
                    (state is FeedLoadedState && state.isCreatingPost) ||
                        _isSubmitting;
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: ElevatedButton(
                    onPressed: isCreating ? null : _submitPost,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: isCreating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Text(
                            'Publish',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                  ),
                );
              },
            ),
          ],
        ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Author info row
            Row(
              children: [
                ClipOval(
                  child: Image.network(
                    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You (Founder)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Founder @ Fikraty Startup',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Select Post Type row
            const Text(
              'Select Post Category:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTypeChip(PostType.update, 'Update', Icons.edit_note),
                  _buildTypeChip(
                      PostType.funding, 'Funding', Icons.monetization_on_outlined),
                  _buildTypeChip(
                      PostType.insight, 'Insight', Icons.lightbulb_outline),
                  _buildTypeChip(
                      PostType.opportunity, 'Opportunity', Icons.handshake_outlined),
                  _buildTypeChip(
                      PostType.poll, 'Poll', Icons.poll_outlined),
                  _buildTypeChip(
                      PostType.milestone, 'Milestone', Icons.flag_outlined),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Content TextField
            TextField(
              controller: _contentController,
              maxLines: 6,
              style: const TextStyle(fontSize: 15, height: 1.5),
              decoration: const InputDecoration(
                hintText:
                    'Share your startup wins, metrics, pitch decks, questions or new rounds...',
                hintStyle: TextStyle(color: AppColors.textMuted),
                border: InputBorder.none,
              ),
            ),
            // Poll Fields (if poll selected)
            if (_selectedType == PostType.poll) ...[
              const Divider(color: AppColors.borderLight),
              const SizedBox(height: 10),
              const Text(
                'Poll Question & Options',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryPurple,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _pollQuestionController,
                maxLength: 300,
                decoration: InputDecoration(
                  hintText: 'Ask a question...',
                  filled: true,
                  fillColor: AppColors.grayBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.borderLight),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ..._pollOptionControllers.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    key: ObjectKey(entry.value),
                    controller: entry.value,
                    maxLength: 200,
                    decoration: InputDecoration(
                      hintText: 'Option ${entry.key + 1}',
                      filled: true,
                      fillColor: AppColors.grayBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      suffixIcon: _pollOptionControllers.length > 2
                          ? IconButton(
                              onPressed: () {
                                final controller = entry.value;
                                setState(() {
                                  _pollOptionControllers.remove(controller);
                                });
                                controller.dispose();
                              },
                              icon: const Icon(Icons.close),
                              tooltip: 'Remove option',
                            )
                          : null,
                    ),
                  ),
                );
              }),
              if (_pollOptionControllers.length < 6)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _pollOptionControllers.add(TextEditingController());
                    });
                  },
                  icon: const Icon(Icons.add, color: AppColors.primaryPurple),
                  label: const Text('Add Option'),
                ),
            ],

            // Attached Files Previews (Images, PDFs, Documents)
            if (_attachedFiles.isNotEmpty) ...[
              const SizedBox(height: 12),
              Column(
                children: _attachedFiles.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final att = entry.value;
                  return _buildAttachmentPreview(att, idx);
                }).toList(),
              ),
            ],

            if (_attachedMedia.isNotEmpty && _attachedFiles.isEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _attachedMedia.first,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],

            const SizedBox(height: 16),
            const Divider(color: AppColors.borderLight),
            // Tags selector
            const Text(
              'Add Tags:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            if (_isLoadingTags)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Loading approved tags...',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else if (_tagsError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Failed to load tags: $_tagsError',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _fetchTags,
                      icon: const Icon(Icons.refresh, size: 16, color: AppColors.primaryPurple),
                      label: const Text('Retry', style: TextStyle(fontSize: 12, color: AppColors.primaryPurple)),
                    ),
                  ],
                ),
              )
            else if (_availableTags.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No tags available.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableTags.map((tag) {
                  final isSelected = _selectedTags.contains(tag.normalizedName);
                  return FilterChip(
                    label: Text(tag.displayName),
                    selected: isSelected,
                    selectedColor: AppColors.purpleLight,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primaryPurple
                          : AppColors.textSecondary,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedTags.add(tag.normalizedName);
                        } else {
                          _selectedTags.remove(tag.normalizedName);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            const SizedBox(height: 24),

            // Bottom Action buttons (Photo, PDF, Attachment, Poll)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.grayBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Row(
                children: [
                  const Text(
                    'Attach:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Image
                  IconButton(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image_outlined,
                        color: AppColors.primaryPurple),
                    tooltip: 'Attach Image / Photo',
                  ),
                  // PDF Document
                  IconButton(
                    onPressed: _pickPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined,
                        color: AppColors.error),
                    tooltip: 'Attach PDF Document',
                  ),
                  // Any File
                  IconButton(
                    onPressed: _showAttachmentOptions,
                    icon: const Icon(Icons.attach_file_rounded,
                        color: AppColors.ink),
                    tooltip: 'Attach Any File',
                  ),
                  const Spacer(),
                  // Add Poll
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _selectedType = PostType.poll;
                      });
                    },
                    icon: const Icon(Icons.poll_outlined,
                        color: AppColors.primaryPurple),
                    tooltip: 'Add Poll',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildAttachmentPreview(PostAttachment att, int index) {
    if (att.isImage) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: att.bytes != null
                  ? Image.memory(
                      att.bytes!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : (!kIsWeb && File(att.path).existsSync()
                      ? Image.file(
                          File(att.path),
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          height: 120,
                          color: AppColors.borderSubtle,
                          child: const Center(
                            child: Icon(Icons.image,
                                size: 40, color: AppColors.textMuted),
                          ),
                        )),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _attachedFiles.removeAt(index);
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 18),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // PDF or Other Document
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.grayBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: att.isPdf
                  ? AppColors.error.withValues(alpha: 0.12)
                  : AppColors.primaryPurple.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              att.isPdf
                  ? Icons.picture_as_pdf_rounded
                  : Icons.insert_drive_file_rounded,
              color: att.isPdf ? AppColors.error : AppColors.primaryPurple,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  att.name,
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
                  '${att.formattedSize} · ${att.isPdf ? 'PDF Document' : 'Attachment File'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: AppColors.textMuted, size: 20),
            onPressed: () {
              setState(() {
                _attachedFiles.removeAt(index);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(PostType type, String label, IconData icon) {
    final isSelected = _selectedType == type;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar: Icon(
          icon,
          size: 16,
          color: isSelected ? AppColors.white : AppColors.primaryPurple,
        ),
        label: Text(label),
        selected: isSelected,
        selectedColor: AppColors.primaryPurple,
        labelStyle: TextStyle(
          color: isSelected ? AppColors.white : AppColors.ink,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        onSelected: (val) {
          if (val) {
            setState(() {
              _selectedType = type;
            });
          }
        },
      ),
    );
  }
}
