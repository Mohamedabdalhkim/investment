import 'dart:io';
import 'dart:typed_data';
import '../../../admin/domain/entities/admin.dart';
import '../../domain/entities/startups.dart';
import '../../domain/repositories/startups_repository.dart';
import '../datasources/startups_remote_data_source.dart';
import '../models/startups_model.dart';

class StartupsRepositoryImpl implements StartupsRepository {
  StartupsRepositoryImpl({StartupsDataSource? dataSource})
      : _dataSource = dataSource ?? StartupsLocalDataSourceImpl();

  final StartupsDataSource _dataSource;

  @override
  Future<StartupEntity?> getMyStartup() {
    return _dataSource.getMyStartup();
  }

  @override
  Future<StartupEntity> saveStartup(StartupEntity startup) {
    final model = StartupModel.fromEntity(startup);
    return _dataSource.saveStartup(model);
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
  }) {
    return _dataSource.submitVerification(
      startupId: startupId,
      documentType: documentType,
      registrationNumber: registrationNumber,
      note: note,
      documentFile: documentFile,
      documentBytes: documentBytes,
      documentFileName: documentFileName,
    );
  }

  @override
  Future<VerificationStatusEntity> getVerificationStatus() {
    return _dataSource.getVerificationStatus();
  }

  @override
  Future<String> uploadPitchDeck(
    String startupId, [
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  ]) {
    return _dataSource.uploadPitchDeck(startupId, file, fileBytes, fileName);
  }

  @override
  Future<String?> uploadStartupMedia(
    String startupId, {
    required String mediaType,
    File? file,
    Uint8List? fileBytes,
    String? fileName,
  }) {
    return _dataSource.uploadStartupMedia(
      startupId,
      mediaType: mediaType,
      file: file,
      fileBytes: fileBytes,
      fileName: fileName,
    );
  }

  @override
  Future<Uint8List> downloadPitchDeckBytes(String startupId) {
    return _dataSource.downloadPitchDeckBytes(startupId);
  }

  @override
  Future<void> deletePitchDeck(String startupId) {
    return _dataSource.deletePitchDeck(startupId);
  }

  @override
  Future<List<MilestoneEntity>> getMilestones(String startupId) {
    return _dataSource.getMilestones(startupId);
  }

  @override
  Future<MilestoneEntity> createMilestone(
    String startupId, {
    required String title,
    String? description,
    DateTime? targetDate,
  }) {
    return _dataSource.createMilestone(
      startupId,
      title: title,
      description: description,
      targetDate: targetDate,
    );
  }

  @override
  Future<MilestoneEntity> updateMilestone(
    String startupId,
    String milestoneId, {
    String? title,
    String? description,
    DateTime? targetDate,
    bool? isCompleted,
    String? status,
  }) {
    return _dataSource.updateMilestone(
      startupId,
      milestoneId,
      title: title,
      description: description,
      targetDate: targetDate,
      isCompleted: isCompleted,
      status: status,
    );
  }

  @override
  Future<bool> deleteMilestone(String startupId, String milestoneId) {
    return _dataSource.deleteMilestone(startupId, milestoneId);
  }
}
