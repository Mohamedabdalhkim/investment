import 'dart:io';
import 'dart:typed_data';
import '../../domain/entities/admin.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl({required this.remoteDataSource});

  final AdminRemoteDataSource remoteDataSource;

  @override
  Future<AdminVerificationPagedResult> getVerificationRequests({
    int pageNumber = 1,
    int pageSize = 20,
    String? accountType,
    String? status,
    DateTime? submittedFrom,
    DateTime? submittedTo,
  }) {
    return remoteDataSource.getVerificationRequests(
      pageNumber: pageNumber,
      pageSize: pageSize,
      accountType: accountType,
      status: status,
      submittedFrom: submittedFrom,
      submittedTo: submittedTo,
    );
  }

  @override
  Future<AdminVerificationRequestDetail> getVerificationRequestDetail(
      int requestId) {
    return remoteDataSource.getVerificationRequestDetail(requestId);
  }

  @override
  Future<AdminVerificationRequestDetail> approveVerificationRequest(
    int requestId, {
    String? reviewNote,
  }) {
    return remoteDataSource.approveVerificationRequest(
      requestId,
      reviewNote: reviewNote,
    );
  }

  @override
  Future<AdminVerificationRequestDetail> rejectVerificationRequest(
    int requestId, {
    required String reason,
  }) {
    return remoteDataSource.rejectVerificationRequest(
      requestId,
      reason: reason,
    );
  }

  @override
  Future<DownloadedVerificationDocument> downloadVerificationDocument(
    int documentId, {
    String? fallbackFileName,
  }) {
    return remoteDataSource.downloadVerificationDocument(
      documentId,
      fallbackFileName: fallbackFileName,
    );
  }

  @override
  Future<VerificationStatusEntity> getMyVerificationStatus({String? scope}) {
    return remoteDataSource.getMyVerificationStatus(scope: scope);
  }

  @override
  Future<Map<String, dynamic>> submitVerification({
    int? startupId,
    required String documentType,
    String? notes,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  }) {
    return remoteDataSource.submitVerification(
      startupId: startupId,
      documentType: documentType,
      notes: notes,
      file: file,
      fileBytes: fileBytes,
      fileName: fileName,
    );
  }
}
