import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/countries.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/network_exceptions.dart';
import '../../../../core/services/dependency_injection.dart';
import '../../../../core/session/session_manager.dart';
import '../../../admin/data/models/admin_model.dart';
import '../../../auth/domain/entities/auth.dart' as auth;
import '../../domain/entities/interest_item.dart';
import '../../domain/entities/user_profile.dart';
import '../models/interest_item_model.dart';
import '../models/investor_preferences_model.dart';
import '../models/user_profile_model.dart';
import 'profile_dummy_data_source.dart';

class ProfileRemoteDataSourceImpl implements ProfileDataSource {
  final ApiClient apiClient;
  final auth.AuthUser? authUser;
  late final ProfileDummyDataSource _fallback;

  // Local settings & profile fields not yet stored on backend
  String _profileVisibility = 'Public';
  String _messagingFrom = 'Everyone';
  String _background = '';
  String _yearsInvesting = '';
  List<String> _dealTypes = const ['Equity', 'SAFE'];
  bool _openToCoInvesting = true;
  bool _advisoryRoles = true;
  bool _boardSeats = false;
  bool _notifyMatches = true;
  bool _notifyMessages = true;
  bool _privacyLoaded = false;

  ProfileRemoteDataSourceImpl({
    required this.apiClient,
    this.authUser,
  }) {
    _fallback = ProfileDummyDataSource(authUser: authUser);
    _loadPrivacySettings();
  }

  String get _privacyKeyPrefix {
    if (authUser != null && authUser!.email.isNotEmpty) {
      final safeEmail =
          authUser!.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      return 'fikraty_${safeEmail}_';
    }
    return 'fikraty_default_';
  }

  Future<void> _loadPrivacySettings() async {
    if (_privacyLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _profileVisibility =
          prefs.getString('${_privacyKeyPrefix}profileVisibility') ?? 'Public';
      _messagingFrom =
          prefs.getString('${_privacyKeyPrefix}messagingFrom') ?? 'Everyone';
      _background =
          prefs.getString('${_privacyKeyPrefix}background') ?? '';
      _yearsInvesting =
          prefs.getString('${_privacyKeyPrefix}yearsInvesting') ?? '';
      _dealTypes = prefs.getStringList('${_privacyKeyPrefix}dealTypes') ??
          const ['Equity', 'SAFE'];
      _openToCoInvesting =
          prefs.getBool('${_privacyKeyPrefix}openToCoInvesting') ?? true;
      _advisoryRoles =
          prefs.getBool('${_privacyKeyPrefix}advisoryRoles') ?? true;
      _boardSeats =
          prefs.getBool('${_privacyKeyPrefix}boardSeats') ?? false;
      _notifyMatches =
          prefs.getBool('${_privacyKeyPrefix}notifyMatches') ?? true;
      _notifyMessages =
          prefs.getBool('${_privacyKeyPrefix}notifyMessages') ?? true;
      _privacyLoaded = true;
    } catch (_) {}
  }

  Future<void> _savePrivacySettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          '${_privacyKeyPrefix}profileVisibility', _profileVisibility);
      await prefs.setString(
          '${_privacyKeyPrefix}messagingFrom', _messagingFrom);
      await prefs.setString(
          '${_privacyKeyPrefix}background', _background);
      await prefs.setString(
          '${_privacyKeyPrefix}yearsInvesting', _yearsInvesting);
      await prefs.setStringList(
          '${_privacyKeyPrefix}dealTypes', _dealTypes);
      await prefs.setBool(
          '${_privacyKeyPrefix}openToCoInvesting', _openToCoInvesting);
      await prefs.setBool(
          '${_privacyKeyPrefix}advisoryRoles', _advisoryRoles);
      await prefs.setBool(
          '${_privacyKeyPrefix}boardSeats', _boardSeats);
      await prefs.setBool(
          '${_privacyKeyPrefix}notifyMatches', _notifyMatches);
      await prefs.setBool(
          '${_privacyKeyPrefix}notifyMessages', _notifyMessages);
    } catch (_) {}
  }

  @override
  Future<UserProfileModel> getProfile({UserRole? role}) async {
    await _loadPrivacySettings();
    try {
      final res = await apiClient.get('/api/profiles/me');
      final data = res is Map<String, dynamic> ? res['data'] : null;

      if (data is Map<String, dynamic>) {
        final userId = data['userId']?.toString() ?? authUser?.id ?? '1';
        final fullName = (data['fullName'] as String?)?.trim().isNotEmpty == true
            ? (data['fullName'] as String).trim()
            : (authUser?.profile.fullName.isNotEmpty == true
                ? authUser!.profile.fullName
                : (authUser?.email.split('@').first ?? ''));
        final title = (data['headline'] as String?)?.trim().isNotEmpty == true
            ? (data['headline'] as String).trim()
            : ((data['title'] as String?)?.trim().isNotEmpty == true
                ? (data['title'] as String).trim()
                : (authUser?.profile.professionalTitle?.isNotEmpty == true
                    ? authUser!.profile.professionalTitle!
                    : 'Founder'));

        final rawBio = data['bio'] as String?;
        final rawBackground = (data['background'] as String?)?.trim() ?? '';
        final rawLocation = data['location'] as String?;
        final rawWebsite = data['websiteUrl'] as String?;
        final rawLinkedIn = data['linkedinUrl'] as String?;
        final rawTwitter = data['twitterUrl'] as String?;

        final bio = (rawBio?.trim().isNotEmpty == true)
            ? rawBio!.trim()
            : (authUser?.profile.bio ?? '');
        final location = (rawLocation?.trim().isNotEmpty == true)
            ? rawLocation!.trim()
            : (authUser?.profile.location ?? (authUser?.profile.cityCode ?? ''));
        final website = (rawWebsite?.trim().isNotEmpty == true)
            ? rawWebsite!.trim()
            : (authUser?.profile.websiteUrl ?? '');
        final linkedIn = (rawLinkedIn?.trim().isNotEmpty == true)
            ? rawLinkedIn!.trim()
            : (authUser?.profile.linkedinUrl ?? '');
        final twitter = (rawTwitter?.trim().isNotEmpty == true)
            ? rawTwitter!.trim()
            : (authUser?.profile.twitterUrl ?? '');
        final avatarUrl = (data['avatarUrl'] as String?) ?? '';
        final coverUrl = (data['coverUrl'] as String?) ?? '';
        final expertise = (data['expertiseTags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            (authUser?.profile.expertise ?? const <String>[]);

        // If backend database didn't have location yet, sync sign up data into database
        if ((rawLocation == null || rawLocation.trim().isEmpty) && location.trim().isNotEmpty) {
          try {
            await apiClient.put('/api/profiles/me', data: {
              'fullName': fullName,
              'headline': title,
              'title': title,
              'bio': bio,
              'location': location,
              'websiteUrl': website,
              'linkedinUrl': linkedIn,
              'twitterUrl': twitter,
              'expertiseTags': expertise,
            });
          } catch (_) {}
        }

        final effectiveAuthRole = authUser?.role ??
            (sl.isRegistered<SessionManager>()
                ? sl<SessionManager>().cachedUser?.role
                : null);

        final activeRole = role ??
            (effectiveAuthRole == auth.UserRole.investor
                ? UserRole.investor
                : UserRole.entrepreneur);

        // Check if user has an active startup in DB (only for entrepreneurs)
        String companyName = '';
        String industry = '';
        String companyStage = '';
        int views = 0;
        int followers = 0;
        int investorInterests = 0;

        if (activeRole == UserRole.entrepreneur) {
          try {
            final stRes = await apiClient.get('/api/startups/my');
            final stData = stRes is Map<String, dynamic> ? stRes['data'] : null;
            final items = stData is Map<String, dynamic>
                ? (stData['items'] as List<dynamic>?)
                : null;
            if (items != null && items.isNotEmpty) {
              final first = items.first as Map<String, dynamic>;
              companyName = first['name'] as String? ?? '';
              industry = first['industryName'] as String? ?? '';
              companyStage = first['stageName'] as String? ?? '';
            }
          } catch (_) {}

          // Fetch real analytics counts from DB
          try {
            final anRes = await apiClient.get('/api/analytics/founder');
            final anData = anRes is Map<String, dynamic> ? anRes['data'] : null;
            if (anData is Map<String, dynamic>) {
              views = (anData['profileViewsCount'] as num?)?.toInt() ?? 0;
              followers = (anData['totalFollowersCount'] as num?)?.toInt() ?? 0;
              investorInterests =
                  (anData['investorInterestsCount'] as num?)?.toInt() ?? 0;
            }
          } catch (_) {}
        }

        // Fetch Investor profile fields when logged in as Investor
        String firmName = '';
        String fundSize = '';
        String yearsInvesting = '';
        String thesisQuote = '';
        if (activeRole == UserRole.investor) {
          try {
            final invRes = await apiClient.get('/api/profiles/investor');
            final invData =
                invRes is Map<String, dynamic> ? invRes['data'] : null;
            if (invData is Map<String, dynamic>) {
              firmName = (invData['firmName'] as String?)?.trim() ?? '';
              yearsInvesting =
                  (invData['yearsInvesting'] as String?)?.trim() ?? '';
              thesisQuote = ((invData['thesis'] as String?)?.trim().isNotEmpty == true
                      ? (invData['thesis'] as String).trim()
                      : (invData['bio'] as String?)?.trim()) ??
                  '';
              final minT = (invData['minTicketSize'] as num?)?.toDouble();
              final maxT = (invData['maxTicketSize'] as num?)?.toDouble();
              if (minT != null && minT > 0) {
                final minLbl = _formatTicketAmount(minT);
                final maxLbl = (maxT != null && maxT > 0)
                    ? _formatTicketAmount(maxT)
                    : null;
                fundSize = maxLbl != null ? '$minLbl - $maxLbl' : '$minLbl+';
              }
            }
          } catch (_) {}
          if (thesisQuote.isEmpty) {
            thesisQuote = authUser?.investor?.thesis ?? '';
          }
          if (firmName.isEmpty) {
            firmName = authUser?.investor?.firmName ?? '';
          }
        }

        bool isVerified = false;
        String verificationBadge = '';
        final List<ProfileDocument> verificationDocuments = [];

        try {
          // If user has a pending National ID document selected during Signup, auto-upload it once authenticated
          if (!kIsWeb) {
            String? pendingDocPath = authUser?.profile.idDocumentUrl;
            String? pendingDocName = authUser?.profile.idDocumentName;
            if ((pendingDocPath == null || pendingDocPath.isEmpty) &&
                sl.isRegistered<SessionManager>()) {
              pendingDocPath = sl<SessionManager>().pendingInvestorDocPath;
              pendingDocName = sl<SessionManager>().pendingInvestorDocName;
            }

            if (pendingDocPath != null &&
                pendingDocPath.isNotEmpty &&
                File(pendingDocPath).existsSync()) {
              final checkRes = await apiClient.get(
                '/api/verifications/status',
                queryParameters: {'scope': 'user'},
              );
              final checkData =
                  checkRes is Map<String, dynamic> ? checkRes['data'] : null;
              final currentSt = (checkData is Map<String, dynamic>
                      ? (checkData['userVerificationStatus'] as String?)
                      : null)
                  ?.toLowerCase();

              if (currentSt == null || currentSt == 'unverified') {
                try {
                  final fileObj = File(pendingDocPath);
                  final fileName = pendingDocName ??
                      pendingDocPath.split(RegExp(r'[\\/]')).last;
                  final formData = FormData.fromMap({
                    'DocumentType': 'GovernmentId',
                    'Notes': 'National ID uploaded from Signup',
                    'documents': await MultipartFile.fromFile(
                      fileObj.path,
                      filename: fileName,
                    ),
                  });
                  await apiClient.post('/api/verifications/submit',
                      data: formData);
                  if (sl.isRegistered<SessionManager>()) {
                    await sl<SessionManager>().clearPendingInvestorDocument();
                  }
                } catch (_) {
                  // Preserve pending document in SessionManager for retry
                }
              } else if (currentSt == 'pending' ||
                  currentSt == 'underreview' ||
                  currentSt == 'approved') {
                // A request already exists on the backend; the signup copy is
                // no longer needed and must not be re-submitted later.
                if (sl.isRegistered<SessionManager>()) {
                  await sl<SessionManager>().clearPendingInvestorDocument();
                }
              }
            }
          }

          final verRes = await apiClient.get(
            '/api/verifications/status',
            queryParameters: {'scope': 'user'},
          );
          final verData =
              verRes is Map<String, dynamic> ? verRes['data'] : null;
          if (verData is Map<String, dynamic>) {
            final parsedStatus = VerificationStatusModel.fromJson(verData);
            final st = parsedStatus.userVerificationStatus
                .toLowerCase()
                .replaceAll('_', '');

            if (st == 'verified' || st == 'approved') {
              isVerified = true;
              verificationBadge = activeRole == UserRole.investor
                  ? 'Verified Investor'
                  : 'Verified Founder';
            } else if (st == 'pending' || st == 'underreview') {
              verificationBadge = 'Verification Pending';
            } else if (st == 'rejected') {
              verificationBadge = 'Verification Rejected';
            }

            for (final doc in parsedStatus.documents) {
              final rawDocType = doc.docType;
              final cleanDocType = rawDocType.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
              String semanticType = 'id_verification';
              if (cleanDocType.contains('certificate')) {
                semanticType = 'professional_certificate';
              } else if (cleanDocType.contains('evidence') || cleanDocType.contains('experience')) {
                semanticType = 'supporting_evidence';
              } else if (cleanDocType.contains('passport')) {
                semanticType = 'passport';
              }

              verificationDocuments.add(
                ProfileDocument(
                  id: doc.id.toString(),
                  name: doc.fileName ?? '$rawDocType #${doc.id}',
                  size: doc.status,
                  uploadDate: 'Verified',
                  path: doc.downloadUrl,
                  type: semanticType,
                ),
              );
            }
          }
        } catch (_) {}

        return UserProfileModel(
          id: userId,
          role: activeRole,
          fullName: fullName,
          title: title,
          companyName: companyName,
          bio: bio,
          background: rawBackground.isNotEmpty ? rawBackground : _background,
          location: location,
          country: AppCountries.resolve(
            location,
            AppCountries.resolve(
                authUser?.profile.cityCode, AppCountries.findByCode('EG')),
          ),
          photoUrl: avatarUrl,
          coverUrl: coverUrl,
          website: website,
          linkedIn: linkedIn,
          twitter: twitter,
          angelList: '',
          expertise: expertise,
          industry: industry,
          companyStage: companyStage,
          firmName: firmName,
          fundSize: fundSize,
          yearsInvesting:
              yearsInvesting.isNotEmpty ? yearsInvesting : _yearsInvesting,
          thesisQuote: thesisQuote,
          isVerified: isVerified,
          verificationBadge: verificationBadge,
          followersCount: followers,
          followingCount: 0,
          investorInterestCount: investorInterests,
          profileViews: views,
          email: authUser?.email ?? '',
          phone: authUser?.phone ?? '',
          profileVisibility: _profileVisibility,
          messagingFrom: _messagingFrom,
          posts: const [],
          portfolioStartups: const [],
          documents: verificationDocuments,
        );
      }
    } catch (_) {}

    return _fallback.getProfile(role: role);
  }

  @override
  Future<String> uploadAvatar(File file) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });
      final res = await apiClient.post('/api/profiles/avatar', data: formData);
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is Map<String, dynamic> && data['avatarUrl'] is String) {
        return data['avatarUrl'] as String;
      }
    } catch (_) {}
    return _fallback.uploadAvatar(file);
  }

  @override
  Future<String> uploadCover(File file) async {
    try {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });
      final res = await apiClient.post('/api/profiles/cover', data: formData);
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is Map<String, dynamic> && data['coverUrl'] is String) {
        return data['coverUrl'] as String;
      }
    } catch (_) {}
    return _fallback.uploadCover(file);
  }

  @override
  Future<UserProfileModel> updateProfile(UserProfileModel profile) async {
    // Persist local-only fields & privacy settings before the API round-trip
    if (profile.profileVisibility != 'Public' ||
        _profileVisibility != 'Public') {
      _profileVisibility = profile.profileVisibility;
    }
    if (profile.messagingFrom != 'Everyone' ||
        _messagingFrom != 'Everyone') {
      _messagingFrom = profile.messagingFrom;
    }
    _background = profile.background;
    _yearsInvesting = profile.yearsInvesting;
    await _savePrivacySettings();

    try {
      String resolvedPhotoUrl = profile.photoUrl;
      String resolvedCoverUrl = profile.coverUrl;

      if (!kIsWeb && resolvedPhotoUrl.isNotEmpty && File(resolvedPhotoUrl).existsSync()) {
        try {
          final uploadedAvatar = await uploadAvatar(File(resolvedPhotoUrl));
          if (uploadedAvatar.isNotEmpty) {
            resolvedPhotoUrl = uploadedAvatar;
          }
        } catch (_) {}
      }

      if (!kIsWeb && resolvedCoverUrl.isNotEmpty && File(resolvedCoverUrl).existsSync()) {
        try {
          final uploadedCover = await uploadCover(File(resolvedCoverUrl));
          if (uploadedCover.isNotEmpty) {
            resolvedCoverUrl = uploadedCover;
          }
        } catch (_) {}
      }

      final payload = {
        'fullName': profile.fullName,
        'headline': profile.title,
        'title': profile.title,
        'bio': profile.bio,
        'background': profile.background,
        'location': profile.location,
        'websiteUrl': profile.website,
        'linkedinUrl': profile.linkedIn,
        'twitterUrl': profile.twitter,
        'expertiseTags': profile.expertise,
      };

      await apiClient.put('/api/profiles/me', data: payload);

      if (profile.role == UserRole.investor) {
        try {
          final investorPayload = <String, dynamic>{
            'firmName': profile.firmName,
            'thesis': profile.thesisQuote,
            'title': profile.title,
            'bio': profile.bio,
            'location': profile.location,
            'yearsInvesting': profile.yearsInvesting,
            'linkedInUrl': profile.linkedIn,
          };

          if (profile.fundSize.trim().isNotEmpty) {
            final parts = profile.fundSize
                .split(RegExp(r'[-–—]|to', caseSensitive: false))
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList();
            if (parts.isNotEmpty) {
              final minT = _parseTicketAmount(parts.first);
              final maxT =
                  parts.length > 1 ? _parseTicketAmount(parts[1]) : 0.0;
              if (minT > 0) {
                investorPayload['minTicketSize'] = minT;
                if (maxT >= minT) {
                  investorPayload['maxTicketSize'] = maxT;
                }
              }
            }
          }

          await apiClient.put('/api/profiles/investor', data: investorPayload);
        } catch (_) {}
      }

      // For investor: if any verification document type was removed from profile.documents, delete it from backend
      if (profile.role == UserRole.investor) {
        final remainingTypes = profile.documents.map((d) {
          final t = d.type.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
          if (t.contains('certificate')) return 'ProfessionalCertificate';
          if (t.contains('evidence') || t.contains('experience')) return 'SupportingEvidence';
          if (t.contains('passport')) return 'Passport';
          return 'GovernmentId';
        }).toSet();

        const allPossibleTypes = [
          'GovernmentId',
          'Passport',
          'ProfessionalCertificate',
          'SupportingEvidence',
        ];

        for (final possibleType in allPossibleTypes) {
          if (!remainingTypes.contains(possibleType)) {
            try {
              await apiClient.delete('/api/verifications/documents/type/$possibleType');
            } catch (_) {}
          }
        }
      } else {
        // For founder: supports 2 document types: GovernmentId and Passport
        final remainingTypes = profile.documents.map((d) {
          final t = d.type.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
          if (t.contains('passport')) return 'Passport';
          return 'GovernmentId';
        }).toSet();

        const founderPossibleTypes = [
          'GovernmentId',
          'Passport',
        ];

        for (final possibleType in founderPossibleTypes) {
          if (!remainingTypes.contains(possibleType)) {
            try {
              await apiClient.delete('/api/verifications/documents/type/$possibleType');
            } catch (_) {}
          }
        }
      }

      // Sync any newly picked/replaced document to the backend verification endpoint
      for (final doc in profile.documents) {
        final isNewLocalDoc = (doc.bytes != null && doc.bytes!.isNotEmpty) ||
            (!doc.path.startsWith('/api/') && doc.path.isNotEmpty);
        if (isNewLocalDoc) {
          await uploadDocument(doc);
        }
      }

      final refreshed = await getProfile(role: profile.role);
      await _fallback.updateProfile(refreshed);
      return refreshed;
    } on ApiException {
      rethrow;
    } catch (_) {
      return _fallback.updateProfile(profile);
    }
  }

  @override
  Future<UserProfileModel> switchRole(UserRole newRole) =>
      _fallback.switchRole(newRole);

  @override
  Future<UserProfileModel> updateUserCountry(Country country) =>
      _fallback.updateUserCountry(country);

  @override
  Future<UserProfileModel> addPost(String text) => _fallback.addPost(text);

  @override
  Future<UserProfileModel> togglePostLike(int postId) =>
      _fallback.togglePostLike(postId);

  @override
  Future<UserProfileModel> uploadDocument(ProfileDocument document) async {
    final hasBytes = document.bytes != null && document.bytes!.isNotEmpty;
    final hasLocalFile = !kIsWeb &&
        document.path.isNotEmpty &&
        File(document.path).existsSync();

    if (hasBytes || hasLocalFile) {
      // Real verification upload: never mask a failure with local dummy data.
      final fileName = document.name.isNotEmpty
          ? document.name
          : (hasLocalFile
              ? document.path.split(RegExp(r'[\\/]')).last
              : 'National_ID.jpg');
      final MultipartFile multipartFile = hasBytes
          ? MultipartFile.fromBytes(document.bytes!, filename: fileName)
          : await MultipartFile.fromFile(document.path, filename: fileName);
      String docType = 'GovernmentId';
      final cleanType = document.type.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
      if (cleanType.contains('certificate') || document.id.contains('certificate')) {
        docType = 'ProfessionalCertificate';
      } else if (cleanType.contains('evidence') || cleanType.contains('experience') || document.id.contains('evidence')) {
        docType = 'SupportingEvidence';
      } else if (cleanType.contains('passport') || document.id.contains('passport')) {
        docType = 'Passport';
      }

      final formData = FormData.fromMap({
        'DocumentType': docType,
        'Notes': 'Uploaded from Profile (${document.name})',
        'documents': multipartFile,
      });
      await apiClient.post('/api/verifications/submit', data: formData);
      return await getProfile();
    }
    return _fallback.uploadDocument(document);
  }

  @override
  Future<UserProfileModel> removeDocument(String documentId) async {
    try {
      final docIdNum = int.tryParse(documentId);
      if (docIdNum != null) {
        await apiClient.delete('/api/verifications/documents/$docIdNum');
      } else {
        await apiClient.delete('/api/verifications/documents/type/$documentId');
      }
    } catch (_) {}
    final refreshed = await getProfile();
    await _fallback.updateProfile(refreshed);
    return refreshed;
  }

  static String _formatTicketAmount(double amount) {
    if (amount >= 1000000) {
      final m = amount / 1000000;
      return '\$${m == m.roundToDouble() ? m.toInt() : m.toStringAsFixed(1)}M';
    }
    if (amount >= 1000) {
      final k = amount / 1000;
      return '\$${k == k.roundToDouble() ? k.toInt() : k.toStringAsFixed(1)}K';
    }
    return '\$${amount.toInt()}';
  }

  static double _parseTicketAmount(String raw) {
    final upper = raw.trim().toUpperCase().replaceAll(r'$', '').replaceAll(',', '');
    if (upper.isEmpty) return 0;
    final numVal = double.tryParse(upper.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    if (upper.endsWith('M')) return numVal * 1000000;
    if (upper.endsWith('K')) return numVal * 1000;
    return numVal;
  }

  @override
  Future<InvestorPreferencesModel> getInvestorPreferences() async {
    await _loadPrivacySettings();
    try {
      final res = await apiClient.get('/api/profiles/investor');
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is Map<String, dynamic>) {
        final minTicket = (data['minTicketSize'] as num?)?.toDouble() ?? 0;
        final maxTicket = (data['maxTicketSize'] as num?)?.toDouble() ?? 0;
        final sectors = (data['preferredIndustries'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .where((s) => s.isNotEmpty)
                .toList() ??
            const <String>[];
        final countries = (data['preferredCountries'] as List<dynamic>?)
                ?.map((e) {
                  final str = e.toString().trim();
                  if (str == 'United Arab Emirates' || str == 'AE') return 'UAE';
                  return str;
                })
                .where((s) => s.isNotEmpty)
                .toList() ??
            const <String>[];
        final stages = (data['preferredStages'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .where((s) => s.isNotEmpty)
                .toList() ??
            const <String>[];
        final thesis = (data['thesis'] as String?)?.trim().isNotEmpty == true
            ? (data['thesis'] as String).trim()
            : ((data['bio'] as String?)?.trim() ?? '');

        final isCompleted = data['isOnboardingCompleted'] as bool? ?? true;
        final result = InvestorPreferencesModel(
          sectors: sectors,
          stages: stages,
          countries: countries,
          ticketMin: minTicket > 0 ? _formatTicketAmount(minTicket) : '',
          ticketMax: maxTicket > 0 ? _formatTicketAmount(maxTicket) : '',
          dealTypes: _dealTypes,
          investmentThesis: thesis,
          openToCoInvesting: _openToCoInvesting,
          advisoryRoles: _advisoryRoles,
          boardSeats: _boardSeats,
          notifyMatches: _notifyMatches,
          notifyMessages: _notifyMessages,
          isCompleted: isCompleted,
        );
        await _fallback.updateInvestorPreferences(result);
        return result;
      }
    } catch (_) {}
    return _fallback.getInvestorPreferences();
  }

  @override
  Future<InvestorPreferencesModel> updateInvestorPreferences(
      InvestorPreferencesModel preferences) async {
    _dealTypes = List<String>.from(preferences.dealTypes);
    _openToCoInvesting = preferences.openToCoInvesting;
    _advisoryRoles = preferences.advisoryRoles;
    _boardSeats = preferences.boardSeats;
    _notifyMatches = preferences.notifyMatches;
    _notifyMessages = preferences.notifyMessages;
    await _savePrivacySettings();
    try {
      final minVal = _parseTicketAmount(preferences.ticketMin);
      final maxVal = _parseTicketAmount(preferences.ticketMax);
      final payload = <String, dynamic>{
        'thesis': preferences.investmentThesis,
        'preferredIndustryCodes': preferences.sectors,
        'preferredCountryCodes': preferences.countries,
        'preferredStageCodes': preferences.stages,
      };
      if (minVal > 0) {
        payload['minTicketSize'] = minVal;
        if (maxVal >= minVal) {
          payload['maxTicketSize'] = maxVal;
        }
      } else if (maxVal > 0) {
        payload['maxTicketSize'] = maxVal;
      }
      await apiClient.put('/api/profiles/investor', data: payload);
      final refreshed = await getInvestorPreferences();
      await _fallback.updateInvestorPreferences(refreshed);
      return refreshed;
    } catch (_) {}
    return _fallback.updateInvestorPreferences(preferences);
  }

  @override
  Future<List<InterestItemModel>> getInterests({
    required UserRole role,
    required InterestDirection direction,
  }) =>
      _fallback.getInterests(role: role, direction: direction);

  @override
  Future<InterestItemModel> updateInterestStatus({
    required int interestId,
    required InterestStatus newStatus,
  }) =>
      _fallback.updateInterestStatus(
        interestId: interestId,
        newStatus: newStatus,
      );
}
