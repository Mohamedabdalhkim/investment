import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/network_exceptions.dart';
import '../../../../core/session/session_manager.dart';
import '../../domain/entities/auth.dart';
import '../models/auth_model.dart';
import '../models/auth_response_model.dart';
import 'auth_remote_data_source.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl({
    required this.apiClient,
    required this.sessionManager,
  });

  final ApiClient apiClient;
  final SessionManager sessionManager;

  @override
  Future<AuthUser> signIn(String email, String password) async {
    try {
      final response = await apiClient.post(
        ApiConstants.authLogin,
        data: {
          'email': email.trim(),
          'password': password,
          'deviceInfo': 'Flutter Client',
        },
      );

      final authResponse = AuthResponseModel.fromJson(
        response as Map<String, dynamic>,
      );

      await sessionManager.saveSession(
        accessToken: authResponse.accessToken,
        refreshToken: authResponse.refreshToken,
        user: authResponse.user,
      );

      return authResponse.user;
    } on ApiException catch (e) {
      throw AuthDataException(
        e.message,
        statusCode: e.statusCode,
        fieldErrors: e.fieldErrors,
        lockedUntil: e.lockedUntil,
      );
    } catch (e) {
      throw AuthDataException(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<AuthUser> signUp(RegistrationData data) async {
    try {
      final isAlreadyRegistered = sessionManager.isAuthenticated &&
          sessionManager.cachedUser?.email.trim().toLowerCase() ==
              data.email.trim().toLowerCase();

      late final AuthUser initialUser;

      if (!isAlreadyRegistered) {
        final roleNumber = data.role == UserRole.entrepreneur ? 1 : 2;

        final response = await apiClient.post(
          ApiConstants.authRegister,
          data: {
            'email': data.email.trim(),
            'password': data.password,
            'confirmPassword': data.password,
            'fullName': data.profile.fullName.trim(),
            'phone': data.phone?.trim(),
            'role': roleNumber,
          },
        );

        final authResponse = AuthResponseModel.fromJson(
          response as Map<String, dynamic>,
        );

        initialUser = AuthUser(
          id: authResponse.user.id,
          email: authResponse.user.email,
          role: authResponse.user.role,
          phone: authResponse.user.phone,
          accountStatus: authResponse.user.accountStatus,
          emailConfirmed: authResponse.user.emailConfirmed,
          profile: data.profile,
          startup: data.startup,
          investor: data.investor,
        );

        await sessionManager.saveSession(
          accessToken: authResponse.accessToken,
          refreshToken: authResponse.refreshToken,
          user: initialUser,
        );
      } else {
        initialUser = sessionManager.cachedUser!;
      }

      // Cache pending business profile for fallback
      final apiJson = RegistrationRequestModel(data).toApiJson();
      final startupMap = apiJson['startup'] as Map<String, dynamic>?;
      final investorMap = apiJson['investor_profile'] as Map<String, dynamic>?;
      if (startupMap != null || investorMap != null) {
        await sessionManager.savePendingProfileData(
          startupJson: startupMap != null ? jsonEncode(startupMap) : null,
          investorJson: investorMap != null ? jsonEncode(investorMap) : null,
        );
      }

      // Persist onboarding data to backend completion endpoint
      try {
        if (data.role == UserRole.entrepreneur) {
          await _completeFounderOnboarding(data);
        } else {
          await _completeInvestorOnboarding(data);
        }

        // On successful persistence, clear pending cache
        await sessionManager.clearPendingProfileData();

        // Upload optional Government ID document immediately while authenticated
        await _uploadSignupIdDocumentIfPresent(data);
      } catch (e) {
        final msg = e is ApiException
            ? e.message
            : (e is AuthDataException ? e.message : e.toString().replaceFirst('Exception: ', ''));
        throw AuthDataException(
          'Account created, but completing profile setup encountered an issue: $msg. Please retry.',
        );
      }

      return initialUser;
    } on ApiException catch (e) {
      throw AuthDataException(
        e.message,
        statusCode: e.statusCode,
        fieldErrors: e.fieldErrors,
        lockedUntil: e.lockedUntil,
      );
    } on AuthDataException {
      rethrow;
    } catch (e) {
      throw AuthDataException(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _completeFounderOnboarding(RegistrationData data) async {
    final payload = <String, dynamic>{
      'fullName': data.profile.fullName.trim(),
      if (data.profile.professionalTitle != null && data.profile.professionalTitle!.isNotEmpty)
        'title': data.profile.professionalTitle!.trim()
      else if (data.profile.headline != null && data.profile.headline!.isNotEmpty)
        'title': data.profile.headline!.trim(),
      if (data.profile.headline != null && data.profile.headline!.isNotEmpty)
        'headline': data.profile.headline!.trim(),
      if (data.profile.bio != null && data.profile.bio!.isNotEmpty)
        'bio': data.profile.bio!.trim(),
      if (data.profile.location != null && data.profile.location!.isNotEmpty)
        'location': data.profile.location!.trim(),
      if (data.profile.websiteUrl != null && data.profile.websiteUrl!.isNotEmpty)
        'websiteUrl': data.profile.websiteUrl!.trim(),
      if (data.profile.linkedinUrl != null && data.profile.linkedinUrl!.isNotEmpty)
        'linkedInUrl': data.profile.linkedinUrl!.trim(),
      if (data.profile.twitterUrl != null && data.profile.twitterUrl!.isNotEmpty)
        'twitterUrl': data.profile.twitterUrl!.trim(),
      'expertiseTags': data.profile.expertise,
      if (data.startup != null)
        'initialStartup': {
          'name': data.startup!.name.trim(),
          if (data.startup!.tagline != null && data.startup!.tagline!.isNotEmpty)
            'tagline': data.startup!.tagline!.trim(),
          if (data.startup!.description != null && data.startup!.description!.isNotEmpty)
            'description': data.startup!.description!.trim(),
          if (data.startup!.problem != null && data.startup!.problem!.isNotEmpty)
            'problem': data.startup!.problem!.trim(),
          if (data.startup!.solution != null && data.startup!.solution!.isNotEmpty)
            'solution': data.startup!.solution!.trim(),
          if (data.startup!.businessModel != null && data.startup!.businessModel!.isNotEmpty)
            'businessModel': data.startup!.businessModel!.trim(),
          if (data.startup!.targetMarket != null && data.startup!.targetMarket!.isNotEmpty)
            'targetMarket': data.startup!.targetMarket!.trim(),
          if (data.startup!.websiteUrl != null && data.startup!.websiteUrl!.isNotEmpty)
            'websiteUrl': data.startup!.websiteUrl!.trim(),
          if (data.startup!.demoUrl != null && data.startup!.demoUrl!.isNotEmpty)
            'demoUrl': data.startup!.demoUrl!.trim(),
          if (data.startup!.foundedYear != null)
            'foundedYear': data.startup!.foundedYear,
          'tags': <String>[],
        },
    };

    await apiClient.post(
      ApiConstants.profilesCompleteFounder,
      data: payload,
    );
  }

  Future<void> _completeInvestorOnboarding(RegistrationData data) async {
    final (minTicket, maxTicket) = _resolveTicketSizes(data.investor);
    final payload = <String, dynamic>{
      'fullName': data.profile.fullName.trim(),
      'title': data.profile.professionalTitle?.trim() ?? 'Investor',
      if (data.profile.bio != null && data.profile.bio!.isNotEmpty)
        'bio': data.profile.bio!.trim(),
      if (data.profile.location != null && data.profile.location!.isNotEmpty)
        'location': data.profile.location!.trim(),
      if (data.profile.linkedinUrl != null && data.profile.linkedinUrl!.isNotEmpty)
        'linkedInUrl': data.profile.linkedinUrl!.trim(),
      if (data.investor?.firmName != null && data.investor!.firmName!.isNotEmpty)
        'firmName': data.investor!.firmName!.trim(),
      if (data.investor?.investorType != null && data.investor!.investorType!.isNotEmpty)
        'investorType': data.investor!.investorType!.trim(),
      if (data.investor?.thesis != null && data.investor!.thesis!.isNotEmpty)
        'thesis': data.investor!.thesis!.trim(),
      'minTicketSize': ?minTicket,
      'maxTicketSize': ?maxTicket,
      'riskLevel': _formatRiskLevel(data.investor?.riskPreference),
      if (data.investor?.currency?.code != null)
        'currencyCode': data.investor!.currency!.code,
      'preferredIndustryCodes':
          data.investor?.preferredIndustries.map((e) => e.code).toList() ?? [],
      'preferredCountryCodes':
          data.investor?.preferredCountries.map((e) => e.code).toList() ?? [],
      'preferredStageCodes':
          data.investor?.preferredStages.map((e) => e.code).toList() ?? [],
    };

    await apiClient.post(
      ApiConstants.profilesCompleteInvestor,
      data: payload,
    );
  }

  Future<void> _uploadSignupIdDocumentIfPresent(RegistrationData data) async {
    final bytes = data.profile.idDocumentBytes;
    final path = data.profile.idDocumentUrl;
    final docName = data.profile.idDocumentName;

    final hasBytes = bytes != null && bytes.isNotEmpty;
    final hasLocalFile =
        !kIsWeb && path != null && path.isNotEmpty && File(path).existsSync();

    if (!hasBytes && !hasLocalFile) return;

    try {
      final resolvedName = (docName != null && docName.trim().isNotEmpty)
          ? docName.trim()
          : (hasLocalFile
              ? path.split(RegExp(r'[\\/]')).last
              : 'National_ID.jpg');

      final MultipartFile multipartFile = hasBytes
          ? MultipartFile.fromBytes(bytes, filename: resolvedName)
          : await MultipartFile.fromFile(path!, filename: resolvedName);

      final formData = FormData.fromMap({
        'DocumentType': 'GovernmentId',
        'Notes': 'National ID uploaded during Signup',
        'documents': multipartFile,
      });

      await apiClient.post('/api/verifications/submit', data: formData);
      await sessionManager.clearPendingInvestorDocument();
    } catch (_) {
      // Do not fail registration if ID upload fails; pending doc remains in SessionManager for retry.
    }
  }

  static (double?, double?) _resolveTicketSizes(InvestorRegistrationData? investor) {
    if (investor == null) return (null, null);
    if (investor.ticketMin != null || investor.ticketMax != null) {
      return (investor.ticketMin, investor.ticketMax);
    }
    final range = investor.ticketSize;
    if (range == null || range.isEmpty) return (null, null);

    return parseTicketRange(range);
  }

  static (double?, double?) parseTicketRange(String text) {
    final clean = text.replaceAll(r'$', '').replaceAll(',', '').trim();
    if (clean.contains('+')) {
      final numPart = clean.replaceAll('+', '').trim();
      final val = _parseSingleValue(numPart);
      return (val, null);
    }
    final parts = clean.split(RegExp(r'\s*[-–—]\s*'));
    if (parts.length == 2) {
      final min = _parseSingleValue(parts[0]);
      final max = _parseSingleValue(parts[1]);
      return (min, max);
    }
    return (null, null);
  }

  static double? _parseSingleValue(String str) {
    final s = str.trim().toUpperCase();
    if (s.isEmpty) return null;
    if (s.endsWith('M')) {
      final numStr = s.substring(0, s.length - 1).trim();
      final val = double.tryParse(numStr);
      return val != null ? val * 1000000 : null;
    }
    if (s.endsWith('K')) {
      final numStr = s.substring(0, s.length - 1).trim();
      final val = double.tryParse(numStr);
      return val != null ? val * 1000 : null;
    }
    return double.tryParse(s);
  }

  static String _formatRiskLevel(InvestorRiskPreference? pref) {
    switch (pref) {
      case InvestorRiskPreference.low:
        return 'Low';
      case InvestorRiskPreference.high:
        return 'High';
      case InvestorRiskPreference.medium:
      default:
        return 'Moderate';
    }
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    try {
      await apiClient.post(
        ApiConstants.authForgotPassword,
        data: {'email': email.trim()},
      );
    } on ApiException catch (e) {
      throw AuthDataException(
        e.message,
        statusCode: e.statusCode,
        fieldErrors: e.fieldErrors,
        lockedUntil: e.lockedUntil,
      );
    } catch (e) {
      throw AuthDataException(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    try {
      await apiClient.post(
        ApiConstants.authResetPassword,
        data: {
          'email': email.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
          'confirmNewPassword': confirmNewPassword,
        },
      );
    } on ApiException catch (e) {
      throw AuthDataException(
        e.message,
        statusCode: e.statusCode,
        fieldErrors: e.fieldErrors,
        lockedUntil: e.lockedUntil,
      );
    } catch (e) {
      throw AuthDataException(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    try {
      await apiClient.post(
        ApiConstants.authVerifyEmail,
        data: {
          'email': email.trim(),
          'code': code.trim(),
        },
      );
    } on ApiException catch (e) {
      throw AuthDataException(
        e.message,
        statusCode: e.statusCode,
        fieldErrors: e.fieldErrors,
        lockedUntil: e.lockedUntil,
      );
    } catch (e) {
      throw AuthDataException(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<void> resendVerificationCode(String email) async {
    try {
      await apiClient.post(
        ApiConstants.authResendVerification,
        data: {'email': email.trim()},
      );
    } on ApiException catch (e) {
      throw AuthDataException(
        e.message,
        statusCode: e.statusCode,
        fieldErrors: e.fieldErrors,
        lockedUntil: e.lockedUntil,
      );
    } catch (e) {
      throw AuthDataException(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      final refreshToken = sessionManager.refreshToken;
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await apiClient.post(
          ApiConstants.authLogout,
          data: {'refreshToken': refreshToken},
        );
      }
    } catch (_) {
      // Ignore network errors on logout
    } finally {
      await sessionManager.clearSession();
    }
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    try {
      final response = await apiClient.get(ApiConstants.authMe);
      if (response is Map<String, dynamic>) {
        final data = response['data'] is Map<String, dynamic>
            ? response['data'] as Map<String, dynamic>
            : response;
        return AuthResponseModel.parseUserFromJson(data);
      }
      return sessionManager.cachedUser;
    } catch (_) {
      return sessionManager.cachedUser;
    }
  }
}
