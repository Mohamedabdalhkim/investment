import 'package:equatable/equatable.dart';
import '../../domain/entities/admin.dart';

class AdminState extends Equatable {
  const AdminState({
    this.isLoadingList = false,
    this.isLoadingDetail = false,
    this.isSubmittingDecision = false,
    this.isDownloadingDocument = false,
    this.requestsPage,
    this.selectedDetail,
    this.downloadedDocument,
    this.accountTypeFilter = 'All',
    this.statusFilter = 'All',
    this.submittedFromFilter,
    this.submittedToFilter,
    this.currentPage = 1,
    this.pageSize = 20,
    this.errorMessage,
    this.actionSuccessMessage,
    this.isUnauthorized = false,
  });

  final bool isLoadingList;
  final bool isLoadingDetail;
  final bool isSubmittingDecision;
  final bool isDownloadingDocument;
  final AdminVerificationPagedResult? requestsPage;
  final AdminVerificationRequestDetail? selectedDetail;
  final DownloadedVerificationDocument? downloadedDocument;
  final String accountTypeFilter;
  final String statusFilter;
  final DateTime? submittedFromFilter;
  final DateTime? submittedToFilter;
  final int currentPage;
  final int pageSize;
  final String? errorMessage;
  final String? actionSuccessMessage;
  final bool isUnauthorized;

  List<AdminVerificationRequestSummary> get requests =>
      requestsPage?.items ?? const [];

  AdminState copyWith({
    bool? isLoadingList,
    bool? isLoadingDetail,
    bool? isSubmittingDecision,
    bool? isDownloadingDocument,
    AdminVerificationPagedResult? requestsPage,
    AdminVerificationRequestDetail? selectedDetail,
    bool clearSelectedDetail = false,
    DownloadedVerificationDocument? downloadedDocument,
    bool clearDownloadedDocument = false,
    String? accountTypeFilter,
    String? statusFilter,
    DateTime? submittedFromFilter,
    DateTime? submittedToFilter,
    bool clearDateFilters = false,
    int? currentPage,
    int? pageSize,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? actionSuccessMessage,
    bool clearActionSuccessMessage = false,
    bool? isUnauthorized,
  }) {
    return AdminState(
      isLoadingList: isLoadingList ?? this.isLoadingList,
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      isSubmittingDecision: isSubmittingDecision ?? this.isSubmittingDecision,
      isDownloadingDocument:
          isDownloadingDocument ?? this.isDownloadingDocument,
      requestsPage: requestsPage ?? this.requestsPage,
      selectedDetail:
          clearSelectedDetail ? null : (selectedDetail ?? this.selectedDetail),
      downloadedDocument: clearDownloadedDocument
          ? null
          : (downloadedDocument ?? this.downloadedDocument),
      accountTypeFilter: accountTypeFilter ?? this.accountTypeFilter,
      statusFilter: statusFilter ?? this.statusFilter,
      submittedFromFilter: clearDateFilters
          ? null
          : (submittedFromFilter ?? this.submittedFromFilter),
      submittedToFilter: clearDateFilters
          ? null
          : (submittedToFilter ?? this.submittedToFilter),
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      actionSuccessMessage: clearActionSuccessMessage
          ? null
          : (actionSuccessMessage ?? this.actionSuccessMessage),
      isUnauthorized: isUnauthorized ?? this.isUnauthorized,
    );
  }

  @override
  List<Object?> get props => [
        isLoadingList,
        isLoadingDetail,
        isSubmittingDecision,
        isDownloadingDocument,
        requestsPage,
        selectedDetail,
        downloadedDocument,
        accountTypeFilter,
        statusFilter,
        submittedFromFilter,
        submittedToFilter,
        currentPage,
        pageSize,
        errorMessage,
        actionSuccessMessage,
        isUnauthorized,
      ];
}
