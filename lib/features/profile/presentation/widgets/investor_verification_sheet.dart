import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/network_exceptions.dart';
import '../../../../core/services/dependency_injection.dart';
import '../../../../core/session/session_manager.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../admin/data/datasources/admin_remote_data_source.dart';
import '../../../admin/data/repositories/admin_repository_impl.dart';
import '../../../admin/domain/entities/admin.dart';
import '../../../admin/domain/repositories/admin_repository.dart';

class InvestorVerificationSheet extends StatefulWidget {
  const InvestorVerificationSheet({
    super.key,
    this.repository,
    this.onVerificationUpdated,
    this.title,
    this.roleLabel,
  });

  final AdminRepository? repository;
  final VoidCallback? onVerificationUpdated;
  final String? title;
  final String? roleLabel;

  @override
  State<InvestorVerificationSheet> createState() =>
      InvestorVerificationSheetState();
}

class InvestorVerificationSheetState extends State<InvestorVerificationSheet> {
  late final AdminRepository _repository;
  final _notesController = TextEditingController();

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;
  VerificationStatusEntity? _status;

  String _selectedDocType = 'National ID Card';
  File? _selectedFile;
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  String? _selectedFileSize;

  String? _pendingSignupPath;
  String? _pendingSignupName;

  static const List<String> _investorDocTypes = [
    'National ID Card',
    'Passport',
    'Professional Certificate',
    'Experience / Supporting Evidence',
    'Other',
  ];

  bool get _isFounder {
    if (widget.roleLabel != null) {
      final lower = widget.roleLabel!.toLowerCase();
      return lower.contains('founder') || lower.contains('entrepreneur') || lower.contains('account');
    }
    return false;
  }

  List<String> get _docTypesList {
    if (_isFounder) {
      return const [
        'National ID Card',
        'Passport',
      ];
    }
    return _investorDocTypes;
  }

  String _formatDocType(String raw) {
    final clean = raw.trim().toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
    switch (clean) {
      case 'governmentid':
      case 'nationalid':
      case 'nationalidcard':
        return 'National ID';
      case 'passport':
        return 'Passport';
      case 'professionalcertificate':
      case 'certificate':
        return 'Professional Certificate';
      case 'supportingevidence':
      case 'experience':
      case 'experiencesupportingevidence':
        return 'Supporting Evidence';
      case 'commercialregister':
        return 'Commercial Register';
      case 'taxid':
        return 'Tax ID';
      default:
        return raw;
    }
  }

  String get _docFieldLabel {
    switch (_selectedDocType) {
      case 'Passport':
        return 'Passport Document';
      case 'Professional Certificate':
        return 'Professional Certificate (e.g. CFA, Financial License)';
      case 'Experience / Supporting Evidence':
        return 'Experience / Supporting Evidence (e.g. Portfolio, Proof of Funds)';
      case 'Other':
        return 'Supporting Document';
      case 'National ID Card':
      default:
        return 'Identity Document (National ID)';
    }
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        (sl.isRegistered<AdminRepository>()
            ? sl<AdminRepository>()
            : AdminRepositoryImpl(
                remoteDataSource:
                    AdminRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
              ));

    if (sl.isRegistered<SessionManager>()) {
      final sm = sl<SessionManager>();
      _pendingSignupPath = sm.pendingInvestorDocPath;
      _pendingSignupName = sm.pendingInvestorDocName;
    }

    _loadStatus();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _loadStatus() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final status = await _repository.getMyVerificationStatus(scope: 'user');
      if (!mounted) return;
      setState(() {
        _status = status;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load verification status: $e';
      });
    }
  }

  void attachFileForTesting({
    required String fileName,
    required Uint8List bytes,
    File? file,
  }) {
    setState(() {
      _selectedFileName = fileName;
      _selectedFileSize = '${(bytes.length / 1024).toStringAsFixed(1)} KB';
      _selectedBytes = bytes;
      _selectedFile = file;
    });
  }

  Future<void> _pickFileFromDevice() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      );

      if (result.isNotEmpty) {
        final pf = result.first;
        final length = await pf.length() ?? 0;
        final sizeStr = length > 1024 * 1024
            ? '${(length / (1024 * 1024)).toStringAsFixed(1)} MB'
            : '${(length / 1024).toStringAsFixed(0)} KB';

        File? fileObj;
        final bytesObj = await pf.readAsBytes();
        if (!kIsWeb && pf.path != null && pf.path!.isNotEmpty) {
          final candidate = File(pf.path!);
          if (candidate.existsSync()) {
            fileObj = candidate;
          }
        }

        setState(() {
          _selectedFileName = pf.name;
          _selectedFileSize = sizeStr;
          _selectedFile = fileObj;
          _selectedBytes = bytesObj;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Could not pick file: $e';
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final sizeStr = bytes.length > 1024 * 1024
            ? '${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB'
            : '${(bytes.length / 1024).toStringAsFixed(0)} KB';

        setState(() {
          _selectedFileName = image.name;
          _selectedFileSize = sizeStr;
          _selectedFile = kIsWeb ? null : File(image.path);
          _selectedBytes = bytes;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Could not pick image: $e';
      });
    }
  }

  Future<void> _retrySignupDocumentUpload() async {
    if (kIsWeb || _pendingSignupPath == null || _pendingSignupPath!.isEmpty) {
      setState(() {
        _errorMessage =
            'Please select your National ID file below to submit for verification.';
      });
      return;
    }
    final file = File(_pendingSignupPath!);
    if (!file.existsSync()) {
      setState(() {
        _errorMessage =
            'The signup document file is no longer at its temporary path. Please select your National ID file below.';
      });
      return;
    }

    setState(() {
      _selectedFile = file;
      _selectedFileName =
          _pendingSignupName ?? _pendingSignupPath!.split(RegExp(r'[\\/]')).last;
      _selectedDocType = 'National ID Card';
    });
    await _submitVerification();
  }

  Future<void> _submitVerification() async {
    if (_isSubmitting) return;

    if (_selectedFile == null &&
        (_selectedBytes == null || _selectedBytes!.isEmpty)) {
      setState(() {
        _errorMessage =
            'Please select your $_selectedDocType file first.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      await _repository.submitVerification(
        startupId: null,
        documentType: _selectedDocType,
        notes: _notesController.text.trim().isEmpty
            ? '${widget.roleLabel ?? 'Account'} identity verification (${_selectedDocType.trim()})'
            : _notesController.text.trim(),
        file: _selectedFile,
        fileBytes: _selectedBytes,
        fileName: _selectedFileName,
      );

      if (sl.isRegistered<SessionManager>()) {
        await sl<SessionManager>().clearPendingInvestorDocument();
      }
      _pendingSignupPath = null;
      _pendingSignupName = null;

      final refreshed = await _repository.getMyVerificationStatus(scope: 'user');
      widget.onVerificationUpdated?.call();

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _status = refreshed;
        _selectedFile = null;
        _selectedBytes = null;
        _selectedFileName = null;
        _selectedFileSize = null;
        _notesController.clear();
        _successMessage =
            'Verification document uploaded and submitted for review!';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Upload failed: $e. Your selected document is preserved for retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawStatus = _status?.userVerificationStatus ?? 'Unverified';
    final cleanStatus = rawStatus.toLowerCase().replaceAll('_', '');
    final isApproved = cleanStatus == 'approved' || cleanStatus == 'verified';
    final isRejected = cleanStatus == 'rejected';
    final isPending = cleanStatus == 'pending' || cleanStatus == 'underreview';

    Color statusColor = AppColors.textMuted;
    String statusLabel = 'Unverified';
    IconData statusIcon = Icons.shield_outlined;

    if (isApproved) {
      statusColor = AppColors.success;
      statusLabel = widget.roleLabel != null ? 'Verified ${widget.roleLabel}' : 'Verified Investor';
      statusIcon = Icons.verified_user_rounded;
    } else if (isRejected) {
      statusColor = AppColors.error;
      statusLabel = 'Rejected — Resubmission Required';
      statusIcon = Icons.error_outline_rounded;
    } else if (isPending) {
      statusColor = AppColors.warning;
      statusLabel = 'Pending Compliance Review';
      statusIcon = Icons.hourglass_top_rounded;
    }

    final hasDocs = (_status?.documents ?? []).isNotEmpty;
    if (!hasDocs && !isApproved) {
      statusColor = AppColors.textMuted;
      statusLabel = 'Not Submitted';
      statusIcon = Icons.shield_outlined;
    }

    const String sheetTitle = 'Identity Verification';

    final note = _status?.reviewNote?.trim();
    final isStartupNote = note != null &&
        (note.startsWith('Reg:') ||
            note.toLowerCase().contains('commercial') ||
            note.toLowerCase().contains('tax'));
    final personalReviewNote = (note != null && note.isNotEmpty && !isStartupNote) ? note : null;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    sheetTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close,
                      size: 20, color: AppColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else ...[
              // Live Persisted Verification Status Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Verification Status',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          statusLabel,
                          key: const ValueKey('investor_verification_status_text'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                    if (personalReviewNote != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        isRejected
                            ? 'Rejection Reason: $personalReviewNote'
                            : 'Review Note: $personalReviewNote',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                    if (_status?.reviewedAt != null && personalReviewNote != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Reviewed At: ${_formatDate(_status!.reviewedAt!)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (_pendingSignupPath != null &&
                  _pendingSignupPath!.isNotEmpty &&
                  !isApproved &&
                  !isPending) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.warning),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.upload_file_rounded,
                          color: AppColors.warning, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Signup document ready: ${_pendingSignupName ?? 'National ID'}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        onPressed:
                            _isSubmitting ? null : _retrySignupDocumentUpload,
                        child: const Text('Upload Now'),
                      ),
                    ],
                  ),
                ),
              ],

              // Submitted Documents (Organized into 4 categories with only the latest version of each)
              Builder(
                builder: (context) {
                  final allDocs = _status?.documents ?? [];

                  final latestIdDoc = allDocs.where((d) {
                    final t = d.docType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
                    return (t.contains('government') || t.contains('national') || t == 'id' || t == 'idcard') && !t.contains('passport');
                  }).firstOrNull;

                  final latestPassportDoc = allDocs.where((d) {
                    final t = d.docType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
                    return t.contains('passport');
                  }).firstOrNull;

                  final latestCertDoc = allDocs.where((d) {
                    final t = d.docType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
                    return t.contains('certificate');
                  }).firstOrNull;

                  final latestEvidenceDoc = allDocs.where((d) {
                    final t = d.docType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
                    return t.contains('evidence') || t.contains('experience');
                  }).firstOrNull;

                  final categoryItems = [
                    if (latestIdDoc != null)
                      {
                        'category': 'National ID Card',
                        'icon': Icons.badge_outlined,
                        'doc': latestIdDoc,
                      },
                    if (latestPassportDoc != null)
                      {
                        'category': 'Passport',
                        'icon': Icons.menu_book_outlined,
                        'doc': latestPassportDoc,
                      },
                    if (!_isFounder && latestCertDoc != null)
                      {
                        'category': 'Professional Certificate',
                        'icon': Icons.workspace_premium_outlined,
                        'doc': latestCertDoc,
                      },
                    if (!_isFounder && latestEvidenceDoc != null)
                      {
                        'category': 'Experience / Supporting Evidence',
                        'icon': Icons.folder_shared_outlined,
                        'doc': latestEvidenceDoc,
                      },
                  ];

                  if (categoryItems.isEmpty) return const SizedBox.shrink();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
                      const Text(
                        'Submitted Documents',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...categoryItems.map((item) {
                        final catName = item['category'] as String;
                        final icon = item['icon'] as IconData;
                        final doc = item['doc'] as VerificationDocumentEntity;

                        final statusLower = doc.status.toLowerCase();
                        Color badgeBg = AppColors.warning.withValues(alpha: 0.12);
                        Color badgeColor = AppColors.warning;
                        if (statusLower == 'approved' || statusLower == 'verified') {
                          badgeBg = AppColors.successLight;
                          badgeColor = AppColors.successDark;
                        } else if (statusLower == 'rejected') {
                          badgeBg = AppColors.errorLight;
                          badgeColor = AppColors.error;
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.grayBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.selectionTint,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(icon, size: 20, color: AppColors.primary),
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
                                            doc.fileName ?? '$catName #${doc.id}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: badgeBg,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            doc.status,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: badgeColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Category: $catName · Type: ${_formatDocType(doc.docType)}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              if (_successMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _successMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.successDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              // Upload / Replace & Resubmit Section (Hidden once Approved)
              if (!isApproved) ...[
                const SizedBox(height: 16),
                const Divider(height: 1, color: AppColors.cardBorder),
                const SizedBox(height: 14),
                Text(
                  isRejected
                      ? 'Replace & Resubmit National ID / Proof'
                      : (isPending
                          ? 'Submit Updated Identity Document'
                          : 'Upload Identity Verification Document'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Document Type',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedDocType,
                  isExpanded: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.grayBg,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                  items: _docTypesList
                      .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(t, style: const TextStyle(fontSize: 13.5))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedDocType = v);
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  _docFieldLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.grayBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedFileName != null
                          ? AppColors.success
                          : AppColors.cardBorder,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _selectedFileName != null
                            ? '$_selectedFileName (${_selectedFileSize ?? "Ready"})'
                            : 'No file selected (Accepted: PDF, PNG, JPG)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: _selectedFileName != null
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: _selectedFileName != null
                              ? AppColors.successDark
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed:
                                _isSubmitting ? null : _pickFileFromDevice,
                            icon: const Icon(Icons.upload_file_rounded,
                                size: 16),
                            label: const Text('Select File'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined,
                                size: 16),
                            label: const Text('Gallery'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Notes (Optional)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  key: const ValueKey('investor_verification_notes_input'),
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'e.g. Front and back of National ID included',
                    hintStyle:
                        const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.grayBg,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide:
                          const BorderSide(color: AppColors.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  key: const ValueKey('submit_investor_verification_button'),
                  onPressed: _isSubmitting ? null : _submitVerification,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(Icons.verified_user_outlined, size: 18),
                  label: Text(
                    isRejected
                        ? 'Resubmit Identity Document'
                        : 'Submit for Verification',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

typedef AccountVerificationSheet = InvestorVerificationSheet;
