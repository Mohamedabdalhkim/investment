import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/network_exceptions.dart';
import '../../../admin/data/models/admin_model.dart';
import '../../domain/entities/startups.dart';
import '../models/startups_model.dart';

abstract interface class StartupsDataSource {
  Future<StartupModel?> getMyStartup();
  Future<StartupModel> saveStartup(StartupModel startup);
  Future<void> submitVerification({
    required String startupId,
    required String documentType,
    required String registrationNumber,
    String? note,
    File? documentFile,
    Uint8List? documentBytes,
    String? documentFileName,
  });
  Future<VerificationStatusModel> getVerificationStatus();

  // Pitch Deck & Media
  Future<String> uploadPitchDeck(
    String startupId, [
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  ]);
  Future<String?> uploadStartupMedia(
    String startupId, {
    required String mediaType,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  });
  Future<Uint8List> downloadPitchDeckBytes(String startupId);
  Future<void> deletePitchDeck(String startupId);

  // Milestones CRUD
  Future<List<MilestoneModel>> getMilestones(String startupId);
  Future<MilestoneModel> createMilestone(
    String startupId, {
    required String title,
    String? description,
    DateTime? targetDate,
  });
  Future<MilestoneModel> updateMilestone(
    String startupId,
    String milestoneId, {
    String? title,
    String? description,
    DateTime? targetDate,
    bool? isCompleted,
    String? status,
  });
  Future<bool> deleteMilestone(String startupId, String milestoneId);
}

class StartupsLocalDataSourceImpl implements StartupsDataSource {
  static final StartupsLocalDataSourceImpl _instance =
      StartupsLocalDataSourceImpl._internal();

  factory StartupsLocalDataSourceImpl() => _instance;

  StartupsLocalDataSourceImpl._internal() {
    // Initially null so founder sees the "Create your startup profile" flow
    currentStartup = null;
  }

  StartupModel? currentStartup;

  @override
  Future<StartupModel?> getMyStartup() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return currentStartup;
  }

  @override
  Future<StartupModel> saveStartup(StartupModel startup) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    currentStartup = startup;
    return currentStartup!;
  }

  VerificationStatusModel _localVerificationStatus =
      const VerificationStatusModel(userVerificationStatus: 'Unverified');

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
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final normalizedDocType =
        VerificationDocumentModel.normalizeDocTypeForApi(documentType);
    if (currentStartup != null && currentStartup!.id == startupId) {
      currentStartup = StartupModel.fromEntity(
        currentStartup!.copyWith(
          verificationStatus: 'pending',
          profileCompletion: 95,
        ),
      );
    }
    _localVerificationStatus = VerificationStatusModel(
      activeRequestId: 1,
      userVerificationStatus: 'Pending',
      startupVerificationStatus: 'Pending',
      latestRequestStatus: 'Pending',
      reviewNote: 'Reg: $registrationNumber${note != null && note.isNotEmpty ? ". $note" : ""}',
      documents: [
        VerificationDocumentModel(
          id: 1,
          fileId: 1,
          docType: normalizedDocType,
          status: 'Pending',
          downloadUrl: '/api/verifications/documents/1/download',
          fileName: documentFileName ??
              (documentFile != null
                  ? documentFile.path.split(RegExp(r'[\\/]')).last
                  : 'verification_document.pdf'),
        ),
      ],
    );
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _localVerificationStatus;
  }

  @override
  Future<String> uploadPitchDeck(
    String startupId, [
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  ]) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final url = '/api/startups/$startupId/pitch-deck';
    if (currentStartup != null && currentStartup!.id == startupId) {
      currentStartup = StartupModel.fromEntity(
        currentStartup!.copyWith(pitchDeckUrl: url),
      );
    }
    return url;
  }

  @override
  Future<String?> uploadStartupMedia(
    String startupId, {
    required String mediaType,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return file?.path;
  }

  @override
  Future<Uint8List> downloadPitchDeckBytes(String startupId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return Uint8List.fromList('Mock PDF content for $startupId'.codeUnits);
  }

  @override
  Future<void> deletePitchDeck(String startupId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (currentStartup != null && currentStartup!.id == startupId) {
      currentStartup = StartupModel.fromEntity(
        currentStartup!.copyWith(pitchDeckUrl: null, pitchDeckFileName: null),
      );
    }
  }

  @override
  Future<List<MilestoneModel>> getMilestones(String startupId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (currentStartup != null && currentStartup!.id == startupId) {
      return currentStartup!.milestones
          .map((m) => MilestoneModel.fromEntity(m))
          .toList();
    }
    return [];
  }

  @override
  Future<MilestoneModel> createMilestone(
    String startupId, {
    required String title,
    String? description,
    DateTime? targetDate,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final milestone = MilestoneModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      startupId: startupId,
      title: title,
      description: description,
      targetDate: targetDate,
      status: 'Planned',
      isCompleted: false,
      createdAt: DateTime.now(),
    );

    if (currentStartup != null && currentStartup!.id == startupId) {
      final updatedMilestones = [...currentStartup!.milestones, milestone];
      currentStartup = StartupModel.fromEntity(
        currentStartup!.copyWith(milestones: updatedMilestones),
      );
    }
    return milestone;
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
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (currentStartup != null && currentStartup!.id == startupId) {
      final index = currentStartup!.milestones.indexWhere((m) => m.id == milestoneId);
      if (index != -1) {
        final existing = currentStartup!.milestones[index];
        final updated = existing.copyWith(
          title: title ?? existing.title,
          description: description ?? existing.description,
          targetDate: targetDate ?? existing.targetDate,
          isCompleted: isCompleted ?? existing.isCompleted,
          status: status ?? existing.status,
          completionDate: (isCompleted == true) ? DateTime.now() : existing.completionDate,
        );
        final list = List<MilestoneEntity>.from(currentStartup!.milestones);
        list[index] = updated;
        currentStartup = StartupModel.fromEntity(
          currentStartup!.copyWith(milestones: list),
        );
        return MilestoneModel.fromEntity(updated);
      }
    }
    return MilestoneModel(
      id: milestoneId,
      startupId: startupId,
      title: title ?? '',
      description: description,
      targetDate: targetDate,
      status: status ?? 'Planned',
      isCompleted: isCompleted ?? false,
    );
  }

  @override
  Future<bool> deleteMilestone(String startupId, String milestoneId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (currentStartup != null && currentStartup!.id == startupId) {
      final updatedMilestones = currentStartup!.milestones
          .where((m) => m.id != milestoneId)
          .toList();
      currentStartup = StartupModel.fromEntity(
        currentStartup!.copyWith(milestones: updatedMilestones),
      );
    }
    return true;
  }
}

class StartupsRemoteDataSourceImpl implements StartupsDataSource {
  StartupsRemoteDataSourceImpl({required this.apiClient});

  final ApiClient apiClient;
  final StartupsLocalDataSourceImpl _fallback = StartupsLocalDataSourceImpl();

  @override
  Future<StartupModel?> getMyStartup() async {
    try {
      final response = await apiClient.get('/api/startups/my');
      final data = response is Map<String, dynamic> ? response['data'] : null;
      if (data == null) {
        return await _fallback.getMyStartup();
      }
      final items = data['items'] as List<dynamic>?;
      if (items != null && items.isNotEmpty) {
        final first = items.first as Map<String, dynamic>;
        final id = first['id'];
        final detailRes = await apiClient.get('/api/startups/$id');
        final detailData = detailRes is Map<String, dynamic> ? detailRes['data'] : null;
        if (detailData != null) {
          return StartupModel.fromJson(detailData as Map<String, dynamic>);
        }
        return StartupModel.fromJson(first);
      }
      return null;
    } catch (_) {
      return await _fallback.getMyStartup();
    }
  }

  @override
  Future<StartupModel> saveStartup(StartupModel startup) async {
    try {
      bool isRemoteImageUrl(String? u) {
        if (u == null) return false;
        final lower = u.trim().toLowerCase();
        if (lower.contains('/files/') || lower.contains('/api/')) return false;
        return lower.startsWith('http://') ||
            lower.startsWith('https://') ||
            lower.startsWith('assets/');
      }

      final payload = {
        'name': startup.name,
        'tagline': startup.tagline,
        'description': startup.description,
        'problem': startup.problem,
        'solution': startup.solution,
        'businessModel': startup.businessModel,
        'targetMarket': startup.targetMarket,
        'industryName': startup.industryName,
        'stageName': startup.stageName,
        'cityName': startup.cityName,
        'websiteUrl': startup.websiteUrl,
        'demoUrl': startup.demoUrl,
        'foundedYear': startup.foundedYear,
        if (isRemoteImageUrl(startup.logoUrl)) 'logoUrl': startup.logoUrl!.trim(),
        if (isRemoteImageUrl(startup.coverImageUrl))
          'coverUrl': startup.coverImageUrl!.trim(),
        'targetRaise': startup.targetRaise,
        'fundingRound': startup.fundingRound,
        'minTicket': startup.minTicket,
        'valuationCap': startup.valuationCap,
        'securityType': startup.securityType,
        'growthRate': startup.growthRate,
        'useOfFunds': startup.useOfFunds,
        'activeUsers': startup.activeUsers,
        'monthlyRevenue': startup.monthlyRevenue,
        'profileCompletion': startup.profileCompletion,
        'tags': <String>[],
      };

      final isExisting = startup.id.isNotEmpty && int.tryParse(startup.id) != null;
      final response = isExisting
          ? await apiClient.put('/api/startups/${startup.id}', data: payload)
          : await apiClient.post('/api/startups', data: payload);

      final data = response is Map<String, dynamic> ? (response['data'] ?? response) : response;
      var savedStartup = data is Map<String, dynamic> ? StartupModel.fromJson(data) : startup;
      savedStartup = StartupModel.fromEntity(
        savedStartup.copyWith(
          businessModel: savedStartup.businessModel.isNotEmpty ? savedStartup.businessModel : startup.businessModel,
          targetMarket: savedStartup.targetMarket.isNotEmpty ? savedStartup.targetMarket : startup.targetMarket,
          targetRaise: startup.targetRaise.isNotEmpty ? startup.targetRaise : savedStartup.targetRaise,
          fundingRound: startup.fundingRound.isNotEmpty ? startup.fundingRound : savedStartup.fundingRound,
          minTicket: startup.minTicket.isNotEmpty ? startup.minTicket : savedStartup.minTicket,
          valuationCap: startup.valuationCap.isNotEmpty ? startup.valuationCap : savedStartup.valuationCap,
          growthRate: startup.growthRate.isNotEmpty ? startup.growthRate : savedStartup.growthRate,
          useOfFunds: startup.useOfFunds.isNotEmpty ? startup.useOfFunds : savedStartup.useOfFunds,
          activeUsers: startup.activeUsers.isNotEmpty ? startup.activeUsers : savedStartup.activeUsers,
          monthlyRevenue: startup.monthlyRevenue.isNotEmpty ? startup.monthlyRevenue : savedStartup.monthlyRevenue,
          pitchDeckUrl: savedStartup.pitchDeckUrl ?? startup.pitchDeckUrl,
          pitchDeckFileName: savedStartup.pitchDeckFileName ?? startup.pitchDeckFileName,
        ),
      );
      final startupId = savedStartup.id.isNotEmpty ? savedStartup.id : startup.id;

      // Sync members to backend if startup is saved in DB
      if (startupId.isNotEmpty && int.tryParse(startupId) != null && startup.members.isNotEmpty) {
        for (final member in startup.members) {
          if (member.id.startsWith('mem-') || int.tryParse(member.id) == null) {
            try {
              await apiClient.post(
                '/api/startups/$startupId/members',
                data: {
                  'fullName': member.fullName,
                  'roleTitle': member.roleTitle,
                  'isCofounder': member.isCofounder,
                  'bio': member.bio ?? '',
                  'equityPercentage': 0,
                },
              );
            } catch (_) {}
          }
        }

        try {
          final detailRes = await apiClient.get('/api/startups/$startupId');
          final detailData = detailRes is Map<String, dynamic> ? detailRes['data'] : null;
          if (detailData is Map<String, dynamic>) {
            final reloaded = StartupModel.fromJson(detailData);
            savedStartup = StartupModel.fromEntity(
              savedStartup.copyWith(
                businessModel: reloaded.businessModel.isNotEmpty ? reloaded.businessModel : savedStartup.businessModel,
                targetMarket: reloaded.targetMarket.isNotEmpty ? reloaded.targetMarket : savedStartup.targetMarket,
                pitchDeckUrl: reloaded.pitchDeckUrl ?? savedStartup.pitchDeckUrl,
                pitchDeckFileName: reloaded.pitchDeckFileName ?? savedStartup.pitchDeckFileName,
              ),
            );
          }
        } catch (_) {}
      }

      _fallback.currentStartup = savedStartup;
      return savedStartup;
    } catch (_) {
      return await _fallback.saveStartup(startup);
    }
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
    final parsedStartupId = int.tryParse(startupId);
    final normalizedDocType =
        VerificationDocumentModel.normalizeDocTypeForApi(documentType);
    final combinedNotes =
        'Reg: ${registrationNumber.trim()}${note != null && note.trim().isNotEmpty ? ". ${note.trim()}" : ""}';

    final hasMemoryBytes = documentBytes != null && documentBytes.isNotEmpty;
    final hasFileOnDisk =
        !kIsWeb && documentFile != null && documentFile.existsSync();

    try {
      if (hasMemoryBytes || hasFileOnDisk) {
        final resolvedName = documentFileName ??
            (hasMemoryBytes
                ? 'verification_document.pdf'
                : documentFile!.path.split(RegExp(r'[\\/]')).last);

        final MultipartFile multipartFile;
        if (hasMemoryBytes) {
          multipartFile = MultipartFile.fromBytes(
            documentBytes,
            filename: resolvedName,
          );
        } else {
          multipartFile = await MultipartFile.fromFile(
            documentFile!.path,
            filename: resolvedName,
          );
        }

        final formMap = <String, dynamic>{
          'DocumentType': normalizedDocType,
          'Notes': combinedNotes,
          'documents': multipartFile,
        };
        if (parsedStartupId != null) {
          formMap['StartupId'] = parsedStartupId;
        }
        final formData = FormData.fromMap(formMap);

        await apiClient.post('/api/verifications/submit', data: formData);
      } else {
        final reqMap = <String, dynamic>{
          'documentType': normalizedDocType,
          'notes': combinedNotes,
        };
        if (parsedStartupId != null) {
          reqMap['startupId'] = parsedStartupId;
        }
        await apiClient.post(
          '/api/verifications/request',
          data: reqMap,
        );
      }
    } on ApiException {
      if (parsedStartupId != null) {
        rethrow;
      }
      await _fallback.submitVerification(
        startupId: startupId,
        documentType: documentType,
        registrationNumber: registrationNumber,
        note: note,
        documentFile: documentFile,
        documentBytes: documentBytes,
        documentFileName: documentFileName,
      );
    } catch (_) {
      if (parsedStartupId != null) {
        rethrow;
      }
      await _fallback.submitVerification(
        startupId: startupId,
        documentType: documentType,
        registrationNumber: registrationNumber,
        note: note,
        documentFile: documentFile,
        documentBytes: documentBytes,
        documentFileName: documentFileName,
      );
    }
  }

  @override
  Future<VerificationStatusModel> getVerificationStatus() async {
    try {
      final res = await apiClient.get(
        '/api/verifications/status',
        queryParameters: {'scope': 'startup'},
      );
      final data = res is Map<String, dynamic> ? (res['data'] ?? res) : null;
      if (data is Map<String, dynamic>) {
        return VerificationStatusModel.fromJson(data);
      }
    } catch (_) {}
    return _fallback.getVerificationStatus();
  }

  @override
  Future<String> uploadPitchDeck(
    String startupId, [
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  ]) async {
    try {
      final resolvedName = fileName ??
          (file != null ? file.path.split(RegExp(r'[\\/]')).last : 'pitch_deck.pdf');

      final MultipartFile multipartFile;
      if (fileBytes != null && fileBytes.isNotEmpty) {
        multipartFile = MultipartFile.fromBytes(fileBytes, filename: resolvedName);
      } else if (!kIsWeb && file != null && file.existsSync()) {
        multipartFile = await MultipartFile.fromFile(file.path, filename: resolvedName);
      } else {
        throw ApiException('No pitch deck file provided.');
      }

      final formData = FormData.fromMap({
        'file': multipartFile,
        'mediaType': 'PitchDeck',
      });

      final res = await apiClient.post('/api/startups/$startupId/media', data: formData);
      final data = res is Map<String, dynamic> ? (res['data'] ?? res) : null;
      if (data is Map<String, dynamic> && data['mediaUrl'] != null) {
        return data['mediaUrl'] as String;
      }
      return '/api/startups/$startupId/pitch-deck';
    } catch (_) {
      return await _fallback.uploadPitchDeck(startupId, file, fileBytes, fileName);
    }
  }

  @override
  Future<String?> uploadStartupMedia(
    String startupId, {
    required String mediaType,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    try {
      final resolvedName = fileName ??
          (file != null ? file.path.split(RegExp(r'[\\/]')).last : 'media.jpg');

      final MultipartFile multipartFile;
      if (fileBytes != null && fileBytes.isNotEmpty) {
        multipartFile = MultipartFile.fromBytes(fileBytes, filename: resolvedName);
      } else if (!kIsWeb && file != null && file.existsSync()) {
        multipartFile = await MultipartFile.fromFile(file.path, filename: resolvedName);
      } else {
        return null;
      }

      final formData = FormData.fromMap({
        'file': multipartFile,
        'mediaType': mediaType,
      });

      final res = await apiClient.post('/api/startups/$startupId/media', data: formData);
      final data = res is Map<String, dynamic> ? (res['data'] ?? res) : null;
      if (data is Map<String, dynamic> && data['mediaUrl'] != null) {
        return data['mediaUrl'] as String;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Uint8List> downloadPitchDeckBytes(String startupId) async {
    try {
      final res = await apiClient.rawDio.get<List<int>>(
        '/api/startups/$startupId/pitch-deck',
        options: Options(responseType: ResponseType.bytes),
      );
      if (res.data != null && res.data!.isNotEmpty) {
        return Uint8List.fromList(res.data!);
      }
      throw ApiException('No pitch deck content returned from server.');
    } catch (_) {
      return await _fallback.downloadPitchDeckBytes(startupId);
    }
  }

  @override
  Future<void> deletePitchDeck(String startupId) async {
    try {
      await apiClient.delete('/api/startups/$startupId/pitch-deck');
    } catch (_) {
      await _fallback.deletePitchDeck(startupId);
    }
  }

  @override
  Future<List<MilestoneModel>> getMilestones(String startupId) async {
    try {
      final res = await apiClient.get('/api/startups/$startupId/milestones');
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is List) {
        return data
            .map((item) => MilestoneModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return await _fallback.getMilestones(startupId);
    } catch (_) {
      return await _fallback.getMilestones(startupId);
    }
  }

  @override
  Future<MilestoneModel> createMilestone(
    String startupId, {
    required String title,
    String? description,
    DateTime? targetDate,
  }) async {
    try {
      final payload = <String, dynamic>{
        'title': title,
      };
      if (description != null) {
        payload['description'] = description;
      }
      if (targetDate != null) {
        payload['targetDate'] = targetDate.toIso8601String().split('T').first;
      }

      final res = await apiClient.post('/api/startups/$startupId/milestones', data: payload);
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is Map<String, dynamic>) {
        return MilestoneModel.fromJson(data);
      }
      return await _fallback.createMilestone(
        startupId,
        title: title,
        description: description,
        targetDate: targetDate,
      );
    } catch (_) {
      return await _fallback.createMilestone(
        startupId,
        title: title,
        description: description,
        targetDate: targetDate,
      );
    }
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
    try {
      final payload = <String, dynamic>{};
      if (title != null) payload['title'] = title;
      if (description != null) payload['description'] = description;
      if (targetDate != null) {
        payload['targetDate'] = targetDate.toIso8601String().split('T').first;
      }
      if (isCompleted != null) payload['isCompleted'] = isCompleted;
      if (status != null) payload['status'] = status;

      final res = await apiClient.put(
        '/api/startups/$startupId/milestones/$milestoneId',
        data: payload,
      );
      final data = res is Map<String, dynamic> ? res['data'] : null;
      if (data is Map<String, dynamic>) {
        return MilestoneModel.fromJson(data);
      }
      return await _fallback.updateMilestone(
        startupId,
        milestoneId,
        title: title,
        description: description,
        targetDate: targetDate,
        isCompleted: isCompleted,
        status: status,
      );
    } catch (_) {
      return await _fallback.updateMilestone(
        startupId,
        milestoneId,
        title: title,
        description: description,
        targetDate: targetDate,
        isCompleted: isCompleted,
        status: status,
      );
    }
  }

  @override
  Future<bool> deleteMilestone(String startupId, String milestoneId) async {
    try {
      await apiClient.delete('/api/startups/$startupId/milestones/$milestoneId');
      return true;
    } catch (_) {
      return await _fallback.deleteMilestone(startupId, milestoneId);
    }
  }
}
