import 'package:equatable/equatable.dart';

sealed class AdminEvent extends Equatable {
  const AdminEvent();

  @override
  List<Object?> get props => [];
}

final class LoadAdminVerificationRequestsEvent extends AdminEvent {
  const LoadAdminVerificationRequestsEvent({
    this.pageNumber = 1,
    this.pageSize = 20,
    this.accountType,
    this.status,
    this.submittedFrom,
    this.submittedTo,
    this.clearDateRange = false,
  });

  final int pageNumber;
  final int pageSize;
  final String? accountType;
  final String? status;
  final DateTime? submittedFrom;
  final DateTime? submittedTo;
  final bool clearDateRange;

  @override
  List<Object?> get props => [
        pageNumber,
        pageSize,
        accountType,
        status,
        submittedFrom,
        submittedTo,
        clearDateRange,
      ];
}

final class LoadAdminVerificationDetailEvent extends AdminEvent {
  const LoadAdminVerificationDetailEvent(this.requestId);

  final int requestId;

  @override
  List<Object?> get props => [requestId];
}

final class ApproveAdminVerificationEvent extends AdminEvent {
  const ApproveAdminVerificationEvent({
    required this.requestId,
    this.reviewNote,
  });

  final int requestId;
  final String? reviewNote;

  @override
  List<Object?> get props => [requestId, reviewNote];
}

final class RejectAdminVerificationEvent extends AdminEvent {
  const RejectAdminVerificationEvent({
    required this.requestId,
    required this.reason,
  });

  final int requestId;
  final String reason;

  @override
  List<Object?> get props => [requestId, reason];
}

final class DownloadAdminVerificationDocumentEvent extends AdminEvent {
  const DownloadAdminVerificationDocumentEvent({
    required this.documentId,
    this.fileName,
  });

  final int documentId;
  final String? fileName;

  @override
  List<Object?> get props => [documentId, fileName];
}

final class ClearAdminFeedbackEvent extends AdminEvent {
  const ClearAdminFeedbackEvent();
}

final class ClearAdminDownloadedDocumentEvent extends AdminEvent {
  const ClearAdminDownloadedDocumentEvent();
}
