import 'dart:io';
import 'dart:typed_data';
import '../entities/admin.dart';

abstract interface class AdminRepository {
  Future<AdminVerificationPagedResult> getVerificationRequests({
    int pageNumber = 1,
    int pageSize = 20,
    String? accountType,
    String? status,
    DateTime? submittedFrom,
    DateTime? submittedTo,
  });

  Future<AdminVerificationRequestDetail> getVerificationRequestDetail(
      int requestId);

  Future<AdminVerificationRequestDetail> approveVerificationRequest(
    int requestId, {
    String? reviewNote,
  });

  Future<AdminVerificationRequestDetail> rejectVerificationRequest(
    int requestId, {
    required String reason,
  });

  Future<DownloadedVerificationDocument> downloadVerificationDocument(
    int documentId, {
    String? fallbackFileName,
  });

  Future<VerificationStatusEntity> getMyVerificationStatus({String? scope});

  Future<Map<String, dynamic>> submitVerification({
    int? startupId,
    required String documentType,
    String? notes,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  });
}
