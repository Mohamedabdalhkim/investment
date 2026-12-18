import 'dart:io';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/dependency_injection.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/countries.dart';
import '../../../auth/domain/entities/auth.dart' as auth;
import '../../domain/entities/user_profile.dart';
import '../../domain/entities/interest_item.dart';
import '../models/user_profile_model.dart';
import '../models/investor_preferences_model.dart';
import '../models/interest_item_model.dart';

abstract class ProfileDataSource {
  Future<UserProfileModel> getProfile({UserRole? role});
  Future<UserProfileModel> updateProfile(UserProfileModel profile);
  Future<UserProfileModel> switchRole(UserRole newRole);
  Future<UserProfileModel> updateUserCountry(Country country);
  Future<UserProfileModel> addPost(String text);
  Future<UserProfileModel> togglePostLike(int postId);
  Future<UserProfileModel> uploadDocument(ProfileDocument document);
  Future<UserProfileModel> removeDocument(String documentId);
  Future<String> uploadAvatar(File file);
  Future<String> uploadCover(File file);
  Future<InvestorPreferencesModel> getInvestorPreferences();
  Future<InvestorPreferencesModel> updateInvestorPreferences(
      InvestorPreferencesModel preferences);
  Future<List<InterestItemModel>> getInterests({
    required UserRole role,
    required InterestDirection direction,
  });
  Future<InterestItemModel> updateInterestStatus({
    required int interestId,
    required InterestStatus newStatus,
  });
}

class ProfileDummyDataSource implements ProfileDataSource {
  UserRole _currentRole = UserRole.entrepreneur;
  final auth.AuthUser? authUser;

  late UserProfileModel _entrepreneurProfile;
  late UserProfileModel _investorProfile;
  late InvestorPreferencesModel _investorPreferences;
  late List<InterestItemModel> _interests;

  String get _userKeyPrefix {
    if (authUser != null && authUser!.email.isNotEmpty) {
      final safeEmail = authUser!.email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      return 'fikraty_${safeEmail}_';
    }
    return 'fikraty_default_';
  }

  String get _keyEntrepreneur => '${_userKeyPrefix}profile_entrepreneur';
  String get _keyInvestor => '${_userKeyPrefix}profile_investor';
  String get _keyPreferences => '${_userKeyPrefix}investor_preferences';
  String get _keyInterests => '${_userKeyPrefix}interests';

  ProfileDummyDataSource({this.authUser}) {
    if (authUser?.role == auth.UserRole.investor) {
      _currentRole = UserRole.investor;
    } else {
      _currentRole = UserRole.entrepreneur;
    }
    _initDefaultData();
    _loadFromPersistence();
  }

  void _initDefaultData() {
    final String entName = (authUser?.profile.fullName.isNotEmpty == true)
        ? authUser!.profile.fullName
        : (authUser?.email.split('@').first ?? '');
    final String entCompany = (authUser?.startup?.name.isNotEmpty == true)
        ? authUser!.startup!.name
        : '';
    final String entLocation = (authUser?.profile.location?.isNotEmpty == true)
        ? authUser!.profile.location!
        : (authUser?.profile.cityCode?.isNotEmpty == true
            ? authUser!.profile.cityCode!
            : '');
    final String entBio = (authUser?.profile.bio?.isNotEmpty == true)
        ? authUser!.profile.bio!
        : (authUser?.startup?.description?.isNotEmpty == true
            ? authUser!.startup!.description!
            : '');
    final String entTitle = (authUser?.profile.professionalTitle?.isNotEmpty == true)
        ? authUser!.profile.professionalTitle!
        : 'Founder';
    final String entEmail = (authUser?.email.isNotEmpty == true)
        ? authUser!.email
        : '';
    final String entPhone = (authUser?.phone?.isNotEmpty == true)
        ? authUser!.phone!
        : '';
    final String entIndustry = (authUser?.startup?.industry.label.isNotEmpty == true)
        ? authUser!.startup!.industry.label
        : '';
    final String entStage = (authUser?.startup?.stage.label.isNotEmpty == true)
        ? authUser!.startup!.stage.label
        : '';

    _entrepreneurProfile = UserProfileModel(
      id: authUser?.id ?? '1',
      role: UserRole.entrepreneur,
      fullName: entName,
      title: entTitle,
      companyName: entCompany,
      bio: entBio,
      background: '',
      location: entLocation,
      country: AppCountries.resolve(
        authUser?.profile.location ?? authUser?.profile.cityCode,
        AppCountries.findByCode('EG'),
      ),
      photoUrl: '',
      coverUrl: '',
      website: authUser?.startup?.websiteUrl ?? '',
      linkedIn: authUser?.profile.linkedinUrl ?? '',
      twitter: authUser?.profile.twitterUrl ?? '',
      angelList: '',
      expertise: authUser?.profile.expertise.isNotEmpty == true
          ? authUser!.profile.expertise
          : const [],
      industry: entIndustry,
      companyStage: entStage,
      isVerified: false,
      verificationBadge: '',
      followersCount: 0,
      followingCount: 0,
      investorInterestCount: 0,
      profileViews: 0,
      email: entEmail,
      phone: entPhone,
      profileVisibility: 'Public',
      messagingFrom: 'Everyone',
      posts: const [],
      portfolioStartups: const [],
      documents: const [],
    );

    final String invName = (authUser?.profile.fullName.isNotEmpty == true)
        ? authUser!.profile.fullName
        : (authUser?.email.split('@').first ?? '');
    final String invFirm = (authUser?.investor?.firmName?.isNotEmpty == true)
        ? authUser!.investor!.firmName!
        : '';
    final String invLocation = (authUser?.profile.location?.isNotEmpty == true)
        ? authUser!.profile.location!
        : (authUser?.profile.cityCode?.isNotEmpty == true
            ? authUser!.profile.cityCode!
            : '');
    final String invBio = (authUser?.profile.bio?.isNotEmpty == true)
        ? authUser!.profile.bio!
        : '';
    final String invTitle = (authUser?.profile.professionalTitle?.isNotEmpty == true)
        ? authUser!.profile.professionalTitle!
        : (invFirm.isNotEmpty ? 'Principal Â· $invFirm' : 'Investor');
    final String invEmail = (authUser?.email.isNotEmpty == true)
        ? authUser!.email
        : '';
    final String invPhone = (authUser?.phone?.isNotEmpty == true)
        ? authUser!.phone!
        : '';
    final String invThesis = (authUser?.investor?.thesis?.isNotEmpty == true)
        ? authUser!.investor!.thesis!
        : '';

    _investorProfile = UserProfileModel(
      id: authUser?.id ?? '2',
      role: UserRole.investor,
      fullName: invName,
      title: invTitle,
      companyName: invFirm,
      firmName: invFirm,
      fundSize: '',
      yearsInvesting: '',
      bio: invBio,
      background: '',
      location: invLocation,
      country: AppCountries.resolve(
        authUser?.profile.location ??
            authUser?.profile.cityCode ??
            (authUser?.investor?.preferredCountries.isNotEmpty == true
                ? authUser!.investor!.preferredCountries.first.label
                : null),
        AppCountries.findByCode('EG'),
      ),
      photoUrl: '',
      coverUrl: '',
      website: authUser?.profile.websiteUrl ?? '',
      linkedIn: authUser?.profile.linkedinUrl ?? '',
      twitter: authUser?.profile.twitterUrl ?? '',
      angelList: '',
      expertise: authUser?.profile.expertise.isNotEmpty == true
          ? authUser!.profile.expertise
          : const [],
      isVerified: false,
      verificationBadge: '',
      followersCount: 0,
      followingCount: 0,
      investorInterestCount: 0,
      portfolioCount: 0,
      totalDeployed: '',
      thesisQuote: invThesis,
      profileViews: 0,
      email: invEmail,
      phone: invPhone,
      profileVisibility: 'Public',
      messagingFrom: 'Everyone',
      posts: const [],
      portfolioStartups: const [],
      documents: const [],
    );

    final invPrefsSectors = (authUser?.investor != null && authUser!.investor!.preferredIndustries.isNotEmpty)
        ? authUser!.investor!.preferredIndustries.map((e) => e.label).toList()
        : const <String>[];
    final invPrefsStages = (authUser?.investor != null && authUser!.investor!.preferredStages.isNotEmpty)
        ? authUser!.investor!.preferredStages.map((e) => e.label).toList()
        : const <String>[];
    final invPrefsCountries = (authUser?.investor != null && authUser!.investor!.preferredCountries.isNotEmpty)
        ? authUser!.investor!.preferredCountries.map((e) => e.label).toList()
        : const <String>[];

    _investorPreferences = InvestorPreferencesModel(
      sectors: invPrefsSectors,
      stages: invPrefsStages,
      countries: invPrefsCountries,
      ticketMin: authUser?.investor?.ticketMin != null ? '${authUser!.investor!.ticketMin!.toInt()}K' : '',
      ticketMax: authUser?.investor?.ticketMax != null ? '${authUser!.investor!.ticketMax!.toInt()}K' : '',
      dealTypes: const ['Equity', 'SAFE'],
      investmentThesis: invThesis,
      openToCoInvesting: true,
      advisoryRoles: true,
      boardSeats: false,
      notifyMatches: true,
      notifyMessages: true,
      isCompleted: true,
    );

    _interests = const [];
  }

  Future<void> _loadFromPersistence() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final entJson = prefs.getString(_keyEntrepreneur);
      if (entJson != null) {
        final lower = entJson.toLowerCase();
        if (lower.contains('novamed') ||
            lower.contains('stanford') ||
            lower.contains('sarah') || lower.contains('isverified') ||
            entJson.contains('1240') || entJson.contains('2840')) {
          await prefs.remove(_keyEntrepreneur);
        } else {
          _entrepreneurProfile =
              UserProfileModel.fromMap(jsonDecode(entJson) as Map<String, dynamic>);
        }
      }

      final invJson = prefs.getString(_keyInvestor);
      if (invJson != null) {
        final lower = invJson.toLowerCase();
        if (lower.contains('wamda') ||
            lower.contains('omar khalil') ||
            invJson.contains('3400')) {
          await prefs.remove(_keyInvestor);
        } else {
          _investorProfile =
              UserProfileModel.fromMap(jsonDecode(invJson) as Map<String, dynamic>);
        }
      }

      final prefJson = prefs.getString(_keyPreferences);
      if (prefJson != null) {
        _investorPreferences = InvestorPreferencesModel.fromMap(
            jsonDecode(prefJson) as Map<String, dynamic>);
      }

      final interestsJson = prefs.getString(_keyInterests);
      if (interestsJson != null) {
        final List<dynamic> list = jsonDecode(interestsJson) as List<dynamic>;
        _interests = list
            .map((e) => InterestItemModel.fromMap(e as Map<String, dynamic>))
            .toList();
      }

      if (authUser != null) {
        if (authUser!.role == auth.UserRole.entrepreneur) {
          _entrepreneurProfile = UserProfileModel.fromEntity(_entrepreneurProfile.copyWith(
            id: authUser!.id,
            fullName: authUser!.profile.fullName.isNotEmpty
                ? authUser!.profile.fullName
                : _entrepreneurProfile.fullName,
            email: authUser!.email.isNotEmpty ? authUser!.email : _entrepreneurProfile.email,
            phone: authUser!.phone ?? _entrepreneurProfile.phone,
            companyName: authUser!.startup?.name.isNotEmpty == true
                ? authUser!.startup!.name
                : _entrepreneurProfile.companyName,
            title: authUser!.profile.professionalTitle ?? _entrepreneurProfile.title,
            bio: authUser!.profile.bio ?? _entrepreneurProfile.bio,
            location: authUser!.profile.location ?? _entrepreneurProfile.location,
            country: AppCountries.resolve(
              authUser!.profile.location ?? authUser!.profile.cityCode,
              _entrepreneurProfile.country,
            ),
            industry: authUser!.startup?.industry.label ?? _entrepreneurProfile.industry,
            companyStage: authUser!.startup?.stage.label ?? _entrepreneurProfile.companyStage,
          ));
        } else {
          _investorProfile = UserProfileModel.fromEntity(_investorProfile.copyWith(
            id: authUser!.id,
            fullName: authUser!.profile.fullName.isNotEmpty
                ? authUser!.profile.fullName
                : _investorProfile.fullName,
            email: authUser!.email.isNotEmpty ? authUser!.email : _investorProfile.email,
            phone: authUser!.phone ?? _investorProfile.phone,
            firmName: authUser!.investor?.firmName ?? _investorProfile.firmName,
            companyName: authUser!.investor?.firmName ?? _investorProfile.companyName,
            title: authUser!.profile.professionalTitle ?? _investorProfile.title,
            bio: authUser!.profile.bio ?? _investorProfile.bio,
            location: authUser!.profile.location ?? _investorProfile.location,
            country: AppCountries.resolve(
              authUser!.profile.location ??
                  authUser!.profile.cityCode ??
                  (authUser!.investor?.preferredCountries.isNotEmpty == true
                      ? authUser!.investor!.preferredCountries.first.label
                      : null),
              _investorProfile.country,
            ),
            thesisQuote: authUser!.investor?.thesis ?? _investorProfile.thesisQuote,
          ));
        }
      }
    } catch (_) {
      // Graceful fallback to default in-memory state
    }
  }

  Future<void> _saveToPersistence() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _keyEntrepreneur, jsonEncode(_entrepreneurProfile.toMap()));
      await prefs.setString(
          _keyInvestor, jsonEncode(_investorProfile.toMap()));
      await prefs.setString(
          _keyPreferences, jsonEncode(_investorPreferences.toMap()));
      await prefs.setString(
          _keyInterests,
          jsonEncode(_interests.map((e) => e.toMap()).toList()));
    } catch (_) {}
  }

  @override
  Future<UserProfileModel> getProfile({UserRole? role}) async {
    final targetRole = role ?? _currentRole;

    if (sl.isRegistered<ApiClient>()) {
      try {
        final res = await sl<ApiClient>().get('/api/profiles/me');
        final data = res is Map<String, dynamic> ? res['data'] : null;
        if (data is Map<String, dynamic>) {
          final fullName = (data['fullName'] ?? data['FullName']) as String? ?? '';
          final title = (data['title'] ?? data['Title']) as String? ?? '';
          final bio = (data['bio'] ?? data['Bio']) as String? ?? '';
          final loc = (data['location'] ?? data['Location']) as String? ?? '';
          final web = (data['websiteUrl'] ?? data['WebsiteUrl']) as String? ?? '';
          final li = (data['linkedinUrl'] ?? data['LinkedinUrl']) as String? ?? '';
          final tw = (data['twitterUrl'] ?? data['TwitterUrl']) as String? ?? '';
          final tagsRaw = (data['expertiseTags'] ?? data['ExpertiseTags']) as List<dynamic>?;
          final tags = tagsRaw?.map((e) => e.toString()).toList() ?? <String>[];

          // Fetch real startup name
          String startupName = '';
          try {
            final stRes = await sl<ApiClient>().get('/api/startups/my');
            final stData = stRes is Map<String, dynamic> ? stRes['data'] : null;
            final items = stData is Map<String, dynamic> ? (stData['items'] as List<dynamic>?) : null;
            if (items != null && items.isNotEmpty) {
              final first = items.first as Map<String, dynamic>;
              startupName = (first['name'] ?? first['Name']) as String? ?? '';
            }
          } catch (_) {}

          if (targetRole == UserRole.entrepreneur) {
            _entrepreneurProfile = UserProfileModel.fromEntity(_entrepreneurProfile.copyWith(
              fullName: fullName.isNotEmpty ? fullName : _entrepreneurProfile.fullName,
              title: title.isNotEmpty ? title : _entrepreneurProfile.title,
              bio: bio.isNotEmpty ? bio : _entrepreneurProfile.bio,
              location: loc.isNotEmpty ? loc : _entrepreneurProfile.location,
              website: web,
              linkedIn: li,
              twitter: tw,
              expertise: tags,
              companyName: startupName,
              followersCount: 0,
              followingCount: 0,
              investorInterestCount: 0,
              profileViews: 0,
              posts: const [],
              documents: const [],
            ));
            return _entrepreneurProfile;
          } else {
            _investorProfile = UserProfileModel.fromEntity(_investorProfile.copyWith(
              fullName: fullName.isNotEmpty ? fullName : _investorProfile.fullName,
              title: title.isNotEmpty ? title : _investorProfile.title,
              bio: bio.isNotEmpty ? bio : _investorProfile.bio,
              location: loc.isNotEmpty ? loc : _investorProfile.location,
              website: web,
              linkedIn: li,
              twitter: tw,
              expertise: tags,
              followersCount: 0,
              followingCount: 0,
              investorInterestCount: 0,
              profileViews: 0,
              posts: const [],
              documents: const [],
            ));
            return _investorProfile;
          }
        }
      } catch (_) {}
    }

    return targetRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;
  }

  @override
  Future<UserProfileModel> updateProfile(UserProfileModel profile) async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (profile.role == UserRole.entrepreneur) {
      _entrepreneurProfile = profile;
    } else {
      _investorProfile = profile;
    }
    await _saveToPersistence();

    // Dev 2 Backend Persistence
    if (sl.isRegistered<ApiClient>()) {
      try {
        await sl<ApiClient>().put(
          '/api/profiles/me',
          data: {
            'fullName': profile.fullName,
            'title': profile.title,
            'bio': profile.bio,
            'location': profile.location,
            'websiteUrl': profile.website,
            'linkedinUrl': profile.linkedIn,
            'twitterUrl': profile.twitter,
            'expertiseTags': profile.expertise,
          },
        );
      } catch (_) {}
    }

    return profile;
  }

  @override
  Future<UserProfileModel> switchRole(UserRole newRole) async {
    await Future.delayed(const Duration(milliseconds: 150));
    _currentRole = newRole;
    return getProfile(role: newRole);
  }

  @override
  Future<UserProfileModel> updateUserCountry(Country country) async {
    final active = _currentRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;

    final updated = UserProfileModel.fromEntity(
      active.copyWith(
        country: country,
        location: '${active.location.split(',').first.trim()}, ${country.name}',
      ),
    );
    return updateProfile(updated);
  }

  @override
  Future<UserProfileModel> addPost(String text) async {
    final active = _currentRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;

    final newPost = UserPost(
      id: DateTime.now().millisecondsSinceEpoch,
      text: text,
      likes: 0,
      time: 'Just now',
      isLikedByMe: false,
    );

    final updatedPosts = [newPost, ...active.posts];
    final updated = UserProfileModel.fromEntity(
      active.copyWith(posts: updatedPosts),
    );
    return updateProfile(updated);
  }

  @override
  Future<UserProfileModel> togglePostLike(int postId) async {
    final active = _currentRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;

    final updatedPosts = active.posts.map((post) {
      if (post.id == postId) {
        final isLiked = !post.isLikedByMe;
        final newLikes = isLiked ? post.likes + 1 : (post.likes > 0 ? post.likes - 1 : 0);
        return post.copyWith(isLikedByMe: isLiked, likes: newLikes);
      }
      return post;
    }).toList();

    final updated = UserProfileModel.fromEntity(
      active.copyWith(posts: updatedPosts),
    );
    return updateProfile(updated);
  }

  @override
  Future<UserProfileModel> uploadDocument(ProfileDocument document) async {
    final active = _currentRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;

    final updatedDocs = [document, ...active.documents];
    final updated = UserProfileModel.fromEntity(
      active.copyWith(documents: updatedDocs),
    );
    return updateProfile(updated);
  }

  @override
  Future<String> uploadAvatar(File file) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final path = 'files/avatars/$fileName';
    final active = _currentRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;
    final updated = UserProfileModel.fromEntity(active.copyWith(photoUrl: path));
    await updateProfile(updated);
    return path;
  }

  @override
  Future<String> uploadCover(File file) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final path = 'files/covers/$fileName';
    final active = _currentRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;
    final updated = UserProfileModel.fromEntity(active.copyWith(coverUrl: path));
    await updateProfile(updated);
    return path;
  }

  @override
  Future<UserProfileModel> removeDocument(String documentId) async {
    final active = _currentRole == UserRole.entrepreneur
        ? _entrepreneurProfile
        : _investorProfile;

    final updatedDocs =
        active.documents.where((d) => d.id != documentId).toList();
    final updated = UserProfileModel.fromEntity(
      active.copyWith(documents: updatedDocs),
    );
    return updateProfile(updated);
  }

  @override
  Future<InvestorPreferencesModel> getInvestorPreferences() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _investorPreferences;
  }

  @override
  Future<InvestorPreferencesModel> updateInvestorPreferences(
      InvestorPreferencesModel preferences) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _investorPreferences = preferences;
    await _saveToPersistence();
    return _investorPreferences;
  }

  @override
  Future<List<InterestItemModel>> getInterests({
    required UserRole role,
    required InterestDirection direction,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (role == UserRole.entrepreneur) {
      return _interests
          .where((i) =>
              (direction == InterestDirection.received && i.id < 100) ||
              (direction == InterestDirection.sent &&
                  i.id >= 100 &&
                  i.id < 200))
          .toList();
    } else {
      return _interests
          .where((i) =>
              (direction == InterestDirection.received &&
                  i.id >= 200 &&
                  i.id < 300) ||
              (direction == InterestDirection.sent && i.id >= 300))
          .toList();
    }
  }

  @override
  Future<InterestItemModel> updateInterestStatus({
    required int interestId,
    required InterestStatus newStatus,
  }) async {
    await Future.delayed(const Duration(milliseconds: 150));
    final index = _interests.indexWhere((i) => i.id == interestId);
    if (index != -1) {
      final updated = InterestItemModel.fromEntity(
        _interests[index].copyWith(status: newStatus),
      );
      _interests[index] = updated;
      return updated;
    }
    throw Exception('Interest item with id $interestId not found');
  }
}
