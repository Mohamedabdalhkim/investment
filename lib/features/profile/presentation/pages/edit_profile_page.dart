import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/dependency_injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/countries.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../widgets/location_picker_bottom_sheet.dart';
import '../../../auth/domain/entities/auth.dart' as auth;
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../startups/presentation/widgets/custom_startup_image.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _headlineController;
  late TextEditingController _locationController;
  late TextEditingController _websiteController;
  late TextEditingController _bioController;
  late TextEditingController _backgroundController;
  late TextEditingController _newSkillController;

  // Investor specific
  late TextEditingController _firmNameController;
  late TextEditingController _investorTitleController;
  late TextEditingController _fundSizeController;
  late TextEditingController _yearsInvestingController;
  late TextEditingController _thesisQuoteController;

  // Social
  late TextEditingController _twitterController;
  late TextEditingController _linkedInController;

  late Country _selectedCountry;
  String? _noticeMessage;
  static const int bioLimit = 250;
  late List<String> _expertise;

  // Field validation error messages
  String? _nameError;
  String? _headlineError;
  String? _locationError;
  String? _websiteError;
  String? _linkedInError;
  String? _twitterError;

  String? _pickedPhotoPath;
  String? _pickedCoverPath;
  bool _isSubmitting = false;
  late List<ProfileDocument> _documents;
  final Set<String> _deletedDocIds = {};
  final Set<String> _deletedDocTypes = {};
  bool _initialHadIdDoc = false;
  bool _initialHadPassportDoc = false;
  bool _initialHadCertDoc = false;
  bool _initialHadEvidenceDoc = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final profile =
        (context.read<ProfileBloc>().state as ProfileLoadedState).profile;
    auth.AuthUser? authUser;
    try {
      authUser = context.read<AuthBloc>().state.user;
    } catch (_) {}

    final initialLocation = profile.location.isNotEmpty
        ? profile.location
        : (authUser?.profile.location ?? '');
    final initialBio = profile.bio.isNotEmpty
        ? profile.bio
        : (authUser?.profile.bio ?? '');
    final initialLinkedIn = profile.linkedIn.isNotEmpty
        ? profile.linkedIn
        : (authUser?.profile.linkedinUrl ?? '');
    final initialFirm = profile.firmName.isNotEmpty
        ? profile.firmName
        : (authUser?.investor?.firmName ?? '');
    final initialFundSize = profile.fundSize.isNotEmpty
        ? profile.fundSize
        : (authUser?.investor?.ticketSize ?? '');
    final initialThesis = profile.thesisQuote.isNotEmpty
        ? profile.thesisQuote
        : (authUser?.investor?.thesis ?? '');

    _nameController = TextEditingController(text: profile.fullName);
    _headlineController = TextEditingController(text: profile.title);
    _locationController = TextEditingController(text: initialLocation);
    _websiteController = TextEditingController(text: profile.website);
    _bioController = TextEditingController(text: initialBio);
    _backgroundController = TextEditingController(text: profile.background);
    _newSkillController = TextEditingController();
    _expertise = List.from(profile.expertise);

    _firmNameController = TextEditingController(text: initialFirm);
    _investorTitleController = TextEditingController(
        text: profile.title.isNotEmpty ? profile.title : '');
    _fundSizeController = TextEditingController(text: initialFundSize);
    _yearsInvestingController = TextEditingController(
        text: profile.yearsInvesting.isNotEmpty
            ? profile.yearsInvesting
            : '');
    _thesisQuoteController = TextEditingController(text: initialThesis);

    _twitterController = TextEditingController(text: profile.twitter);
    _linkedInController = TextEditingController(text: initialLinkedIn);

    _selectedCountry = profile.country;
    _pickedPhotoPath = profile.photoUrl;
    _pickedCoverPath = profile.coverUrl;
    // For founder: supports 2 documents (National ID and Passport). For investor: 4 documents.
    if (profile.role == UserRole.investor) {
      _documents = List<ProfileDocument>.from(profile.documents);
    } else {
      _documents = profile.documents.where((d) {
        final t = d.type.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
        final id = d.id.toLowerCase();
        return t.contains('id') ||
            t.contains('government') ||
            t.contains('national') ||
            t.contains('passport') ||
            id.contains('id') ||
            id.contains('passport');
      }).toList();
    }

    // Fallback: If no National ID is in documents yet, check if one was uploaded during Signup
    final hasInitialId = _documents.any((d) =>
        (d.id == 'national_id_doc' ||
         d.type == 'id_verification' ||
         d.type == 'GovernmentId') &&
        d.type != 'passport' &&
        d.type != 'Passport' &&
        d.id != 'passport_doc');

    if (!hasInitialId) {
      final pendingPath = authUser?.profile.idDocumentUrl;
      final pendingName = authUser?.profile.idDocumentName;
      if (pendingPath != null && pendingPath.isNotEmpty) {
        _documents.insert(
          0,
          ProfileDocument(
            id: 'national_id_doc',
            name: (pendingName != null && pendingName.isNotEmpty)
                ? pendingName
                : pendingPath.split(RegExp(r'[\\/]')).last,
            size: 'National ID File',
            uploadDate: 'Uploaded during Signup',
            path: pendingPath,
            type: 'id_verification',
          ),
        );
      }
    }

    _initialHadIdDoc = _documents.any((d) =>
        (d.id == 'national_id_doc' ||
         d.type == 'id_verification' ||
         d.type == 'GovernmentId') &&
        d.type != 'passport' &&
        d.type != 'Passport' &&
        d.id != 'passport_doc');
    _initialHadPassportDoc = _documents.any((d) =>
        d.id == 'passport_doc' || d.type == 'passport' || d.type == 'Passport');
    _initialHadCertDoc = _documents.any((d) =>
        d.id == 'prof_certificate_doc' || d.type == 'professional_certificate' ||
        d.type == 'ProfessionalCertificate' || d.type.contains('certificate'));
    _initialHadEvidenceDoc = _documents.any((d) =>
        d.id == 'supporting_evidence_doc' || d.type == 'supporting_evidence' ||
        d.type == 'SupportingEvidence' || d.type.contains('evidence'));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headlineController.dispose();
    _locationController.dispose();
    _websiteController.dispose();
    _bioController.dispose();
    _backgroundController.dispose();
    _newSkillController.dispose();
    _firmNameController.dispose();
    _investorTitleController.dispose();
    _fundSizeController.dispose();
    _yearsInvestingController.dispose();
    _thesisQuoteController.dispose();
    _twitterController.dispose();
    _linkedInController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool isCover}) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isCover ? 'Update Cover Banner' : 'Update Profile Photo',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppColors.primary),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  final XFile? file =
                      await _picker.pickImage(source: ImageSource.gallery);
                  if (file != null) {
                    setState(() {
                      if (isCover) {
                        _pickedCoverPath = file.path;
                      } else {
                        _pickedPhotoPath = file.path;
                      }
                    });
                    _showNotice(
                        '${isCover ? 'Cover' : 'Photo'} updated! Tap Save to apply.');
                  }
                } catch (e) {
                  _showNotice('Could not open gallery.');
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined,
                  color: AppColors.primary),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  final XFile? file =
                      await _picker.pickImage(source: ImageSource.camera);
                  if (file != null) {
                    setState(() {
                      if (isCover) {
                        _pickedCoverPath = file.path;
                      } else {
                        _pickedPhotoPath = file.path;
                      }
                    });
                    _showNotice(
                        '${isCover ? 'Cover' : 'Photo'} updated! Tap Save to apply.');
                  }
                } catch (e) {
                  _showNotice('Camera not available.');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _pickIdDocument() {
    _showDocPicker(
      title: 'Upload National ID Card',
      description: 'Upload your government National ID card to verify your identity.',
      type: 'id_verification',
      docId: 'national_id_doc',
      defaultName: 'National_ID.pdf',
    );
  }

  void _pickPassportDocument() {
    _showDocPicker(
      title: 'Upload Passport Document',
      description: 'Upload your international Passport document to verify your identity.',
      type: 'passport',
      docId: 'passport_doc',
      defaultName: 'Passport.pdf',
    );
  }

  void _pickProfessionalCertificate() {
    _showDocPicker(
      title: 'Upload Professional Certificate',
      description: 'Upload professional accreditation, financial licensing, or credentials (e.g. CFA, CMA, Broker License) to boost investor credibility.',
      type: 'professional_certificate',
      docId: 'prof_certificate_doc',
      defaultName: 'Professional_Certificate.pdf',
    );
  }

  void _pickSupportingEvidence() {
    _showDocPicker(
      title: 'Upload Experience / Supporting Evidence',
      description: 'Upload track record, prior startup exits, syndication proof, or proof of funds to support your investor verification.',
      type: 'supporting_evidence',
      docId: 'supporting_evidence_doc',
      defaultName: 'Supporting_Evidence.pdf',
    );
  }

  void _showDocPicker({
    required String title,
    required String description,
    required String type,
    required String docId,
    required String defaultName,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.file_present_outlined,
                  color: AppColors.primary),
              title: const Text('Choose Document from Device Files'),
              subtitle: const Text('Pick PDF, DOC, or image file from your device storage'),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  final PlatformFile? picked = await FilePicker.pickFile(
                    type: FileType.custom,
                    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
                  );
                  if (picked != null) {
                    final size = await picked.length() ?? 0;
                    final bytes = await picked.readAsBytes();
                    _handlePickedPlatformFile(
                      path: kIsWeb ? '' : (picked.path ?? ''),
                      name: picked.name,
                      sizeBytes: size,
                      bytes: bytes,
                      type: type,
                      docId: docId,
                      defaultName: defaultName,
                    );
                  }
                } catch (e) {
                  // Fallback to gallery image picker
                  try {
                    final XFile? file =
                        await _picker.pickImage(source: ImageSource.gallery);
                    if (file != null) {
                      await _handlePickedXFile(file,
                          type: type, docId: docId, defaultName: defaultName);
                    }
                  } catch (_) {
                    _showNotice('Could not open file picker.');
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined,
                  color: AppColors.primary),
              title: const Text('Take a Photo with Camera'),
              subtitle: const Text('Capture with your camera'),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  final XFile? file =
                      await _picker.pickImage(source: ImageSource.camera);
                  if (file != null) {
                    await _handlePickedXFile(file,
                        type: type, docId: docId, defaultName: defaultName);
                  }
                } catch (e) {
                  _showNotice('Camera not available.');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _handlePickedPlatformFile({
    required String path,
    required String name,
    required int sizeBytes,
    Uint8List? bytes,
    required String type,
    required String docId,
    required String defaultName,
  }) {
    String sizeStr;
    if (sizeBytes > 1024 * 1024) {
      sizeStr = '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      sizeStr = '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    }

    final newDoc = ProfileDocument(
      id: docId,
      name: name.isNotEmpty ? name : defaultName,
      size: sizeStr,
      uploadDate: 'Just now',
      path: path,
      type: type,
      bytes: bytes,
    );

    setState(() {
      _documents.removeWhere((d) {
        if (d.id == docId) return true;
        if (type == 'id_verification') {
          return d.id == 'national_id_doc' ||
              d.type == 'id_verification' ||
              d.type == 'GovernmentId';
        } else if (type == 'passport') {
          return d.id == 'passport_doc' ||
              d.type == 'passport' ||
              d.type == 'Passport';
        } else if (type == 'professional_certificate') {
          return d.id == 'prof_certificate_doc' ||
              d.type == 'professional_certificate' ||
              d.type == 'ProfessionalCertificate' ||
              d.type.toLowerCase().contains('certificate');
        } else if (type == 'supporting_evidence') {
          return d.id == 'supporting_evidence_doc' ||
              d.type == 'supporting_evidence' ||
              d.type == 'SupportingEvidence' ||
              d.type.toLowerCase().contains('evidence');
        }
        return false;
      });
      _documents.insert(0, newDoc);
    });

    _showNotice('Document ($name) selected! Tap Save to persist.');
  }

  Future<void> _handlePickedXFile(
    XFile file, {
    required String type,
    required String docId,
    required String defaultName,
  }) async {
    String sizeStr = '1.8 MB';
    Uint8List? bytes;
    try {
      bytes = await file.readAsBytes();
      final len = bytes.length;
      if (len > 1024 * 1024) {
        sizeStr = '${(len / (1024 * 1024)).toStringAsFixed(1)} MB';
      } else {
        sizeStr = '${(len / 1024).toStringAsFixed(0)} KB';
      }
    } catch (_) {}

    final rawName = file.name.isNotEmpty ? file.name : defaultName;
    final newDoc = ProfileDocument(
      id: docId,
      name: rawName,
      size: sizeStr,
      uploadDate: 'Just now',
      path: kIsWeb ? '' : file.path,
      type: type,
      bytes: bytes,
    );

    setState(() {
      _documents.removeWhere((d) {
        if (d.id == docId) return true;
        if (type == 'id_verification') {
          return d.id == 'national_id_doc' ||
              d.type == 'id_verification' ||
              d.type == 'GovernmentId';
        } else if (type == 'passport') {
          return d.id == 'passport_doc' ||
              d.type == 'passport' ||
              d.type == 'Passport';
        } else if (type == 'professional_certificate') {
          return d.id == 'prof_certificate_doc' ||
              d.type == 'professional_certificate' ||
              d.type == 'ProfessionalCertificate' ||
              d.type.toLowerCase().contains('certificate');
        } else if (type == 'supporting_evidence') {
          return d.id == 'supporting_evidence_doc' ||
              d.type == 'supporting_evidence' ||
              d.type == 'SupportingEvidence' ||
              d.type.toLowerCase().contains('evidence');
        }
        return false;
      });
      _documents.insert(0, newDoc);
    });

    _showNotice('Document selected from device! Tap Save to persist.');
  }

  Future<void> _onSave(UserProfile currentProfile) async {
    setState(() {
      _nameError = null;
      _headlineError = null;
      _locationError = null;
      _websiteError = null;
      _linkedInError = null;
      _twitterError = null;
    });

    bool hasError = false;

    // 1. Full name validation (min 3 chars)
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _nameError = 'Please enter your full name.';
      hasError = true;
    } else if (name.length < 3) {
      _nameError = 'Name must be at least 3 characters.';
      hasError = true;
    }

    // 2. Headline validation
    final headline = _headlineController.text.trim();
    if (headline.isEmpty) {
      _headlineError = 'Please enter your professional headline.';
      hasError = true;
    }

    // 3. Location validation
    final location = _locationController.text.trim();
    if (location.isEmpty) {
      _locationError = 'Please select your country and governorate/city.';
      hasError = true;
    }

    // 4. Portfolio / Website URL validation
    final website = _websiteController.text.trim();
    if (website.isNotEmpty) {
      final webRegex = RegExp(
        r'^(https?:\/\/)?([a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}(\/.*)?$',
        caseSensitive: false,
      );
      if (!webRegex.hasMatch(website)) {
        _websiteError = 'Please enter a valid website URL (e.g. https://example.com)';
        hasError = true;
      }
    }

    // 5. LinkedIn URL validation (must be valid LinkedIn profile link)
    final linkedin = _linkedInController.text.trim();
    if (linkedin.isNotEmpty) {
      final liRegex = RegExp(
        r'^(https?:\/\/)?(www\.)?linkedin\.com\/in\/[a-zA-Z0-9_\-]+\/?$',
        caseSensitive: false,
      );
      if (!liRegex.hasMatch(linkedin)) {
        _linkedInError = 'Please enter a valid LinkedIn URL (e.g. linkedin.com/in/username)';
        hasError = true;
      }
    }

    // 6. X (Twitter) handle/link validation
    final twitter = _twitterController.text.trim();
    if (twitter.isNotEmpty) {
      final xRegex = RegExp(
        r'^(@[a-zA-Z0-9_]{1,15}|(https?:\/\/)?(www\.)?(twitter|x)\.com\/[a-zA-Z0-9_]{1,15}\/?)$',
        caseSensitive: false,
      );
      if (!xRegex.hasMatch(twitter)) {
        _twitterError = 'Please enter a valid X handle (@user) or link (x.com/user)';
        hasError = true;
      }
    }

    if (hasError) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please correct the highlighted errors before saving.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final investorTitle = _investorTitleController.text.trim();
    final effectiveTitle = currentProfile.role != UserRole.entrepreneur &&
            investorTitle.isNotEmpty &&
            investorTitle != currentProfile.title.trim()
        ? investorTitle
        : headline;

    final updated = currentProfile.copyWith(
      fullName: name,
      title: effectiveTitle,
      location: location,
      country: _selectedCountry,
      website: website,
      bio: _bioController.text.trim(),
      background: _backgroundController.text.trim(),
      expertise: _expertise,
      photoUrl: _pickedPhotoPath ?? currentProfile.photoUrl,
      coverUrl: _pickedCoverPath ?? currentProfile.coverUrl,
      // Founder does NOT edit startup details (managed exclusively by Member 3)
      companyName: currentProfile.companyName,
      industry: currentProfile.industry,
      companyStage: currentProfile.companyStage,
      firmName: _firmNameController.text.trim(),
      fundSize: _fundSizeController.text.trim(),
      yearsInvesting: _yearsInvestingController.text.trim(),
      thesisQuote: _thesisQuoteController.text.trim(),
      twitter: twitter,
      linkedIn: linkedin,
      angelList: '', // Removed from social links as requested
      documents: _documents,
    );

    setState(() => _isSubmitting = true);

    if (currentProfile.role == UserRole.investor) {
      final hasIdDoc = _documents.any((d) =>
          (d.type == 'id_verification' || d.type == 'GovernmentId' || d.id == 'national_id_doc') &&
          d.type != 'passport' && d.type != 'Passport' && d.id != 'passport_doc');
      final hasPassportDoc = _documents.any((d) =>
          d.id == 'passport_doc' || d.type == 'passport' || d.type == 'Passport');
      final hasCertDoc = _documents.any((d) =>
          d.id == 'prof_certificate_doc' || d.type == 'professional_certificate' ||
          d.type == 'ProfessionalCertificate' || d.type.contains('certificate'));
      final hasEvidenceDoc = _documents.any((d) =>
          d.id == 'supporting_evidence_doc' || d.type == 'supporting_evidence' ||
          d.type == 'SupportingEvidence' || d.type.contains('evidence'));

      if (!hasIdDoc && _initialHadIdDoc) _deletedDocTypes.add('GovernmentId');
      if (!hasPassportDoc && _initialHadPassportDoc) _deletedDocTypes.add('Passport');
      if (!hasCertDoc && _initialHadCertDoc) _deletedDocTypes.add('ProfessionalCertificate');
      if (!hasEvidenceDoc && _initialHadEvidenceDoc) _deletedDocTypes.add('SupportingEvidence');
    } else {
      final hasIdDoc = _documents.any((d) =>
          (d.type == 'id_verification' || d.type == 'GovernmentId' || d.id == 'national_id_doc') &&
          d.type != 'passport' && d.type != 'Passport' && d.id != 'passport_doc');
      final hasPassportDoc = _documents.any((d) =>
          d.id == 'passport_doc' || d.type == 'passport' || d.type == 'Passport');

      if (!hasIdDoc && _initialHadIdDoc) _deletedDocTypes.add('GovernmentId');
      if (!hasPassportDoc && _initialHadPassportDoc) _deletedDocTypes.add('Passport');
    }

    if (sl.isRegistered<ApiClient>()) {
      final client = sl<ApiClient>();
      for (final docId in _deletedDocIds) {
        final numId = int.tryParse(docId);
        if (numId != null) {
          try {
            await client.delete('/api/verifications/documents/$numId');
          } catch (_) {}
        }
      }
      for (final docType in _deletedDocTypes) {
        try {
          await client.delete('/api/verifications/documents/type/$docType');
        } catch (_) {}
      }
    }
    _deletedDocIds.clear();
    _deletedDocTypes.clear();

    if (!mounted) return;
    context.read<ProfileBloc>().add(UpdateProfileEvent(updated));
  }

  void _showNotice(String message) {
    setState(() => _noticeMessage = message);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _noticeMessage = null);
    });
  }

  Widget _buildDocSection({
    required String sectionTitle,
    required String uploadButtonLabel,
    required String emptyTitle,
    required String emptySubtitle,
    required IconData icon,
    required String badgeLabel,
    required ProfileDocument? doc,
    required VoidCallback onPick,
    required VoidCallback onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                sectionTitle,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.upload_file, size: 15, color: AppColors.primary),
              label: Text(
                doc == null ? '+ $uploadButtonLabel' : 'Replace',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (doc == null)
          InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 30, color: AppColors.primary),
                  const SizedBox(height: 8),
                  Text(
                    emptyTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    emptySubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.selectionTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 22, color: AppColors.primary),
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
                              doc.name,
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.successLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badgeLabel,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.successDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${doc.size} · Uploaded ${doc.uploadDate}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      size: 20, color: AppColors.error),
                  onPressed: onRemove,
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (_isSubmitting && state is ProfileLoadedState) {
          if (!state.isSaving) {
            _isSubmitting = false;
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              _showNotice(state.errorMessage!);
            } else {
              Navigator.pop(context);
            }
          }
        }
      },
      builder: (context, state) {
        if (state is! ProfileLoadedState) {
          return const Scaffold(body: SizedBox.shrink());
        }

        final profile = state.profile;
        final isEntrepreneur = profile.role == UserRole.entrepreneur;
        final isSaving = state.isSaving;

        return Scaffold(
          backgroundColor: AppColors.grayBackground,
          appBar: AppBar(
            title: const Text('Edit Profile'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => _onSave(profile),
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Text(
                        'Save',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cover Image Header with Real Image Pick Action
                  Stack(
                    children: [
                      Container(
                        height: 120,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isEntrepreneur
                                ? [
                                    AppColors.selectionTint,
                                    AppColors.lavenderBorder
                                  ]
                                : [
                                    AppColors.lightIndigoBg,
                                    AppColors.borderIndigo
                                  ],
                          ),
                        ),
                        child: _pickedCoverPath != null &&
                                _pickedCoverPath!.isNotEmpty
                            ? (!kIsWeb && File(_pickedCoverPath!).existsSync()
                                ? Image.file(
                                    File(_pickedCoverPath!),
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        const SizedBox.shrink(),
                                  )
                                : Image.network(
                                    _pickedCoverPath!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) =>
                                        const SizedBox.shrink(),
                                  ))
                            : (profile.coverUrl.isNotEmpty
                                ? CustomStartupImage(
                                    imagePath: profile.coverUrl,
                                    fit: BoxFit.cover,
                                    placeholder: const SizedBox.shrink(),
                                  )
                                : null),
                      ),
                      Positioned(
                        right: 14,
                        bottom: 10,
                        child: InkWell(
                          onTap: () => _pickImage(isCover: true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.cardBorder),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.camera_alt_outlined,
                                    size: 13, color: AppColors.primary),
                                SizedBox(width: 4),
                                Text(
                                  'Change Cover',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Avatar & Change Photo
                  Transform.translate(
                    offset: const Offset(0, -32),
                    child: Center(
                      child: Column(
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _pickedPhotoPath != null &&
                                    _pickedPhotoPath!.isNotEmpty
                                ? (!kIsWeb && File(_pickedPhotoPath!).existsSync()
                                    ? Image.file(
                                        File(_pickedPhotoPath!),
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) =>
                                            const Icon(
                                          Icons.person,
                                          size: 38,
                                          color: AppColors.primary,
                                        ),
                                      )
                                    : Image.network(
                                        _pickedPhotoPath!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) =>
                                            const Icon(
                                          Icons.person,
                                          size: 38,
                                          color: AppColors.primary,
                                        ),
                                      ))
                                : (profile.photoUrl.isNotEmpty
                                    ? CustomStartupImage(
                                        imagePath: profile.photoUrl,
                                        fit: BoxFit.cover,
                                        placeholder: const Icon(
                                          Icons.person,
                                          size: 38,
                                          color: AppColors.primary,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.person,
                                        size: 38,
                                        color: AppColors.primary,
                                      )),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () => _pickImage(isCover: false),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_outlined,
                                    size: 13, color: AppColors.primary),
                                SizedBox(width: 4),
                                Text(
                                  'Change Photo',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_noticeMessage != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _noticeMessage!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                  // Basic Info
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'BASIC INFO',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 12),

                        AppTextField(
                          label: 'Full Name',
                          hintText: 'Your full name',
                          controller: _nameController,
                          errorText: _nameError,
                          onChanged: (_) {
                            if (_nameError != null) {
                              setState(() => _nameError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 14),

                        AppTextField(
                          label: 'Headline',
                          hintText: isEntrepreneur
                              ? 'e.g. Founder & CEO'
                              : 'e.g. Principal · Venture Partner',
                          controller: _headlineController,
                          errorText: _headlineError,
                          onChanged: (_) {
                            if (_headlineError != null) {
                              setState(() => _headlineError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 14),

                        // Country (Fixed at Registration) & City/Governorate Selector
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Country (Fixed at Registration)',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.grayBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    _selectedCountry.flagEmoji,
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _selectedCountry.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Default Currency: ${_selectedCountry.currencyCode} (${_selectedCountry.currencySymbol})',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardBorder.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.lock_outline_rounded,
                                          size: 13,
                                          color: AppColors.textMuted,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Fixed',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            const Text(
                              'City / Governorate',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                final currentGov = _locationController.text.contains(',')
                                    ? _locationController.text.split(',').first.trim()
                                    : null;
                                final selection =
                                    await LocationPickerBottomSheet.show(
                                  context,
                                  initialCountry: _selectedCountry,
                                  initialGovernorate: currentGov,
                                  lockCountry: true,
                                );
                                if (selection != null) {
                                  setState(() {
                                    _locationController.text = selection.formatted;
                                    _locationError = null;
                                  });
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _locationError != null
                                        ? AppColors.error
                                        : AppColors.cardBorder,
                                    width: _locationError != null ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _locationController.text.isNotEmpty
                                                ? _locationController.text
                                                : 'Tap to select city/governorate in ${_selectedCountry.name}',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: _locationController.text.isNotEmpty
                                                  ? AppColors.textPrimary
                                                  : AppColors.textMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'City in ${_selectedCountry.name}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_locationError != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 6, left: 12),
                                child: Text(
                                  _locationError!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        AppTextField(
                          label: 'Website / Portfolio URL',
                          hintText: 'https://...',
                          controller: _websiteController,
                          errorText: _websiteError,
                          prefixIcon: const Icon(
                            Icons.language,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                          onChanged: (_) {
                            if (_websiteError != null) {
                              setState(() => _websiteError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 24),

                        // About / Bio with 250 character limit
                        const Text(
                          'ABOUT',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 8),

                        AppTextField(
                          hintText: 'Tell your story...',
                          controller: _bioController,
                          maxLines: 4,
                          maxLength: bioLimit,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 14),

                        AppTextField(
                          label: 'Previous Experience / Background',
                          hintText: isEntrepreneur
                              ? 'e.g. 5+ years experience in Tech / Engineering'
                              : 'e.g. 10+ years VC experience, Angel investor',
                          controller: _backgroundController,
                          prefixIcon: const Icon(
                            Icons.history_edu_outlined,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Skills & Expertise
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'SKILLS & EXPERTISE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                                letterSpacing: 1.0,
                              ),
                            ),
                            Text(
                              '${_expertise.length} tags',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        if (_expertise.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _expertise.map((skill) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSurface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.cardBorder),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      skill,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: () {
                                        setState(() {
                                          _expertise.remove(skill);
                                        });
                                      },
                                      child: const Icon(
                                        Icons.close,
                                        size: 14,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        const SizedBox(height: 10),

                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _newSkillController,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Add skill (e.g. HealthTech, AI/ML)...',
                                  hintStyle: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: AppColors.cardSurface,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                        color: AppColors.cardBorder),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                        color: AppColors.cardBorder),
                                  ),
                                ),
                                onSubmitted: (val) {
                                  final text = val.trim();
                                  if (text.isNotEmpty &&
                                      !_expertise.contains(text)) {
                                    setState(() {
                                      _expertise.add(text);
                                      _newSkillController.clear();
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                final text = _newSkillController.text.trim();
                                if (text.isNotEmpty &&
                                    !_expertise.contains(text)) {
                                  setState(() {
                                    _expertise.add(text);
                                    _newSkillController.clear();
                                  });
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                '+ Add',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Documents Verification Section
                        // 1. National ID Document (Both Founder and Investor)
                        Builder(
                          builder: (context) {
                            final idDoc = _documents.where((d) =>
                                (d.id == 'national_id_doc' ||
                                 d.type == 'id_verification' ||
                                 d.type == 'GovernmentId') &&
                                d.type != 'passport' &&
                                d.type != 'Passport' &&
                                d.id != 'passport_doc').firstOrNull;
                            return _buildDocSection(
                              sectionTitle: 'NATIONAL ID VERIFICATION',
                              uploadButtonLabel: 'Upload ID',
                              emptyTitle: 'Upload National ID Card from device',
                              emptySubtitle: 'Pick image or document file from your device files / camera',
                              icon: Icons.badge_outlined,
                              badgeLabel: 'National ID',
                              doc: idDoc,
                              onPick: _pickIdDocument,
                              onRemove: () {
                                setState(() {
                                  _documents.removeWhere((d) =>
                                      (idDoc != null && d.id == idDoc.id) ||
                                      d.id == 'national_id_doc' ||
                                      d.type == 'id_verification' ||
                                      d.type == 'GovernmentId');
                                  if (idDoc != null) {
                                    _deletedDocIds.add(idDoc.id);
                                  }
                                  _deletedDocTypes.add('GovernmentId');
                                });
                                _showNotice('ID document removed.');
                              },
                            );
                          },
                        ),

                        // 2. Passport Document (Both Founder and Investor)
                        const SizedBox(height: 16),
                        Builder(
                          builder: (context) {
                            final passportDoc = _documents.where((d) =>
                                d.id == 'passport_doc' ||
                                d.type == 'passport' ||
                                d.type == 'Passport').firstOrNull;
                            return _buildDocSection(
                              sectionTitle: 'PASSPORT VERIFICATION (OPTIONAL)',
                              uploadButtonLabel: 'Upload Passport',
                              emptyTitle: 'Upload Passport from device',
                              emptySubtitle: 'Pick passport scan or photo from your device files / camera',
                              icon: Icons.menu_book_outlined,
                              badgeLabel: 'Passport',
                              doc: passportDoc,
                              onPick: _pickPassportDocument,
                              onRemove: () {
                                setState(() {
                                  _documents.removeWhere((d) =>
                                      (passportDoc != null && d.id == passportDoc.id) ||
                                      d.id == 'passport_doc' ||
                                      d.type == 'passport' ||
                                      d.type == 'Passport');
                                  if (passportDoc != null) {
                                    _deletedDocIds.add(passportDoc.id);
                                  }
                                  _deletedDocTypes.add('Passport');
                                });
                                _showNotice('Passport document removed.');
                              },
                            );
                          },
                        ),

                        // 3. Investor-only: Professional Certificate & Supporting Evidence
                        if (!isEntrepreneur) ...[
                          const SizedBox(height: 16),
                          Builder(
                            builder: (context) {
                              final certDoc = _documents.where((d) =>
                                  d.id == 'prof_certificate_doc' ||
                                  d.type == 'professional_certificate' ||
                                  d.type == 'ProfessionalCertificate' ||
                                  d.type.contains('certificate')).firstOrNull;
                              return _buildDocSection(
                                sectionTitle: 'PROFESSIONAL CERTIFICATE (ACCREDITATION)',
                                uploadButtonLabel: 'Upload Certificate',
                                emptyTitle: 'Upload Professional Certificate (Optional)',
                                emptySubtitle: 'Add CFA, financial licensing, or credentials to boost credibility',
                                icon: Icons.workspace_premium_outlined,
                                badgeLabel: 'Certificate',
                                doc: certDoc,
                                onPick: _pickProfessionalCertificate,
                                onRemove: () {
                                  setState(() {
                                    _documents.removeWhere((d) =>
                                        (certDoc != null && d.id == certDoc.id) ||
                                        d.id == 'prof_certificate_doc' ||
                                        d.type == 'professional_certificate' ||
                                        d.type == 'ProfessionalCertificate' ||
                                        d.type.contains('certificate'));
                                    if (certDoc != null) {
                                      _deletedDocIds.add(certDoc.id);
                                    }
                                    _deletedDocTypes.add('ProfessionalCertificate');
                                  });
                                  _showNotice('Professional Certificate removed.');
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Builder(
                            builder: (context) {
                              final evidenceDoc = _documents.where((d) =>
                                  d.id == 'supporting_evidence_doc' ||
                                  d.type == 'supporting_evidence' ||
                                  d.type == 'SupportingEvidence' ||
                                  d.type.contains('evidence')).firstOrNull;
                              return _buildDocSection(
                                sectionTitle: 'EXPERIENCE / SUPPORTING EVIDENCE (OPTIONAL)',
                                uploadButtonLabel: 'Upload Evidence',
                                emptyTitle: 'Upload Experience / Supporting Evidence (Optional)',
                                emptySubtitle: 'Add track record, prior startup exits, syndication proof, or proof of funds',
                                icon: Icons.folder_shared_outlined,
                                badgeLabel: 'Evidence',
                                doc: evidenceDoc,
                                onPick: _pickSupportingEvidence,
                                onRemove: () {
                                  setState(() {
                                    _documents.removeWhere((d) =>
                                        (evidenceDoc != null && d.id == evidenceDoc.id) ||
                                        d.id == 'supporting_evidence_doc' ||
                                        d.type == 'supporting_evidence' ||
                                        d.type == 'SupportingEvidence' ||
                                        d.type.contains('evidence'));
                                    if (evidenceDoc != null) {
                                      _deletedDocIds.add(evidenceDoc.id);
                                    }
                                    _deletedDocTypes.add('SupportingEvidence');
                                  });
                                  _showNotice('Supporting Evidence removed.');
                                },
                              );
                            },
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Investor-only details (Founder startup affiliation removed per Member 3 separation)
                        if (!isEntrepreneur) ...[
                          const Text(
                            'INVESTOR DETAILS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 12),

                          AppTextField(
                            label: 'Firm Name',
                            hintText: 'e.g. Wamda Capital',
                            controller: _firmNameController,
                          ),
                          const SizedBox(height: 14),

                          AppTextField(
                            label: 'Role / Title',
                            hintText: 'e.g. General Partner',
                            controller: _investorTitleController,
                          ),
                          const SizedBox(height: 14),

                          AppTextField(
                            label: 'Fund Size / Ticket Range',
                            hintText: 'e.g. \$50K - \$250K',
                            controller: _fundSizeController,
                          ),
                          const SizedBox(height: 14),

                          AppTextField(
                            label: 'Years Investing',
                            hintText: '8',
                            keyboardType: TextInputType.number,
                            controller: _yearsInvestingController,
                          ),
                          const SizedBox(height: 14),

                          AppTextField(
                            label: 'Investment Thesis Quote',
                            hintText: 'e.g. I back founders who deeply understand their market...',
                            controller: _thesisQuoteController,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Social Links (LinkedIn & X with strict validations, AngelList removed)
                        const Text(
                          'SOCIAL LINKS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 12),

                        _SocialInputRow(
                          label: 'Twitter / X',
                          hint: '@username or x.com/username',
                          badgeLetter: 'X',
                          badgeColor: Colors.black87,
                          controller: _twitterController,
                          errorText: _twitterError,
                          onChanged: (_) {
                            if (_twitterError != null) {
                              setState(() => _twitterError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 12),

                        _SocialInputRow(
                          label: 'LinkedIn',
                          hint: 'linkedin.com/in/username',
                          badgeLetter: 'in',
                          badgeColor: AppColors.linkedInAlt,
                          controller: _linkedInController,
                          errorText: _linkedInError,
                          onChanged: (_) {
                            if (_linkedInError != null) {
                              setState(() => _linkedInError = null);
                            }
                          },
                        ),

                        const SizedBox(height: 28),

                        AppButton(
                          text: 'Save Changes',
                          width: double.infinity,
                          height: 50,
                          isLoading: isSaving,
                          onPressed: () => _onSave(profile),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SocialInputRow extends StatelessWidget {
  final String label;
  final String hint;
  final String badgeLetter;
  final Color badgeColor;
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _SocialInputRow({
    required this.label,
    required this.hint,
    required this.badgeLetter,
    required this.badgeColor,
    required this.controller,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                badgeLetter,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                  errorText: errorText,
                  filled: true,
                  fillColor: AppColors.cardSurface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: errorText != null
                          ? AppColors.error
                          : AppColors.cardBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: errorText != null
                          ? AppColors.error
                          : AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: AppColors.error, width: 1),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: AppColors.error, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
