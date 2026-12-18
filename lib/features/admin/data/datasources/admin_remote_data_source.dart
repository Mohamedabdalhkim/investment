import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/network_exceptions.dart';
import '../../domain/entities/admin.dart';
import '../models/admin_model.dart';

abstract interface class AdminRemoteDataSource {
  Future<AdminVerificationPagedResultModel> getVerificationRequests({
    int pageNumber = 1,
    int pageSize = 20,
    String? accountType,
    String? status,
    DateTime? submittedFrom,
    DateTime? submittedTo,
  });

  Future<AdminVerificationRequestDetailModel> getVerificationRequestDetail(
      int requestId);

  Future<AdminVerificationRequestDetailModel> approveVerificationRequest(
    int requestId, {
    String? reviewNote,
  });

  Future<AdminVerificationRequestDetailModel> rejectVerificationRequest(
    int requestId, {
    required String reason,
  });

  Future<DownloadedVerificationDocument> downloadVerificationDocument(
    int documentId, {
    String? fallbackFileName,
  });

  Future<VerificationStatusModel> getMyVerificationStatus({String? scope});

  Future<Map<String, dynamic>> submitVerification({
    int? startupId,
    required String documentType,
    String? notes,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  });
}

class AdminRemoteDataSourceImpl implements AdminRemoteDataSource {
  AdminRemoteDataSourceImpl({required this.apiClient});

  final ApiClient apiClient;

  Map<String, dynamic> _extractDataMap(dynamic response) {
    if (response is Map<String, dynamic>) {
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return data;
      }
      return response;
    }
    throw ApiException('Unexpected response format from server.');
  }

  @override
  Future<AdminVerificationPagedResultModel> getVerificationRequests({
    int pageNumber = 1,
    int pageSize = 20,
    String? accountType,
    String? status,
    DateTime? submittedFrom,
    DateTime? submittedTo,
  }) async {
    final queryParams = <String, dynamic>{
      'PageNumber': pageNumber,
      'PageSize': pageSize,
    };

    if (accountType != null &&
        accountType.trim().isNotEmpty &&
        accountType.trim().toLowerCase() != 'all') {
      queryParams['AccountType'] = accountType.trim();
    }
    if (status != null &&
        status.trim().isNotEmpty &&
        status.trim().toLowerCase() != 'all') {
      queryParams['Status'] = status.trim();
    }
    if (submittedFrom != null) {
      queryParams['SubmittedFrom'] = submittedFrom.toUtc().toIso8601String();
    }
    if (submittedTo != null) {
      queryParams['SubmittedTo'] = submittedTo.toUtc().toIso8601String();
    }

    final response = await apiClient.get(
      '/api/verifications/admin/requests',
      queryParameters: queryParams,
    );

    final dataMap = _extractDataMap(response);
    return AdminVerificationPagedResultModel.fromJson(dataMap);
  }

  @override
  Future<AdminVerificationRequestDetailModel> getVerificationRequestDetail(
      int requestId) async {
    final response = await apiClient.get(
      '/api/verifications/admin/requests/$requestId',
    );
    final dataMap = _extractDataMap(response);
    return AdminVerificationRequestDetailModel.fromJson(dataMap);
  }

  @override
  Future<AdminVerificationRequestDetailModel> approveVerificationRequest(
    int requestId, {
    String? reviewNote,
  }) async {
    final response = await apiClient.post(
      '/api/verifications/admin/requests/$requestId/approve',
      data: {
        if (reviewNote != null && reviewNote.trim().isNotEmpty)
          'reviewNote': reviewNote.trim(),
      },
    );
    final dataMap = _extractDataMap(response);
    return AdminVerificationRequestDetailModel.fromJson(dataMap);
  }

  @override
  Future<AdminVerificationRequestDetailModel> rejectVerificationRequest(
    int requestId, {
    required String reason,
  }) async {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ApiException(
        'A rejection reason is required.',
        statusCode: 400,
      );
    }

    final response = await apiClient.post(
      '/api/verifications/admin/requests/$requestId/reject',
      data: {
        'reason': trimmedReason,
        'reviewNote': trimmedReason,
      },
    );
    final dataMap = _extractDataMap(response);
    return AdminVerificationRequestDetailModel.fromJson(dataMap);
  }

  @override
  Future<DownloadedVerificationDocument> downloadVerificationDocument(
    int documentId, {
    String? fallbackFileName,
  }) async {
    try {
      final response = await apiClient.rawDio.get<List<int>>(
        '/api/verifications/documents/$documentId/download',
        options: Options(
          responseType: ResponseType.bytes,
          headers: {
            'Accept': '*/*',
          },
        ),
      );

      final bytes = Uint8List.fromList(response.data ?? const <int>[]);
      if (bytes.isEmpty) {
        throw ApiException(
          'Downloaded document is empty.',
          statusCode: 404,
        );
      }

      final contentType =
          response.headers.value(Headers.contentTypeHeader) ??
              'application/octet-stream';

      String resolvedFileName = fallbackFileName ?? 'document_$documentId';
      final contentDisposition =
          response.headers.value('content-disposition') ?? '';
      final fileNameMatch =
          RegExp(r'filename="?([^";]+)"?', caseSensitive: false)
              .firstMatch(contentDisposition);
      if (fileNameMatch != null && fileNameMatch.group(1) != null) {
        resolvedFileName = fileNameMatch.group(1)!.trim();
      } else if (!resolvedFileName.contains('.')) {
        if (contentType.toLowerCase().contains('pdf')) {
          resolvedFileName = '$resolvedFileName.pdf';
        } else if (contentType.toLowerCase().contains('png')) {
          resolvedFileName = '$resolvedFileName.png';
        } else if (contentType.toLowerCase().contains('jpeg') ||
            contentType.toLowerCase().contains('jpg')) {
          resolvedFileName = '$resolvedFileName.jpg';
        }
      }

      return DownloadedVerificationDocument(
        documentId: documentId,
        bytes: bytes,
        contentType: contentType,
        fileName: resolvedFileName,
      );
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      if (statusCode == 401) {
        throw ApiException(
          'Session expired. Please sign in again.',
          statusCode: 401,
        );
      }
      if (statusCode == 403) {
        throw ApiException(
          'You are not authorized to access this verification document.',
          statusCode: 403,
        );
      }
      if (statusCode == 404) {
        throw ApiException(
          'Verification document not found on server.',
          statusCode: 404,
        );
      }
      throw ApiException(
        'Failed to download verification document.',
        statusCode: statusCode,
      );
    }
  }

  @override
  Future<VerificationStatusModel> getMyVerificationStatus({String? scope}) async {
    final query = scope != null && scope.isNotEmpty ? {'scope': scope} : null;
    final response = await apiClient.get('/api/verifications/status', queryParameters: query);
    final dataMap = _extractDataMap(response);
    return VerificationStatusModel.fromJson(dataMap);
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
    final normalizedDocType =
        VerificationDocumentModel.normalizeDocTypeForApi(documentType);

    final hasMemoryBytes = fileBytes != null && fileBytes.isNotEmpty;
    final hasFileOnDisk = !kIsWeb && file != null && file.existsSync();

    if (hasMemoryBytes || hasFileOnDisk) {
      final resolvedName = fileName ??
          (hasMemoryBytes
              ? 'verification_document.pdf'
              : file!.path.split(RegExp(r'[\\/]')).last);

      final MultipartFile multipartFile;
      if (hasMemoryBytes) {
        multipartFile = MultipartFile.fromBytes(
          fileBytes,
          filename: resolvedName,
        );
      } else {
        multipartFile = await MultipartFile.fromFile(
          file!.path,
          filename: resolvedName,
        );
      }

      final formMap = <String, dynamic>{
        'DocumentType': normalizedDocType,
        'documents': multipartFile,
      };
      if (startupId != null) {
        formMap['StartupId'] = startupId;
      }
      if (notes != null && notes.trim().isNotEmpty) {
        formMap['Notes'] = notes.trim();
      }

      final formData = FormData.fromMap(formMap);
      final response = await apiClient.post(
        '/api/verifications/submit',
        data: formData,
      );
      return _extractDataMap(response);
    }

    final payload = <String, dynamic>{
      'documentType': normalizedDocType,
    };
    if (startupId != null) {
      payload['startupId'] = startupId;
    }
    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await apiClient.post(
      '/api/verifications/request',
      data: payload,
    );
    return _extractDataMap(response);
  }
}
