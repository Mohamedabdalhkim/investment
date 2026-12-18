import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:fikraty/core/constants/api_constants.dart';
import 'package:fikraty/core/network/api_client.dart';
import 'package:fikraty/core/network/network_exceptions.dart';
import 'package:fikraty/core/session/session_manager.dart';
import 'package:fikraty/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:fikraty/features/auth/data/datasources/auth_remote_data_source_impl.dart';
import 'package:fikraty/features/auth/domain/entities/auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockApiClient extends Fake implements ApiClient {
  final List<({String path, dynamic data})> postedCalls = [];
  bool shouldFailOnboarding = false;

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    postedCalls.add((path: path, data: data));

    if (path == ApiConstants.authRegister) {
      return {
        'success': true,
        'data': {
          'accessToken': 'mock_jwt_access_token',
          'refreshToken': 'mock_jwt_refresh_token',
          'expiresIn': 3600,
          'tokenType': 'Bearer',
          'user': {
            'id': '101',
            'email': (data as Map<String, dynamic>)['email'],
            'fullName': data['fullName'],
            'roleId': data['role'],
            'status': 'Active',
            'emailConfirmed': false,
          },
        },
      };
    }

    if (path == ApiConstants.profilesCompleteFounder) {
      if (shouldFailOnboarding) {
        throw const ApiException(
          'Failed to complete founder onboarding',
          statusCode: 500,
        );
      }
      return {
        'success': true,
        'message': 'Founder onboarding completed successfully.',
        'data': {'isCompleted': true},
      };
    }

    if (path == ApiConstants.profilesCompleteInvestor) {
      if (shouldFailOnboarding) {
        throw const ApiException(
          'Failed to complete investor onboarding',
          statusCode: 500,
        );
      }
      return {
        'success': true,
        'message': 'Investor onboarding completed successfully.',
        'data': {'isCompleted': true},
      };
    }

    return {'success': true};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Ticket Range Parsing', () {
    test('correctly parses standard ticket range formats', () {
      expect(
        AuthRemoteDataSourceImpl.parseTicketRange(r'$10K – $50K'),
        equals((10000.0, 50000.0)),
      );
      expect(
        AuthRemoteDataSourceImpl.parseTicketRange(r'$50K – $250K'),
        equals((50000.0, 250000.0)),
      );
      expect(
        AuthRemoteDataSourceImpl.parseTicketRange(r'$250K – $1M'),
        equals((250000.0, 1000000.0)),
      );
      expect(
        AuthRemoteDataSourceImpl.parseTicketRange(r'$1M – $5M'),
        equals((1000000.0, 5000000.0)),
      );
      expect(
        AuthRemoteDataSourceImpl.parseTicketRange(r'$5M+'),
        equals((5000000.0, null)),
      );
    });
  });

  group('Onboarding Persistence Bridge (AuthRemoteDataSourceImpl)', () {
    late SharedPreferences prefs;
    late SessionManager sessionManager;
    late MockApiClient mockApiClient;
    late AuthRemoteDataSourceImpl dataSource;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      sessionManager = SessionManager(prefs);
      mockApiClient = MockApiClient();
      dataSource = AuthRemoteDataSourceImpl(
        apiClient: mockApiClient,
        sessionManager: sessionManager,
      );
    });

    test('Founder registration persists credentials and completes founder onboarding', () async {
      const registrationData = RegistrationData(
        email: 'founder@fikraty.com',
        password: 'Password123!',
        role: UserRole.entrepreneur,
        phone: '01012345678',
        profile: UserProfileData(
          fullName: 'Ahmed Founder',
          professionalTitle: 'Chief Executive Officer',
          bio: 'Experienced software engineer and founder.',
          location: 'Cairo, Egypt',
          linkedinUrl: 'https://linkedin.com/in/ahmed-founder',
          expertise: ['FinTech', 'SaaS', 'AI'],
        ),
        startup: StartupRegistrationData(
          name: 'FinFlow',
          tagline: 'Modern payment workflows',
          description: 'FinTech payment platform for MENA.',
          problem: 'Slow settlements',
          solution: 'Instant payouts',
          industry: LookupSelection(code: 'fintech', label: 'FinTech'),
          stage: LookupSelection(code: 'mvp', label: 'MVP'),
          foundedYear: 2026,
        ),
      );

      final user = await dataSource.signUp(registrationData);

      expect(user.id, '101');
      expect(user.email, 'founder@fikraty.com');
      expect(sessionManager.isAuthenticated, isTrue);
      expect(sessionManager.accessToken, 'mock_jwt_access_token');
      expect(sessionManager.pendingStartupJson, isNull);

      // Verify call sequence: 1. auth/register, 2. profiles/onboarding/complete-founder
      expect(mockApiClient.postedCalls.length, 2);
      expect(mockApiClient.postedCalls[0].path, ApiConstants.authRegister);
      expect(mockApiClient.postedCalls[1].path, ApiConstants.profilesCompleteFounder);

      final founderPayload = mockApiClient.postedCalls[1].data as Map<String, dynamic>;
      expect(founderPayload['fullName'], 'Ahmed Founder');
      expect(founderPayload['title'], 'Chief Executive Officer');
      expect(founderPayload['bio'], 'Experienced software engineer and founder.');
      expect(founderPayload['location'], 'Cairo, Egypt');
      expect(founderPayload['linkedInUrl'], 'https://linkedin.com/in/ahmed-founder');
      expect(founderPayload['expertiseTags'], equals(['FinTech', 'SaaS', 'AI']));

      final startupPayload = founderPayload['initialStartup'] as Map<String, dynamic>;
      expect(startupPayload['name'], 'FinFlow');
      expect(startupPayload['tagline'], 'Modern payment workflows');
      expect(startupPayload['problem'], 'Slow settlements');
      expect(startupPayload['solution'], 'Instant payouts');
      expect(startupPayload['foundedYear'], 2026);
    });

    test('Investor registration persists preferences and completes investor onboarding', () async {
      const registrationData = RegistrationData(
        email: 'investor@fikraty.com',
        password: 'Password123!',
        role: UserRole.investor,
        profile: UserProfileData(
          fullName: 'Mona Investor',
          professionalTitle: 'Managing Partner',
          location: 'Dubai, UAE',
          linkedinUrl: 'https://linkedin.com/in/mona-investor',
        ),
        investor: InvestorRegistrationData(
          firmName: 'Oasis Capital',
          investorType: 'Venture Capital',
          ticketSize: r'$50K – $250K',
          currency: LookupSelection(code: 'USD', label: 'USD (\$)'),
          riskPreference: InvestorRiskPreference.medium,
          preferredIndustries: [LookupSelection(code: 'fintech', label: 'FinTech')],
          preferredCountries: [LookupSelection(code: 'EG', label: 'Egypt')],
          preferredStages: [LookupSelection(code: 'seed', label: 'Seed')],
        ),
      );

      final user = await dataSource.signUp(registrationData);

      expect(user.id, '101');
      expect(sessionManager.isAuthenticated, isTrue);
      expect(sessionManager.pendingInvestorJson, isNull);

      // Verify calls: 1. auth/register, 2. profiles/onboarding/complete-investor
      expect(mockApiClient.postedCalls.length, 2);
      expect(mockApiClient.postedCalls[0].path, ApiConstants.authRegister);
      expect(mockApiClient.postedCalls[1].path, ApiConstants.profilesCompleteInvestor);

      final investorPayload = mockApiClient.postedCalls[1].data as Map<String, dynamic>;
      expect(investorPayload['fullName'], 'Mona Investor');
      expect(investorPayload['firmName'], 'Oasis Capital');
      expect(investorPayload['investorType'], 'Venture Capital');
      expect(investorPayload['minTicketSize'], 50000.0);
      expect(investorPayload['maxTicketSize'], 250000.0);
      expect(investorPayload['riskLevel'], 'Moderate');
      expect(investorPayload['currencyCode'], 'USD');
      expect(investorPayload['preferredIndustryCodes'], equals(['fintech']));
      expect(investorPayload['preferredCountryCodes'], equals(['EG']));
      expect(investorPayload['preferredStageCodes'], equals(['seed']));
    });

    test('When onboarding completion endpoint fails, preserves session and caches pending profile', () async {
      mockApiClient.shouldFailOnboarding = true;

      const registrationData = RegistrationData(
        email: 'retry.founder@fikraty.com',
        password: 'Password123!',
        role: UserRole.entrepreneur,
        profile: UserProfileData(fullName: 'Retry Founder'),
        startup: StartupRegistrationData(
          name: 'RetryStartup',
          industry: LookupSelection(code: 'ai', label: 'AI'),
          stage: LookupSelection(code: 'idea', label: 'Idea'),
        ),
      );

      expect(
        () => dataSource.signUp(registrationData),
        throwsA(isA<AuthDataException>()),
      );

      // Wait a microtask
      await Future<void>.delayed(Duration.zero);

      // Verify session was saved despite onboarding failure
      expect(sessionManager.isAuthenticated, isTrue);
      expect(sessionManager.cachedUser?.email, 'retry.founder@fikraty.com');
      // Pending data is cached for retry
      expect(sessionManager.pendingStartupJson, isNotNull);
      final decoded = jsonDecode(sessionManager.pendingStartupJson!) as Map<String, dynamic>;
      expect(decoded['name'], 'RetryStartup');
    });

    test('Retry signup skips auth/register and calls onboarding completion without duplicating account', () async {
      mockApiClient.shouldFailOnboarding = true;

      const registrationData = RegistrationData(
        email: 'retry.founder@fikraty.com',
        password: 'Password123!',
        role: UserRole.entrepreneur,
        profile: UserProfileData(fullName: 'Retry Founder'),
        startup: StartupRegistrationData(
          name: 'RetryStartup',
          industry: LookupSelection(code: 'ai', label: 'AI'),
          stage: LookupSelection(code: 'idea', label: 'Idea'),
        ),
      );

      // 1. Initial attempt fails during onboarding
      try {
        await dataSource.signUp(registrationData);
      } catch (_) {}

      expect(mockApiClient.postedCalls.length, 2);
      expect(mockApiClient.postedCalls[0].path, ApiConstants.authRegister);
      expect(mockApiClient.postedCalls[1].path, ApiConstants.profilesCompleteFounder);

      // 2. Clear call log and fix onboarding backend
      mockApiClient.postedCalls.clear();
      mockApiClient.shouldFailOnboarding = false;

      // 3. Retry signup with same registration data
      final user = await dataSource.signUp(registrationData);

      expect(user.email, 'retry.founder@fikraty.com');
      // Verify auth/register was SKIPPED to avoid 409 conflict, and onboarding was called directly!
      expect(mockApiClient.postedCalls.length, 1);
      expect(mockApiClient.postedCalls[0].path, ApiConstants.profilesCompleteFounder);
      // Pending cache cleared on success
      expect(sessionManager.pendingStartupJson, isNull);
    });
  });
}
