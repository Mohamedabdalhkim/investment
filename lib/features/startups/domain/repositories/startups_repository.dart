import 'dart:io';
import 'dart:typed_data';
import '../../../admin/domain/entities/admin.dart';
import '../entities/startups.dart';

abstract interface class StartupsRepository {
  /// Returns the current entrepreneur's startup, or null if they haven't created one yet.
  Future<StartupEntity?> getMyStartup();

  /// Creates a new startup or updates the existing one.
  Future<StartupEntity> saveStartup(StartupEntity startup);

  /// Submits verification documents for the startup.
  Future<void> submitVerification({
    required String startupId,
    required String documentType,
    required String registrationNumber,
    String? note,
    File? documentFile,
    Uint8List? documentBytes,
    String? documentFileName,
  });

  /// Retrieves persisted verification status and document history for the current user/startup.
  Future<VerificationStatusEntity> getVerificationStatus();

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

  // Milestones
  Future<List<MilestoneEntity>> getMilestones(String startupId);
  Future<MilestoneEntity> createMilestone(
    String startupId, {
    required String title,
    String? description,
    DateTime? targetDate,
  });
  Future<MilestoneEntity> updateMilestone(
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
