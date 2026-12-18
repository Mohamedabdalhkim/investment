import '../../domain/entities/admin.dart';

class VerificationDocumentModel extends VerificationDocumentEntity {
  const VerificationDocumentModel({
    required super.id,
    required super.fileId,
    required super.docType,
    required super.status,
    required super.downloadUrl,
    super.fileName,
  });

  factory VerificationDocumentModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    final fileId = (json['fileId'] as num?)?.toInt() ?? 0;
    final rawUrl = json['downloadUrl'] as String?;
    final canonicalUrl = (rawUrl != null && rawUrl.startsWith('/api/verifications/documents/'))
        ? rawUrl
        : '/api/verifications/documents/$id/download';

    return VerificationDocumentModel(
      id: id,
      fileId: fileId,
      docType: (json['docType'] as String?) ?? 'GovernmentId',
      status: (json['status'] as String?) ?? 'Pending',
      downloadUrl: canonicalUrl,
      fileName: json['fileName'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileId': fileId,
        'docType': docType,
        'status': status,
        'downloadUrl': downloadUrl,
        'fileName': fileName,
      };

  static String normalizeDocTypeForApi(String input) {
    final cleaned = input
        .trim()
        .replaceAll('_', '')
        .replaceAll('-', '')
        .replaceAll(' ', '')
        .replaceAll('(', '')
        .replaceAll(')', '')
        .replaceAll('/', '')
        .toLowerCase();

    switch (cleaned) {
      case 'commercialregister':
      case 'commercialregisterofficial':
      case 'commercialregistration':
      case 'cr':
        return 'CommercialRegister';
      case 'taxid':
      case 'taxcard':
      case 'taxidentificationcard':
      case 'taxidentification':
        return 'TaxId';
      case 'governmentid':
      case 'nationalid':
      case 'nationalidcard':
      case 'id':
      case 'idcard':
        return 'GovernmentId';
      case 'passport':
        return 'Passport';
      case 'professionalcertificate':
      case 'professionalcert':
      case 'certificate':
        return 'ProfessionalCertificate';
      case 'supportingevidence':
      case 'experience':
      case 'experiencesupportingevidence':
      case 'evidence':
        return 'SupportingEvidence';
      case 'other':
      case 'otherofficialdocument':
      case 'otherofficialaccreditationproof':
        return 'Other';
      default:
        return input.trim();
    }
  }
}

class VerificationReviewHistoryItemModel
    extends VerificationReviewHistoryItemEntity {
  const VerificationReviewHistoryItemModel({
    required super.requestId,
    required super.status,
    required super.submittedAt,
    super.reviewedByUserId,
    super.reviewedByName,
    super.reviewedAt,
    super.reviewNote,
  });

  factory VerificationReviewHistoryItemModel.fromJson(
      Map<String, dynamic> json) {
    return VerificationReviewHistoryItemModel(
      requestId: ((json['requestId'] ?? json['id']) as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'Pending',
      submittedAt: json['submittedAt'] != null
          ? (DateTime.tryParse(json['submittedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      reviewedByUserId: (json['reviewedByUserId'] as num?)?.toInt(),
      reviewedByName: json['reviewedByName'] as String?,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : null,
      reviewNote: json['reviewNote'] as String?,
    );
  }
}

class VerificationStatusModel extends VerificationStatusEntity {
  const VerificationStatusModel({
    super.activeRequestId,
    super.userVerificationStatus,
    super.startupVerificationStatus,
    super.latestRequestStatus,
    super.reviewNote,
    super.reviewedAt,
    super.documents,
    super.history,
  });

  factory VerificationStatusModel.fromJson(Map<String, dynamic> json) {
    final docsJson = json['documents'] as List<dynamic>?;
    final historyJson = json['history'] as List<dynamic>?;

    return VerificationStatusModel(
      activeRequestId: (json['activeRequestId'] as num?)?.toInt(),
      userVerificationStatus:
          (json['userVerificationStatus'] as String?) ?? 'Unverified',
      startupVerificationStatus: json['startupVerificationStatus'] as String?,
      latestRequestStatus: json['latestRequestStatus'] as String?,
      reviewNote: json['reviewNote'] as String?,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : null,
      documents: docsJson
              ?.whereType<Map<String, dynamic>>()
              .map(VerificationDocumentModel.fromJson)
              .toList() ??
          const [],
      history: historyJson
              ?.whereType<Map<String, dynamic>>()
              .map(VerificationReviewHistoryItemModel.fromJson)
              .toList() ??
          const [],
    );
  }
}

class AdminVerificationRequestSummaryModel
    extends AdminVerificationRequestSummary {
  const AdminVerificationRequestSummaryModel({
    required super.id,
    required super.accountType,
    super.userId,
    super.applicantName,
    super.applicantEmail,
    super.startupId,
    super.startupName,
    required super.status,
    required super.targetVerificationStatus,
    required super.submittedAt,
    super.reviewedByUserId,
    super.reviewedAt,
    super.reviewNote,
    super.documentCount,
  });

  factory AdminVerificationRequestSummaryModel.fromJson(
      Map<String, dynamic> json) {
    final startupId = (json['startupId'] as num?)?.toInt();
    return AdminVerificationRequestSummaryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      accountType: (json['accountType'] as String?) ??
          (startupId != null ? 'Startup' : 'Investor'),
      userId: (json['userId'] as num?)?.toInt(),
      applicantName: json['applicantName'] as String?,
      applicantEmail: json['applicantEmail'] as String?,
      startupId: startupId,
      startupName: json['startupName'] as String?,
      status: (json['status'] as String?) ?? 'Pending',
      targetVerificationStatus:
          (json['targetVerificationStatus'] as String?) ?? 'Unverified',
      submittedAt: json['submittedAt'] != null
          ? (DateTime.tryParse(json['submittedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      reviewedByUserId: (json['reviewedByUserId'] as num?)?.toInt(),
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : null,
      reviewNote: json['reviewNote'] as String?,
      documentCount: (json['documentCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminVerificationPagedResultModel extends AdminVerificationPagedResult {
  const AdminVerificationPagedResultModel({
    required super.items,
    required super.pageNumber,
    required super.pageSize,
    required super.totalCount,
    required super.totalPages,
    required super.hasPreviousPage,
    required super.hasNextPage,
  });

  factory AdminVerificationPagedResultModel.fromJson(
      Map<String, dynamic> json) {
    final itemsList = (json['items'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(AdminVerificationRequestSummaryModel.fromJson)
            .toList() ??
        const <AdminVerificationRequestSummaryModel>[];

    final pageNumber = (json['pageNumber'] as num?)?.toInt() ?? 1;
    final pageSize = (json['pageSize'] as num?)?.toInt() ?? 20;
    final totalCount = (json['totalCount'] as num?)?.toInt() ?? itemsList.length;
    final totalPages = (json['totalPages'] as num?)?.toInt() ??
        (pageSize > 0 ? ((totalCount + pageSize - 1) ~/ pageSize) : 1);

    return AdminVerificationPagedResultModel(
      items: itemsList,
      pageNumber: pageNumber,
      pageSize: pageSize,
      totalCount: totalCount,
      totalPages: totalPages,
      hasPreviousPage:
          (json['hasPreviousPage'] as bool?) ?? (pageNumber > 1),
      hasNextPage:
          (json['hasNextPage'] as bool?) ?? (pageNumber < totalPages),
    );
  }
}

class AdminVerificationRequestDetailModel
    extends AdminVerificationRequestDetail {
  const AdminVerificationRequestDetailModel({
    required super.id,
    required super.accountType,
    super.userId,
    super.applicantName,
    super.applicantEmail,
    super.startupId,
    super.startupName,
    required super.status,
    required super.targetVerificationStatus,
    required super.submittedAt,
    super.reviewedByUserId,
    super.reviewedByName,
    super.reviewedAt,
    super.reviewNote,
    super.documents,
    super.previousReviews,
  });

  factory AdminVerificationRequestDetailModel.fromJson(
      Map<String, dynamic> json) {
    final startupId = (json['startupId'] as num?)?.toInt();
    final docsJson = json['documents'] as List<dynamic>?;
    final prevJson = json['previousReviews'] as List<dynamic>?;

    return AdminVerificationRequestDetailModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      accountType: (json['accountType'] as String?) ??
          (startupId != null ? 'Startup' : 'Investor'),
      userId: (json['userId'] as num?)?.toInt(),
      applicantName: json['applicantName'] as String?,
      applicantEmail: json['applicantEmail'] as String?,
      startupId: startupId,
      startupName: json['startupName'] as String?,
      status: (json['status'] as String?) ?? 'Pending',
      targetVerificationStatus:
          (json['targetVerificationStatus'] as String?) ?? 'Unverified',
      submittedAt: json['submittedAt'] != null
          ? (DateTime.tryParse(json['submittedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      reviewedByUserId: (json['reviewedByUserId'] as num?)?.toInt(),
      reviewedByName: json['reviewedByName'] as String?,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : null,
      reviewNote: json['reviewNote'] as String?,
      documents: docsJson
              ?.whereType<Map<String, dynamic>>()
              .map(VerificationDocumentModel.fromJson)
              .toList() ??
          const [],
      previousReviews: prevJson
              ?.whereType<Map<String, dynamic>>()
              .map(VerificationReviewHistoryItemModel.fromJson)
              .toList() ??
          const [],
    );
  }
}
