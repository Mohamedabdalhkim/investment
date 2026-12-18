import 'dart:typed_data';
import 'package:equatable/equatable.dart';

class VerificationDocumentEntity extends Equatable {
  const VerificationDocumentEntity({
    required this.id,
    required this.fileId,
    required this.docType,
    required this.status,
    required this.downloadUrl,
    this.fileName,
  });

  final int id;
  final int fileId;
  final String docType;
  final String status;
  final String downloadUrl;
  final String? fileName;

  @override
  List<Object?> get props => [id, fileId, docType, status, downloadUrl, fileName];
}

class VerificationReviewHistoryItemEntity extends Equatable {
  const VerificationReviewHistoryItemEntity({
    required this.requestId,
    required this.status,
    required this.submittedAt,
    this.reviewedByUserId,
    this.reviewedByName,
    this.reviewedAt,
    this.reviewNote,
  });

  final int requestId;
  final String status;
  final DateTime submittedAt;
  final int? reviewedByUserId;
  final String? reviewedByName;
  final DateTime? reviewedAt;
  final String? reviewNote;

  @override
  List<Object?> get props => [
        requestId,
        status,
        submittedAt,
        reviewedByUserId,
        reviewedByName,
        reviewedAt,
        reviewNote,
      ];
}

class VerificationStatusEntity extends Equatable {
  const VerificationStatusEntity({
    this.activeRequestId,
    this.userVerificationStatus = 'Unverified',
    this.startupVerificationStatus,
    this.latestRequestStatus,
    this.reviewNote,
    this.reviewedAt,
    this.documents = const [],
    this.history = const [],
  });

  final int? activeRequestId;
  final String userVerificationStatus;
  final String? startupVerificationStatus;
  final String? latestRequestStatus;
  final String? reviewNote;
  final DateTime? reviewedAt;
  final List<VerificationDocumentEntity> documents;
  final List<VerificationReviewHistoryItemEntity> history;

  bool get isInvestorApproved =>
      userVerificationStatus.toLowerCase() == 'approved' ||
      userVerificationStatus.toLowerCase() == 'verified';

  bool get isStartupApproved =>
      startupVerificationStatus?.toLowerCase() == 'approved' ||
      startupVerificationStatus?.toLowerCase() == 'verified';

  @override
  List<Object?> get props => [
        activeRequestId,
        userVerificationStatus,
        startupVerificationStatus,
        latestRequestStatus,
        reviewNote,
        reviewedAt,
        documents,
        history,
      ];
}

class AdminVerificationRequestSummary extends Equatable {
  const AdminVerificationRequestSummary({
    required this.id,
    required this.accountType,
    this.userId,
    this.applicantName,
    this.applicantEmail,
    this.startupId,
    this.startupName,
    required this.status,
    required this.targetVerificationStatus,
    required this.submittedAt,
    this.reviewedByUserId,
    this.reviewedAt,
    this.reviewNote,
    this.documentCount = 0,
  });

  final int id;
  final String accountType;
  final int? userId;
  final String? applicantName;
  final String? applicantEmail;
  final int? startupId;
  final String? startupName;
  final String status;
  final String targetVerificationStatus;
  final DateTime submittedAt;
  final int? reviewedByUserId;
  final DateTime? reviewedAt;
  final String? reviewNote;
  final int documentCount;

  bool get canReview {
    final s = status.toLowerCase().replaceAll('_', '');
    return s == 'pending' || s == 'underreview';
  }

  @override
  List<Object?> get props => [
        id,
        accountType,
        userId,
        applicantName,
        applicantEmail,
        startupId,
        startupName,
        status,
        targetVerificationStatus,
        submittedAt,
        reviewedByUserId,
        reviewedAt,
        reviewNote,
        documentCount,
      ];
}

class AdminVerificationPagedResult extends Equatable {
  const AdminVerificationPagedResult({
    required this.items,
    required this.pageNumber,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });

  final List<AdminVerificationRequestSummary> items;
  final int pageNumber;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasPreviousPage;
  final bool hasNextPage;

  @override
  List<Object?> get props => [
        items,
        pageNumber,
        pageSize,
        totalCount,
        totalPages,
        hasPreviousPage,
        hasNextPage,
      ];
}

class AdminVerificationRequestDetail extends Equatable {
  const AdminVerificationRequestDetail({
    required this.id,
    required this.accountType,
    this.userId,
    this.applicantName,
    this.applicantEmail,
    this.startupId,
    this.startupName,
    required this.status,
    required this.targetVerificationStatus,
    required this.submittedAt,
    this.reviewedByUserId,
    this.reviewedByName,
    this.reviewedAt,
    this.reviewNote,
    this.documents = const [],
    this.previousReviews = const [],
  });

  final int id;
  final String accountType;
  final int? userId;
  final String? applicantName;
  final String? applicantEmail;
  final int? startupId;
  final String? startupName;
  final String status;
  final String targetVerificationStatus;
  final DateTime submittedAt;
  final int? reviewedByUserId;
  final String? reviewedByName;
  final DateTime? reviewedAt;
  final String? reviewNote;
  final List<VerificationDocumentEntity> documents;
  final List<VerificationReviewHistoryItemEntity> previousReviews;

  bool get canReview {
    final s = status.toLowerCase().replaceAll('_', '');
    return s == 'pending' || s == 'underreview';
  }

  @override
  List<Object?> get props => [
        id,
        accountType,
        userId,
        applicantName,
        applicantEmail,
        startupId,
        startupName,
        status,
        targetVerificationStatus,
        submittedAt,
        reviewedByUserId,
        reviewedByName,
        reviewedAt,
        reviewNote,
        documents,
        previousReviews,
      ];
}

class DownloadedVerificationDocument extends Equatable {
  const DownloadedVerificationDocument({
    required this.documentId,
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });

  final int documentId;
  final Uint8List bytes;
  final String contentType;
  final String fileName;

  bool get isPdf =>
      contentType.toLowerCase().contains('pdf') ||
      fileName.toLowerCase().endsWith('.pdf');

  bool get isImage =>
      contentType.toLowerCase().startsWith('image/') ||
      fileName.toLowerCase().endsWith('.png') ||
      fileName.toLowerCase().endsWith('.jpg') ||
      fileName.toLowerCase().endsWith('.jpeg');

  @override
  List<Object?> get props => [documentId, bytes, contentType, fileName];
}
