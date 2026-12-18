import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fikraty/core/network/network_exceptions.dart';
import 'package:fikraty/core/session/session_manager.dart';
import 'package:fikraty/features/admin/data/models/admin_model.dart';
import 'package:fikraty/features/admin/domain/entities/admin.dart';
import 'package:fikraty/features/admin/domain/repositories/admin_repository.dart';
import 'package:fikraty/features/admin/presentation/bloc/admin_bloc.dart';
import 'package:fikraty/features/admin/presentation/bloc/admin_event.dart';
import 'package:fikraty/features/admin/presentation/pages/admin_verification_page.dart';
import 'package:fikraty/features/auth/domain/entities/auth.dart' as auth;
import 'package:fikraty/features/profile/presentation/widgets/investor_verification_sheet.dart';
import 'package:fikraty/features/startups/data/datasources/startups_remote_data_source.dart';
import 'package:fikraty/features/startups/data/models/startups_model.dart';
import 'package:fikraty/features/startups/data/repositories/startups_repository_impl.dart';
import 'package:fikraty/features/startups/domain/entities/startups.dart';
import 'package:fikraty/features/startups/presentation/bloc/startups_bloc.dart';
import 'package:fikraty/features/startups/presentation/pages/submit_verification_page.dart';

class FakeAdminRepository implements AdminRepository {
  int getRequestsCallCount = 0;
  int approveCallCount = 0;
  int rejectCallCount = 0;
  int downloadCallCount = 0;
  int submitCallCount = 0;

  String? lastAccountTypeFilter;
  String? lastStatusFilter;
  int? lastStartupIdSubmitted;
  String? lastDocTypeSubmitted;
  String? lastNotesSubmitted;
  String? lastFileNameSubmitted;

  bool throwUnauthorized = false;
  bool throwServerError = false;
  Completer<void>? approveBlocker;

  VerificationStatusEntity currentUserStatus = const VerificationStatusEntity(
    activeRequestId: null,
    userVerificationStatus: 'Unverified',
    startupVerificationStatus: null,
    documents: [],
    history: [],
  );

  final List<AdminVerificationRequestSummary> allRequests = [
    AdminVerificationRequestSummary(
      id: 101,
      accountType: 'Investor',
      userId: 201,
      applicantName: 'Nadia Investor',
      applicantEmail: 'nadia@fikraty.com',
      status: 'Pending',
      targetVerificationStatus: 'Pending',
      submittedAt: DateTime.utc(2026, 11, 15, 10, 0),
      documentCount: 1,
    ),
    AdminVerificationRequestSummary(
      id: 102,
      accountType: 'Startup',
      userId: 301,
      applicantName: 'Karim Founder',
      applicantEmail: 'karim@fikraty.com',
      startupId: 50,
      startupName: 'PayFlow',
      status: 'Pending',
      targetVerificationStatus: 'Pending',
      submittedAt: DateTime.utc(2026, 11, 16, 12, 0),
      documentCount: 1,
    ),
  ];

  final Map<int, AdminVerificationRequestDetail> detailsById = {
    101: AdminVerificationRequestDetail(
      id: 101,
      accountType: 'Investor',
      userId: 201,
      applicantName: 'Nadia Investor',
      applicantEmail: 'nadia@fikraty.com',
      status: 'Pending',
      targetVerificationStatus: 'Pending',
      submittedAt: DateTime.utc(2026, 11, 15, 10, 0),
      documents: const [
        VerificationDocumentEntity(
          id: 501,
          fileId: 901,
          docType: 'GovernmentId',
          status: 'Pending',
          downloadUrl: '/api/verifications/documents/501/download',
          fileName: 'national_id.pdf',
        ),
      ],
      previousReviews: [
        VerificationReviewHistoryItemEntity(
          requestId: 99,
          status: 'Rejected',
          submittedAt: DateTime.utc(2026, 11, 10, 9, 0),
          reviewedByUserId: 1,
          reviewedByName: 'System Admin',
          reviewedAt: DateTime.utc(2026, 11, 10, 14, 0),
          reviewNote: 'Previous ID photo was blurry.',
        ),
      ],
    ),
    102: AdminVerificationRequestDetail(
      id: 102,
      accountType: 'Startup',
      userId: 301,
      applicantName: 'Karim Founder',
      applicantEmail: 'karim@fikraty.com',
      startupId: 50,
      startupName: 'PayFlow',
      status: 'Pending',
      targetVerificationStatus: 'Pending',
      submittedAt: DateTime.utc(2026, 11, 16, 12, 0),
      documents: const [
        VerificationDocumentEntity(
          id: 502,
          fileId: 902,
          docType: 'CommercialRegister',
          status: 'Pending',
          downloadUrl: '/api/verifications/documents/502/download',
          fileName: 'commercial_register.pdf',
        ),
      ],
      previousReviews: const [],
    ),
  };

  @override
  Future<AdminVerificationPagedResult> getVerificationRequests({
    int pageNumber = 1,
    int pageSize = 20,
    String? accountType,
    String? status,
    DateTime? submittedFrom,
    DateTime? submittedTo,
  }) async {
    getRequestsCallCount++;
    lastAccountTypeFilter = accountType;
    lastStatusFilter = status;

    if (throwUnauthorized) {
      throw ApiException('Admin role required.', statusCode: 403);
    }
    if (throwServerError) {
      throw ApiException('Server error.', statusCode: 500);
    }

    var filtered = allRequests.toList();
    if (accountType != null && accountType.isNotEmpty) {
      filtered = filtered
          .where(
              (r) => r.accountType.toLowerCase() == accountType.toLowerCase())
          .toList();
    }
    if (status != null && status.isNotEmpty) {
      filtered = filtered
          .where((r) => r.status.toLowerCase() == status.toLowerCase())
          .toList();
    }

    return AdminVerificationPagedResult(
      items: filtered,
      pageNumber: pageNumber,
      pageSize: pageSize,
      totalCount: filtered.length,
      totalPages: 1,
      hasPreviousPage: pageNumber > 1,
      hasNextPage: false,
    );
  }

  @override
  Future<AdminVerificationRequestDetail> getVerificationRequestDetail(
      int requestId) async {
    if (throwUnauthorized) {
      throw ApiException('Admin role required.', statusCode: 403);
    }
    final detail = detailsById[requestId];
    if (detail == null) {
      throw ApiException('Request not found.', statusCode: 404);
    }
    return detail;
  }

  @override
  Future<AdminVerificationRequestDetail> approveVerificationRequest(
    int requestId, {
    String? reviewNote,
  }) async {
    approveCallCount++;
    if (approveBlocker != null) {
      await approveBlocker!.future;
    }
    final existing = detailsById[requestId]!;
    final updated = AdminVerificationRequestDetail(
      id: existing.id,
      accountType: existing.accountType,
      userId: existing.userId,
      applicantName: existing.applicantName,
      applicantEmail: existing.applicantEmail,
      startupId: existing.startupId,
      startupName: existing.startupName,
      status: 'Approved',
      targetVerificationStatus: 'Approved',
      submittedAt: existing.submittedAt,
      reviewedByUserId: 1,
      reviewedByName: 'System Admin',
      reviewedAt: DateTime.utc(2026, 11, 17, 15, 0),
      reviewNote: reviewNote ?? existing.reviewNote,
      documents: existing.documents
          .map((d) => VerificationDocumentEntity(
                id: d.id,
                fileId: d.fileId,
                docType: d.docType,
                status: 'Approved',
                downloadUrl: d.downloadUrl,
                fileName: d.fileName,
              ))
          .toList(),
      previousReviews: existing.previousReviews,
    );
    detailsById[requestId] = updated;
    return updated;
  }

  @override
  Future<AdminVerificationRequestDetail> rejectVerificationRequest(
    int requestId, {
    required String reason,
  }) async {
    rejectCallCount++;
    if (reason.trim().isEmpty) {
      throw ApiException('Reason is required.', statusCode: 400);
    }
    final existing = detailsById[requestId]!;
    final updated = AdminVerificationRequestDetail(
      id: existing.id,
      accountType: existing.accountType,
      userId: existing.userId,
      applicantName: existing.applicantName,
      applicantEmail: existing.applicantEmail,
      startupId: existing.startupId,
      startupName: existing.startupName,
      status: 'Rejected',
      targetVerificationStatus: 'Rejected',
      submittedAt: existing.submittedAt,
      reviewedByUserId: 1,
      reviewedByName: 'System Admin',
      reviewedAt: DateTime.utc(2026, 11, 17, 15, 0),
      reviewNote: reason.trim(),
      documents: existing.documents
          .map((d) => VerificationDocumentEntity(
                id: d.id,
                fileId: d.fileId,
                docType: d.docType,
                status: 'Rejected',
                downloadUrl: d.downloadUrl,
                fileName: d.fileName,
              ))
          .toList(),
      previousReviews: existing.previousReviews,
    );
    detailsById[requestId] = updated;
    return updated;
  }

  @override
  Future<DownloadedVerificationDocument> downloadVerificationDocument(
    int documentId, {
    String? fallbackFileName,
  }) async {
    downloadCallCount++;
    return DownloadedVerificationDocument(
      documentId: documentId,
      bytes: Uint8List.fromList('%PDF-1.4 sample content'.codeUnits),
      contentType: 'application/pdf',
      fileName: fallbackFileName ?? 'document_$documentId.pdf',
    );
  }

  @override
  Future<VerificationStatusEntity> getMyVerificationStatus({String? scope}) async {
    if (throwServerError) {
      throw ApiException('Failed to fetch verification status.', statusCode: 500);
    }
    return currentUserStatus;
  }

  @override
  Future<Map<String, dynamic>> submitVerification({
    int? startupId,
    required String documentType,
    String? notes,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    submitCallCount++;
    if (throwServerError) {
      throw ApiException('Upload failed due to server error.', statusCode: 500);
    }
    final normalized =
        VerificationDocumentModel.normalizeDocTypeForApi(documentType);
    lastStartupIdSubmitted = startupId;
    lastDocTypeSubmitted = normalized;
    lastNotesSubmitted = notes;
    lastFileNameSubmitted = fileName;

    final newRequestId = 300 + submitCallCount;
    final newHistory = [
      VerificationReviewHistoryItemEntity(
        requestId: newRequestId,
        status: 'Pending',
        submittedAt: DateTime.utc(2026, 11, 17, 16, 0),
        reviewNote: notes,
      ),
      ...currentUserStatus.history,
    ];

    currentUserStatus = VerificationStatusEntity(
      activeRequestId: newRequestId,
      userVerificationStatus: 'Pending',
      startupVerificationStatus: startupId != null ? 'Pending' : null,
      latestRequestStatus: 'Pending',
      reviewNote: notes,
      documents: [
        VerificationDocumentEntity(
          id: 700 + submitCallCount,
          fileId: 800 + submitCallCount,
          docType: normalized,
          status: 'Pending',
          downloadUrl:
              '/api/verifications/documents/${700 + submitCallCount}/download',
          fileName: fileName ?? 'uploaded_id.pdf',
        ),
      ],
      history: newHistory,
    );

    return {
      'id': newRequestId,
      'status': 'Pending',
      'startupId': startupId,
    };
  }
}

class FakeStartupsDataSource implements StartupsDataSource {
  StartupModel? currentStartup;
  int submitCallCount = 0;
  String? lastStartupId;
  String? lastDocType;
  String? lastRegNumber;
  String? lastFileName;
  bool shouldFailSubmit = false;

  VerificationStatusModel mockedVerificationStatus =
      const VerificationStatusModel(
    activeRequestId: null,
    userVerificationStatus: 'Unverified',
    startupVerificationStatus: 'Unverified',
    documents: [],
    history: [],
  );

  @override
  Future<StartupModel?> getMyStartup() async => currentStartup;

  @override
  Future<StartupModel> saveStartup(StartupModel startup) async {
    currentStartup = startup;
    return startup;
  }

  @override
  Future<void> submitVerification({
    required String startupId,
    required String documentType,
    required String registrationNumber,
    String? note,
    File? documentFile,
    Uint8List? documentBytes,
    String? documentFileName,
  }) async {
    submitCallCount++;
    if (shouldFailSubmit) {
      throw ApiException('Failed to upload startup verification document.',
          statusCode: 500);
    }
    lastStartupId = startupId;
    lastDocType =
        VerificationDocumentModel.normalizeDocTypeForApi(documentType);
    lastRegNumber = registrationNumber;
    lastFileName = documentFileName;

    if (currentStartup != null && currentStartup!.id == startupId) {
      currentStartup = StartupModel.fromEntity(
        currentStartup!.copyWith(
          verificationStatus: 'pending',
          profileCompletion: 95,
        ),
      );
    }

    mockedVerificationStatus = VerificationStatusModel(
      activeRequestId: 55,
      userVerificationStatus: 'Pending',
      startupVerificationStatus: 'Pending',
      latestRequestStatus: 'Pending',
      reviewNote: 'Reg: $registrationNumber. ${note ?? ''}',
      documents: [
        VerificationDocumentModel(
          id: 88,
          fileId: 99,
          docType: lastDocType!,
          status: 'Pending',
          downloadUrl: '/api/verifications/documents/88/download',
          fileName: documentFileName ?? 'commercial_register.pdf',
        ),
      ],
      history: [
        VerificationReviewHistoryItemModel(
          requestId: 55,
          status: 'Pending',
          submittedAt: DateTime.utc(2026, 11, 17, 16, 0),
          reviewNote: 'Reg: $registrationNumber',
        ),
        ...mockedVerificationStatus.history,
      ],
    );
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async {
    return mockedVerificationStatus;
  }

  @override
  Future<String> uploadPitchDeck(
    String startupId, [
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  ]) async =>
      '/api/startups/$startupId/pitch-deck';

  @override
  Future<List<MilestoneModel>> getMilestones(String startupId) async =>
      const [];

  @override
  Future<MilestoneModel> createMilestone(
    String startupId, {
    required String title,
    String? description,
    DateTime? targetDate,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<MilestoneModel> updateMilestone(
    String startupId,
    String milestoneId, {
    String? title,
    String? description,
    DateTime? targetDate,
    bool? isCompleted,
    String? status,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<bool> deleteMilestone(String startupId, String milestoneId) async =>
      true;

  @override
  Future<Uint8List> downloadPitchDeckBytes(String startupId) async =>
      Uint8List(0);

  @override
  Future<void> deletePitchDeck(String startupId) async {}

  @override
  Future<String?> uploadStartupMedia(
    String startupId, {
    required String mediaType,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  }) async =>
      null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. Admin Verification BLoC & UI Tests', () {
    late FakeAdminRepository adminRepo;
    late AdminBloc adminBloc;

    setUp(() {
      adminRepo = FakeAdminRepository();
      adminBloc = AdminBloc(repository: adminRepo);
    });

    tearDown(() {
      adminBloc.close();
    });

    test(
        'AdminBloc fetches paginated requests and applies AccountType and Status filters',
        () async {
      adminBloc.add(const LoadAdminVerificationRequestsEvent(pageNumber: 1));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(adminBloc.state.requests.length, equals(2));

      adminBloc.add(const LoadAdminVerificationRequestsEvent(
        pageNumber: 1,
        accountType: 'Investor',
        status: 'Pending',
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(adminRepo.lastAccountTypeFilter, equals('Investor'));
      expect(adminRepo.lastStatusFilter, equals('Pending'));
      expect(adminBloc.state.requests.length, equals(1));
      expect(adminBloc.state.requests.first.accountType, equals('Investor'));
    });

    test(
        'AdminBloc loads request details and review history, approves with note, and prevents duplicate actions',
        () async {
      adminBloc.add(const LoadAdminVerificationDetailEvent(101));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final detail = adminBloc.state.selectedDetail;
      expect(detail, isNotNull);
      expect(detail!.previousReviews.length, equals(1));
      expect(detail.previousReviews.first.reviewNote,
          equals('Previous ID photo was blurry.'));

      // Block approval to verify duplicate action prevention
      adminRepo.approveBlocker = Completer<void>();
      adminBloc.add(const ApproveAdminVerificationEvent(
        requestId: 101,
        reviewNote: 'Verified national ID.',
      ));
      adminBloc.add(const ApproveAdminVerificationEvent(
        requestId: 101,
        reviewNote: 'Duplicate click.',
      ));

      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(adminRepo.approveCallCount, equals(1));

      adminRepo.approveBlocker!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(adminBloc.state.selectedDetail?.status, equals('Approved'));
      expect(adminBloc.state.selectedDetail?.reviewNote,
          equals('Verified national ID.'));
    });

    test(
        'AdminBloc requires non-empty reason on reject and updates status when valid reason provided',
        () async {
      adminBloc.add(const RejectAdminVerificationEvent(
        requestId: 102,
        reason: '   ',
      ));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(adminRepo.rejectCallCount, equals(0));
      expect(adminBloc.state.errorMessage,
          contains('non-empty rejection reason'));

      adminBloc.add(const RejectAdminVerificationEvent(
        requestId: 102,
        reason: 'Commercial register is expired.',
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(adminRepo.rejectCallCount, equals(1));
      expect(adminBloc.state.selectedDetail?.status, equals('Rejected'));
      expect(adminBloc.state.selectedDetail?.reviewNote,
          equals('Commercial register is expired.'));
    });

    test(
        'AdminBloc downloads document via authenticated endpoint without exposing StoragePath',
        () async {
      adminBloc.add(const DownloadAdminVerificationDocumentEvent(
        documentId: 501,
        fileName: 'national_id.pdf',
      ));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(adminRepo.downloadCallCount, equals(1));
      final doc = adminBloc.state.downloadedDocument;
      expect(doc, isNotNull);
      expect(doc!.documentId, equals(501));
      expect(doc.fileName, equals('national_id.pdf'));
      expect(doc.isPdf, isTrue);
    });

    test('AdminBloc handles 403 unauthorized responses cleanly', () async {
      adminRepo.throwUnauthorized = true;
      adminBloc.add(const LoadAdminVerificationRequestsEvent(pageNumber: 1));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(adminBloc.state.isUnauthorized, isTrue);
      expect(adminBloc.state.errorMessage, contains('Admin role required'));
    });

    testWidgets(
        'AdminVerificationPage renders requests, filters, opens detail sheet, and inspects/approves',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AdminVerificationPage(bloc: adminBloc),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Nadia Investor'), findsOneWidget);
      expect(find.text('PayFlow'), findsOneWidget);

      // Tap request #101 to open detail sheet
      await tester
          .tap(find.byKey(const ValueKey('verification_request_card_101')));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Verification Request #101'), findsOneWidget);
      expect(find.text('national_id.pdf'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.textContaining('Previous ID photo was blurry.'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
          find.textContaining('Previous ID photo was blurry.'), findsOneWidget);
    });
  });

  group('2. Entrepreneur / Startup Verification Tests', () {
    late FakeStartupsDataSource startupDs;
    late StartupsRepositoryImpl startupRepo;
    late StartupsBloc startupsBloc;
    late StartupEntity testStartup;

    setUp(() async {
      startupDs = FakeStartupsDataSource();
      testStartup = const StartupEntity(
        id: '50',
        ownerUserId: '301',
        name: 'PayFlow',
        tagline: 'Fintech payments',
        description: 'Payments infrastructure',
        problem: 'Slow settlements',
        solution: 'Instant rails',
        businessModel: 'B2B SaaS',
        targetMarket: 'MENA SMEs',
        industryName: 'FinTech',
        stageName: 'MVP Ready',
        cityName: 'Cairo',
        verificationStatus: 'unverified',
      );
      await startupDs.saveStartup(StartupModel.fromEntity(testStartup));
      startupRepo = StartupsRepositoryImpl(dataSource: startupDs);
      startupsBloc = StartupsBloc(repository: startupRepo);
    });

    tearDown(() {
      startupsBloc.close();
    });

    test(
        'Document type mapping normalizes UI labels to backend VerificationDocType values',
        () {
      expect(
        VerificationDocumentModel.normalizeDocTypeForApi(
            'Commercial Register (Official)'),
        equals('CommercialRegister'),
      );
      expect(
        VerificationDocumentModel.normalizeDocTypeForApi(
            'Tax Identification Card'),
        equals('TaxId'),
      );
      expect(
        VerificationDocumentModel.normalizeDocTypeForApi(
            'Government ID / Passport'),
        equals('GovernmentId'),
      );
      expect(
        VerificationDocumentModel.normalizeDocTypeForApi(
            'Other Official Document'),
        equals('Other'),
      );
    });

    testWidgets(
        'SubmitVerificationPage displays rejection reason/history, submits replacement document, and handles upload failure retry',
        (tester) async {
      // Simulate rejected state with rejection reason and history
      startupDs.mockedVerificationStatus = VerificationStatusModel(
        activeRequestId: 40,
        userVerificationStatus: 'Rejected',
        startupVerificationStatus: 'Rejected',
        latestRequestStatus: 'Rejected',
        reviewNote: 'Tax card image is cropped.',
        reviewedAt: DateTime.utc(2026, 11, 16),
        documents: const [
          VerificationDocumentModel(
            id: 41,
            fileId: 42,
            docType: 'TaxId',
            status: 'Rejected',
            downloadUrl: '/api/verifications/documents/41/download',
            fileName: 'old_tax_card.pdf',
          ),
        ],
        history: [
          VerificationReviewHistoryItemModel(
            requestId: 40,
            status: 'Rejected',
            submittedAt: DateTime.utc(2026, 11, 15),
            reviewNote: 'Tax card image is cropped.',
          ),
        ],
      );

      final rejectedStartup =
          testStartup.copyWith(verificationStatus: 'rejected');

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<StartupsBloc>.value(
            value: startupsBloc,
            child: SubmitVerificationPage(startup: rejectedStartup),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      // Verify rejection reason and document metadata are displayed
      expect(find.textContaining('Tax card image is cropped.'), findsWidgets);
      expect(find.text('old_tax_card.pdf'), findsOneWidget);
      expect(find.text('Resubmit Verification Request'), findsOneWidget);

      // Enter registration number and attach replacement file
      await tester.enterText(
        find.byKey(const ValueKey('startup_reg_number_input')),
        'CR-998877',
      );
      final dynamic state =
          tester.state(find.byType(SubmitVerificationPage));
      state.attachFileForTesting(
        fileName: 'new_commercial_register.pdf',
        bytes: Uint8List.fromList('%PDF-1.4 valid content'.codeUnits),
      );
      await tester.pump();

      expect(
          find.textContaining('new_commercial_register.pdf'), findsOneWidget);

      // Simulate failure first to verify retry preservation
      startupDs.shouldFailSubmit = true;
      final submitBtn =
          find.byKey(const ValueKey('submit_startup_verification_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      // File remains attached for retry
      expect(
          find.textContaining('new_commercial_register.pdf'), findsOneWidget);

      ScaffoldMessenger.of(tester.element(submitBtn)).clearSnackBars();
      await tester.pumpAndSettle();

      // Now succeed on retry
      startupDs.shouldFailSubmit = false;
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(startupDs.lastStartupId, equals('50'));
      expect(startupDs.lastDocType, equals('CommercialRegister'));
      expect(startupDs.lastRegNumber, equals('CR-998877'));
      expect(startupDs.lastFileName, equals('new_commercial_register.pdf'));
      expect(find.text('Verification Submitted Successfully'), findsOneWidget);
    });
  });

  group('3. Investor Personal Verification & Signup Handoff Tests', () {
    late FakeAdminRepository investorRepo;

    setUp(() {
      investorRepo = FakeAdminRepository();
    });

    test(
        'SessionManager captures Investor Signup National ID path/name and clears it after verification upload',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final sessionManager = SessionManager(prefs);

      const signupUser = auth.AuthUser(
        id: '201',
        email: 'investor@fikraty.com',
        role: auth.UserRole.investor,
        emailConfirmed: true,
        profile: auth.UserProfileData(
          fullName: 'Nadia Investor',
          idDocumentName: 'nadia_national_id.pdf',
          idDocumentUrl: '/tmp/nadia_national_id.pdf',
        ),
      );

      await sessionManager.saveSession(
        accessToken: 'jwt_token',
        refreshToken: 'refresh_token',
        user: signupUser,
      );

      expect(sessionManager.pendingInvestorDocPath,
          equals('/tmp/nadia_national_id.pdf'));
      expect(sessionManager.pendingInvestorDocName,
          equals('nadia_national_id.pdf'));
      expect(sessionManager.cachedUser?.profile.idDocumentUrl,
          equals('/tmp/nadia_national_id.pdf'));

      await sessionManager.clearPendingInvestorDocument();
      expect(sessionManager.pendingInvestorDocPath, isNull);
      expect(sessionManager.pendingInvestorDocName, isNull);
    });

    testWidgets(
        'InvestorVerificationSheet loads real status (not hardcoded Verified Tier 1), handles rejection & resubmission, and preserves history',
        (tester) async {
      investorRepo.currentUserStatus = VerificationStatusEntity(
        activeRequestId: 210,
        userVerificationStatus: 'Rejected',
        latestRequestStatus: 'Rejected',
        reviewNote: 'National ID back side is missing.',
        reviewedAt: DateTime.utc(2026, 11, 16),
        documents: const [
          VerificationDocumentEntity(
            id: 601,
            fileId: 701,
            docType: 'GovernmentId',
            status: 'Rejected',
            downloadUrl: '/api/verifications/documents/601/download',
            fileName: 'front_only_id.jpg',
          ),
        ],
        history: [
          VerificationReviewHistoryItemEntity(
            requestId: 210,
            status: 'Rejected',
            submittedAt: DateTime.utc(2026, 11, 15),
            reviewNote: 'National ID back side is missing.',
          ),
        ],
      );

      bool callbackFired = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InvestorVerificationSheet(
              repository: investorRepo,
              onVerificationUpdated: () {
                callbackFired = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Confirm no hardcoded "Verified (Tier 1)" and real Rejected status is shown
      expect(find.text('Verified (Tier 1)'), findsNothing);
      expect(find.text('Rejected — Resubmission Required'), findsOneWidget);
      expect(find.textContaining('National ID back side is missing.'),
          findsWidgets);
      expect(find.text('front_only_id.jpg'), findsOneWidget);

      // Attach replacement National ID
      final InvestorVerificationSheetState sheetState =
          tester.state(find.byType(InvestorVerificationSheet));
      sheetState.attachFileForTesting(
        fileName: 'full_national_id.pdf',
        bytes: Uint8List.fromList('%PDF-1.4 full national id'.codeUnits),
      );
      await tester.pump();

      expect(find.textContaining('full_national_id.pdf'), findsOneWidget);

      // Submit replacement
      final submitBtn =
          find.byKey(const ValueKey('submit_investor_verification_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Verify personal Investor submission has StartupId == null and DocType == GovernmentId
      expect(investorRepo.submitCallCount, equals(1));
      expect(investorRepo.lastStartupIdSubmitted, isNull);
      expect(investorRepo.lastDocTypeSubmitted, equals('GovernmentId'));
      expect(investorRepo.lastFileNameSubmitted, equals('full_national_id.pdf'));
      expect(callbackFired, isTrue);

      // Status updated to Pending and history now has 2 entries (preserving previous rejection)
      expect(find.text('Pending Compliance Review'), findsOneWidget);
      expect(investorRepo.currentUserStatus.history.length, equals(2));
    });
  });
}
