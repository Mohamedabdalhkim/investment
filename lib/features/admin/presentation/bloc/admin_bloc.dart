import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/network_exceptions.dart';
import '../../domain/repositories/admin_repository.dart';
import 'admin_event.dart';
import 'admin_state.dart';

class AdminBloc extends Bloc<AdminEvent, AdminState> {
  AdminBloc({required this.repository}) : super(const AdminState()) {
    on<LoadAdminVerificationRequestsEvent>(_onLoadRequests);
    on<LoadAdminVerificationDetailEvent>(_onLoadDetail);
    on<ApproveAdminVerificationEvent>(_onApprove);
    on<RejectAdminVerificationEvent>(_onReject);
    on<DownloadAdminVerificationDocumentEvent>(_onDownloadDocument);
    on<ClearAdminFeedbackEvent>(_onClearFeedback);
    on<ClearAdminDownloadedDocumentEvent>(_onClearDownloadedDocument);
  }

  final AdminRepository repository;
  AdminRepository get _repository => repository;

  Future<void> _onLoadRequests(
    LoadAdminVerificationRequestsEvent event,
    Emitter<AdminState> emit,
  ) async {
    final accountType = event.accountType ?? state.accountTypeFilter;
    final status = event.status ?? state.statusFilter;
    final submittedFrom = event.clearDateRange
        ? null
        : (event.submittedFrom ?? state.submittedFromFilter);
    final submittedTo = event.clearDateRange
        ? null
        : (event.submittedTo ?? state.submittedToFilter);

    emit(
      state.copyWith(
        isLoadingList: true,
        accountTypeFilter: accountType,
        statusFilter: status,
        submittedFromFilter: submittedFrom,
        submittedToFilter: submittedTo,
        clearDateFilters: event.clearDateRange,
        currentPage: event.pageNumber,
        pageSize: event.pageSize,
        clearErrorMessage: true,
        clearActionSuccessMessage: true,
        isUnauthorized: false,
      ),
    );

    try {
      final result = await _repository.getVerificationRequests(
        pageNumber: event.pageNumber,
        pageSize: event.pageSize,
        accountType: accountType == 'All' ? null : accountType,
        status: status == 'All' ? null : status,
        submittedFrom: submittedFrom,
        submittedTo: submittedTo,
      );

      emit(
        state.copyWith(
          isLoadingList: false,
          requestsPage: result,
          currentPage: result.pageNumber,
          clearErrorMessage: true,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isLoadingList: false,
          errorMessage: e.message,
          isUnauthorized: e.statusCode == 401 || e.statusCode == 403,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingList: false,
          errorMessage: 'Failed to load verification requests: $e',
        ),
      );
    }
  }

  Future<void> _onLoadDetail(
    LoadAdminVerificationDetailEvent event,
    Emitter<AdminState> emit,
  ) async {
    emit(
      state.copyWith(
        isLoadingDetail: true,
        clearErrorMessage: true,
        clearActionSuccessMessage: true,
      ),
    );

    try {
      final detail =
          await _repository.getVerificationRequestDetail(event.requestId);
      emit(
        state.copyWith(
          isLoadingDetail: false,
          selectedDetail: detail,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isLoadingDetail: false,
          errorMessage: e.message,
          isUnauthorized: e.statusCode == 401 || e.statusCode == 403,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingDetail: false,
          errorMessage: 'Failed to load request details: $e',
        ),
      );
    }
  }

  Future<void> _onApprove(
    ApproveAdminVerificationEvent event,
    Emitter<AdminState> emit,
  ) async {
    if (state.isSubmittingDecision) return;

    emit(
      state.copyWith(
        isSubmittingDecision: true,
        clearErrorMessage: true,
        clearActionSuccessMessage: true,
      ),
    );

    try {
      final updatedDetail = await _repository.approveVerificationRequest(
        event.requestId,
        reviewNote: event.reviewNote,
      );

      final refreshedList = await _repository.getVerificationRequests(
        pageNumber: state.currentPage,
        pageSize: state.pageSize,
        accountType:
            state.accountTypeFilter == 'All' ? null : state.accountTypeFilter,
        status: state.statusFilter == 'All' ? null : state.statusFilter,
        submittedFrom: state.submittedFromFilter,
        submittedTo: state.submittedToFilter,
      );

      emit(
        state.copyWith(
          isSubmittingDecision: false,
          selectedDetail: updatedDetail,
          requestsPage: refreshedList,
          actionSuccessMessage:
              'Verification request #${event.requestId} approved successfully.',
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isSubmittingDecision: false,
          errorMessage: e.message,
          isUnauthorized: e.statusCode == 401 || e.statusCode == 403,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmittingDecision: false,
          errorMessage: 'Failed to approve verification request: $e',
        ),
      );
    }
  }

  Future<void> _onReject(
    RejectAdminVerificationEvent event,
    Emitter<AdminState> emit,
  ) async {
    if (state.isSubmittingDecision) return;

    final trimmedReason = event.reason.trim();
    if (trimmedReason.isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'A non-empty rejection reason is required.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isSubmittingDecision: true,
        clearErrorMessage: true,
        clearActionSuccessMessage: true,
      ),
    );

    try {
      final updatedDetail = await _repository.rejectVerificationRequest(
        event.requestId,
        reason: trimmedReason,
      );

      final refreshedList = await _repository.getVerificationRequests(
        pageNumber: state.currentPage,
        pageSize: state.pageSize,
        accountType:
            state.accountTypeFilter == 'All' ? null : state.accountTypeFilter,
        status: state.statusFilter == 'All' ? null : state.statusFilter,
        submittedFrom: state.submittedFromFilter,
        submittedTo: state.submittedToFilter,
      );

      emit(
        state.copyWith(
          isSubmittingDecision: false,
          selectedDetail: updatedDetail,
          requestsPage: refreshedList,
          actionSuccessMessage:
              'Verification request #${event.requestId} rejected.',
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isSubmittingDecision: false,
          errorMessage: e.message,
          isUnauthorized: e.statusCode == 401 || e.statusCode == 403,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmittingDecision: false,
          errorMessage: 'Failed to reject verification request: $e',
        ),
      );
    }
  }

  Future<void> _onDownloadDocument(
    DownloadAdminVerificationDocumentEvent event,
    Emitter<AdminState> emit,
  ) async {
    if (state.isDownloadingDocument) return;

    emit(
      state.copyWith(
        isDownloadingDocument: true,
        clearDownloadedDocument: true,
        clearErrorMessage: true,
      ),
    );

    try {
      final doc = await _repository.downloadVerificationDocument(
        event.documentId,
        fallbackFileName: event.fileName,
      );

      emit(
        state.copyWith(
          isDownloadingDocument: false,
          downloadedDocument: doc,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isDownloadingDocument: false,
          errorMessage: e.message,
          isUnauthorized: e.statusCode == 401 || e.statusCode == 403,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isDownloadingDocument: false,
          errorMessage: 'Failed to download verification document: $e',
        ),
      );
    }
  }

  void _onClearFeedback(
    ClearAdminFeedbackEvent event,
    Emitter<AdminState> emit,
  ) {
    emit(
      state.copyWith(
        clearErrorMessage: true,
        clearActionSuccessMessage: true,
      ),
    );
  }

  void _onClearDownloadedDocument(
    ClearAdminDownloadedDocumentEvent event,
    Emitter<AdminState> emit,
  ) {
    emit(state.copyWith(clearDownloadedDocument: true));
  }
}
