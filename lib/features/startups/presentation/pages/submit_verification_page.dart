import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../admin/domain/entities/admin.dart';
import '../../../startups/domain/entities/startups.dart';
import '../../../startups/presentation/bloc/startups_bloc.dart';
import '../../../startups/presentation/bloc/startups_event.dart';
import '../../../startups/presentation/bloc/startups_state.dart';

class SubmitVerificationPage extends StatefulWidget {
  const SubmitVerificationPage({
    super.key,
    required this.startup,
  });

  final StartupEntity startup;

  @override
  State<SubmitVerificationPage> createState() => _SubmitVerificationPageState();
}

class _SubmitVerificationPageState extends State<SubmitVerificationPage> {
  final _formKey = GlobalKey<FormState>();
  final _regNumberController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedDocType = 'Commercial Register (Official)';
  bool _fileAttached = false;
  String? _attachedFileName;
  String? _rawFileName;
  File? _selectedFile;
  Uint8List? _selectedBytes;
  bool _submittingFromThisPage = false;

  final List<String> _docTypes = const [
    'Commercial Register (Official)',
    'Tax Identification Card',
    'Other Official Document',
  ];

  String get _regNumberLabel {
    switch (_selectedDocType) {
      case 'Tax Identification Card':
        return 'Tax Identification Number (TIN) *';
      case 'Other Official Document':
        return 'Official Document / License Number *';
      case 'Commercial Register (Official)':
      default:
        return 'Commercial Registration (CR) Number *';
    }
  }

  String get _regNumberHint {
    switch (_selectedDocType) {
      case 'Tax Identification Card':
        return 'e.g. 300123456';
      case 'Other Official Document':
        return 'e.g. LIC-2024-9876';
      case 'Commercial Register (Official)':
      default:
        return 'e.g. 1010456789';
    }
  }

  String get _regNumberValidatorMsg {
    switch (_selectedDocType) {
      case 'Tax Identification Card':
        return 'Tax identification number is required';
      case 'Other Official Document':
        return 'Official document or license number is required';
      case 'Commercial Register (Official)':
      default:
        return 'Commercial registration number is required';
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        context
            .read<StartupsBloc>()
            .add(const LoadStartupVerificationStatusEvent());
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _regNumberController.dispose();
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

  void attachFileForTesting({
    required String fileName,
    required Uint8List bytes,
    File? file,
  }) {
    setState(() {
      _fileAttached = true;
      _rawFileName = fileName;
      _attachedFileName =
          '$fileName (${(bytes.length / 1024).toStringAsFixed(1)} KB)';
      _selectedBytes = bytes;
      _selectedFile = file;
    });
  }

  Future<void> _pickDocumentFromFilePicker() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result.isNotEmpty) {
        final platformFile = result.first;
        final name = platformFile.name;
        final sizeBytes = await platformFile.length() ?? 0;
        final sizeStr = sizeBytes > 1024 * 1024
            ? '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
            : '${(sizeBytes / 1024).toStringAsFixed(0)} KB';

        File? fileObj;
        final bytesObj = await platformFile.readAsBytes();
        if (!kIsWeb && platformFile.path != null && platformFile.path!.isNotEmpty) {
          final candidate = File(platformFile.path!);
          if (candidate.existsSync()) {
            fileObj = candidate;
          }
        }

        setState(() {
          _fileAttached = true;
          _rawFileName = name;
          _attachedFileName = '$name ($sizeStr)';
          _selectedFile = fileObj;
          _selectedBytes = bytesObj;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Document attached from device: $name ($sizeStr)'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open file picker: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _pickDocument(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        final length = bytes.length;
        final sizeStr = length > 1024 * 1024
            ? '${(length / (1024 * 1024)).toStringAsFixed(1)} MB'
            : '${(length / 1024).toStringAsFixed(0)} KB';

        setState(() {
          _fileAttached = true;
          _rawFileName = file.name;
          _attachedFileName = '${file.name} ($sizeStr)';
          _selectedFile = kIsWeb ? null : File(file.path);
          _selectedBytes = bytes;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Document attached: ${file.name} ($sizeStr)'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not attach document: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showDocumentSourceModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Upload Verification Document',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Supported formats: PDF, PNG, JPG, JPEG (up to 15 MB)',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: AppColors.navy),
                ),
                title: const Text(
                  'Capture with Camera',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle:
                    const Text('Take a clear photo of your official document'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickDocument(ImageSource.camera);
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_library_rounded,
                      color: AppColors.blue),
                ),
                title: const Text(
                  'Choose from Photo Gallery',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Select a scanned document image'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickDocument(ImageSource.gallery);
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.picture_as_pdf_rounded,
                      color: AppColors.success),
                ),
                title: const Text(
                  'Browse Device Files (PDF / Image)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                    'Select official PDF or image from device storage'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickDocumentFromFilePicker();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    final parsedStartupId = int.tryParse(widget.startup.id);
    if (parsedStartupId == null || parsedStartupId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot submit: Startup must be saved in the database first. Please complete the Startup Wizard.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    if (!_fileAttached) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload or attach your official legal document'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _submittingFromThisPage = true);
    context.read<StartupsBloc>().add(
          SubmitVerificationEvent(
            startupId: widget.startup.id,
            documentType: _selectedDocType,
            registrationNumber: _regNumberController.text.trim(),
            note: _notesController.text.trim(),
            documentFile: _selectedFile,
            documentBytes: _selectedBytes,
            documentFileName: _rawFileName,
          ),
        );
  }

  void _showSuccessDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 45,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Verification Submitted Successfully',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'The Fikraty compliance team will review your submitted legal credentials and update verification status within 24 to 48 business hours.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Back to My Startup'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersistedStatusSection(VerificationStatusEntity? verStatus) {
    final rawStatus = verStatus?.startupVerificationStatus ??
        verStatus?.latestRequestStatus ??
        widget.startup.verificationStatus;
    final cleanStatus = rawStatus.toLowerCase().replaceAll('_', '');

    Color bannerColor = AppColors.textMuted;
    String statusTitle = 'Unverified';
    IconData statusIcon = Icons.shield_outlined;

    if (cleanStatus == 'approved' || cleanStatus == 'verified') {
      bannerColor = AppColors.success;
      statusTitle = 'Approved & Officially Verified';
      statusIcon = Icons.verified_rounded;
    } else if (cleanStatus == 'rejected') {
      bannerColor = AppColors.error;
      statusTitle = 'Verification Rejected — Action Required';
      statusIcon = Icons.error_outline_rounded;
    } else if (cleanStatus == 'pending' || cleanStatus == 'underreview') {
      bannerColor = AppColors.warning;
      statusTitle = 'Pending Compliance Review';
      statusIcon = Icons.hourglass_top_rounded;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bannerColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: bannerColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(statusIcon, color: bannerColor, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      statusTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                        color: bannerColor,
                      ),
                    ),
                  ),
                ],
              ),
              if (verStatus?.reviewNote != null &&
                  verStatus!.reviewNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  cleanStatus == 'rejected'
                      ? 'Rejection Reason: ${verStatus.reviewNote}'
                      : 'Review Note: ${verStatus.reviewNote}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
              if (verStatus?.reviewedAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Reviewed on: ${_formatDate(verStatus!.reviewedAt!)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        Builder(
          builder: (context) {
            final docs = verStatus?.documents ?? [];
            if (docs.isEmpty) return const SizedBox.shrink();

            final latestCr = docs.where((d) {
              final t = d.docType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
              return t.contains('commercial') || t == 'cr';
            }).firstOrNull;

            final latestTax = docs.where((d) {
              final t = d.docType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
              return t.contains('tax');
            }).firstOrNull;

            final latestOther = docs.where((d) {
              final t = d.docType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
              return t.contains('other');
            }).firstOrNull;

            final legalCategories = [
              if (latestCr != null)
                {
                  'category': 'Commercial Register (CR)',
                  'doc': latestCr,
                },
              if (latestTax != null)
                {
                  'category': 'Tax Identification Card',
                  'doc': latestTax,
                },
              if (latestOther != null)
                {
                  'category': 'Other Official Document',
                  'doc': latestOther,
                },
            ];

            if (legalCategories.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                const Text(
                  'Submitted Verification Documents',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                ...legalCategories.map((item) {
                  final catName = item['category'] as String;
                  final doc = item['doc'] as VerificationDocumentEntity;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.insert_drive_file_outlined, size: 20, color: AppColors.navy),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.fileName ?? '$catName #${doc.id}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Text(
                                'Category: $catName · Status: ${doc.status}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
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
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StartupsBloc, StartupsState>(
      listener: (context, state) {
        final verStatus = state is StartupsLoadedState
            ? state.verificationDetails
            : (state is StartupActionSuccessState
                ? state.verificationDetails
                : null);
        if (verStatus != null && _regNumberController.text.trim().isEmpty) {
          final note = verStatus.reviewNote ?? '';
          final regMatch = RegExp(r'Reg:\s*([^.\n]+)', caseSensitive: false).firstMatch(note);
          if (regMatch != null) {
            final regNum = regMatch.group(1)?.trim();
            if (regNum != null && regNum.isNotEmpty && regNum != 'WIZARD-SUBMISSION') {
              _regNumberController.text = regNum;
            }
          }
        }

        if (_submittingFromThisPage && state is StartupActionSuccessState) {
          _submittingFromThisPage = false;
          _showSuccessDialog();
        } else if (_submittingFromThisPage && state is StartupsErrorState) {
          _submittingFromThisPage = false;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is StartupsLoadingState;
        final hasValidStartupId = widget.startup.id.isNotEmpty &&
            int.tryParse(widget.startup.id) != null &&
            int.parse(widget.startup.id) > 0;
        final verStatus = state is StartupsLoadedState
            ? state.verificationDetails
            : (state is StartupActionSuccessState
                ? state.verificationDetails
                : null);

        final isAlreadyApproved = (verStatus?.isStartupApproved ?? false) ||
            widget.startup.verificationStatus.toLowerCase() == 'approved' ||
            widget.startup.verificationStatus.toLowerCase() == 'verified';

        final isRejected = (verStatus?.startupVerificationStatus
                    ?.toLowerCase() ==
                'rejected') ||
            (verStatus?.latestRequestStatus?.toLowerCase() == 'rejected') ||
            widget.startup.verificationStatus.toLowerCase() == 'rejected';

        return Scaffold(
          backgroundColor: AppColors.lightSurface,
          appBar: AppBar(
            title: const Text(
              'Startup Legal Verification',
              style: TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            centerTitle: true,
            backgroundColor: AppColors.white,
            elevation: 0.5,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!hasValidStartupId)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 28),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'This startup profile is not registered in the database yet. Please complete the Startup Wizard to register your company before submitting legal documents.',
                              style: TextStyle(
                                color: AppColors.error,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Info Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.tint,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.blue.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_rounded,
                            color: AppColors.navy, size: 36),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.startup.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Verified startups receive the official trust badge and unlock investor data room access.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.ink,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Persisted Backend Status & History
                  _buildPersistedStatusSection(verStatus),

                  if (!isAlreadyApproved) ...[
                    Text(
                      isRejected
                          ? 'Replace & Resubmit Verification Document'
                          : 'Legal Credentials & Verification Info',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Document Type Dropdown
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDocType,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Document Type *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description_rounded,
                            color: AppColors.navy),
                      ),
                      items: _docTypes
                          .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text(
                                  d,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedDocType = v!),
                    ),

                    const SizedBox(height: 16),

                    // Registration Number (dynamically adapted to Document Type)
                    TextFormField(
                      key: const ValueKey('startup_reg_number_input'),
                      controller: _regNumberController,
                      decoration: InputDecoration(
                        labelText: _regNumberLabel,
                        hintText: _regNumberHint,
                        border: const OutlineInputBorder(),
                        prefixIcon:
                            const Icon(Icons.numbers_rounded, color: AppColors.navy),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? _regNumberValidatorMsg
                          : null,
                    ),

                    const SizedBox(height: 16),

                    // File Upload Box
                    InkWell(
                      onTap: _showDocumentSourceModal,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _fileAttached
                                ? AppColors.success
                                : AppColors.border,
                            width: _fileAttached ? 2 : 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              _fileAttached
                                  ? Icons.verified_rounded
                                  : Icons.cloud_upload_outlined,
                              size: 44,
                              color: _fileAttached
                                  ? AppColors.success
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _fileAttached
                                  ? (_attachedFileName ?? 'Document Attached')
                                  : 'Click to capture photo or select official credential',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _fileAttached
                                    ? AppColors.navy
                                    : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _fileAttached
                                  ? 'File ready for private verification upload'
                                  : 'Accepted formats: PDF, PNG, JPG, JPEG',
                              style: TextStyle(
                                fontSize: 11,
                                color: _fileAttached
                                    ? AppColors.success
                                    : AppColors.textMuted,
                                fontWeight: _fileAttached
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _showDocumentSourceModal,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.navy,
                                    side:
                                        const BorderSide(color: AppColors.navy),
                                  ),
                                  icon: const Icon(Icons.attach_file_rounded,
                                      size: 18),
                                  label: Text(_fileAttached
                                      ? 'Change Document'
                                      : 'Upload Document'),
                                ),
                                if (_fileAttached) ...[
                                  const SizedBox(width: 10),
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        _fileAttached = false;
                                        _attachedFileName = null;
                                        _rawFileName = null;
                                        _selectedFile = null;
                                        _selectedBytes = null;
                                      });
                                    },
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.error),
                                    tooltip: 'Remove document',
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Additional Notes
                    TextFormField(
                      key: const ValueKey('startup_verification_notes_input'),
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText:
                            'Additional Notes for Compliance Review (Optional)',
                        hintText:
                            'Any specific context regarding your company registration...',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Submit Button
                    SafeArea(
                      top: false,
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          key: const ValueKey(
                              'submit_startup_verification_button'),
                          onPressed: (isLoading || !hasValidStartupId) ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: Text(
                            isRejected
                                ? 'Resubmit Verification Request'
                                : 'Submit Verification Request',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
