import 'dart:io';
import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import '../../domain/entities/startups.dart';

sealed class StartupsEvent extends Equatable {
  const StartupsEvent();

  @override
  List<Object?> get props => [];
}

final class LoadMyStartupEvent extends StartupsEvent {
  const LoadMyStartupEvent();
}

final class SaveStartupEvent extends StartupsEvent {
  const SaveStartupEvent(
    this.startup, {
    this.isEditing = false,
    this.pendingVerificationDocType,
    this.pendingVerificationRegNumber,
    this.pendingVerificationNote,
    this.pendingVerificationFile,
    this.pendingVerificationBytes,
    this.pendingVerificationFileName,
  });

  final StartupEntity startup;
  final bool isEditing;
  final String? pendingVerificationDocType;
  final String? pendingVerificationRegNumber;
  final String? pendingVerificationNote;
  final File? pendingVerificationFile;
  final Uint8List? pendingVerificationBytes;
  final String? pendingVerificationFileName;

  @override
  List<Object?> get props => [
        startup,
        isEditing,
        pendingVerificationDocType,
        pendingVerificationRegNumber,
        pendingVerificationNote,
        pendingVerificationFile,
        pendingVerificationBytes,
        pendingVerificationFileName,
      ];
}

final class SubmitVerificationEvent extends StartupsEvent {
  const SubmitVerificationEvent({
    required this.startupId,
    required this.documentType,
    required this.registrationNumber,
    this.note,
    this.documentFile,
    this.documentBytes,
    this.documentFileName,
  });

  final String startupId;
  final String documentType;
  final String registrationNumber;
  final String? note;
  final File? documentFile;
  final Uint8List? documentBytes;
  final String? documentFileName;

  @override
  List<Object?> get props => [
        startupId,
        documentType,
        registrationNumber,
        note,
        documentFile,
        documentBytes,
        documentFileName,
      ];
}

final class LoadStartupVerificationStatusEvent extends StartupsEvent {
  const LoadStartupVerificationStatusEvent();
}

final class ResetStartupEvent extends StartupsEvent {
  const ResetStartupEvent();
}

final class UploadPitchDeckEvent extends StartupsEvent {
  const UploadPitchDeckEvent({
    required this.startupId,
    this.file,
    this.fileBytes,
    this.fileName,
  });

  final String startupId;
  final File? file;
  final Uint8List? fileBytes;
  final String? fileName;

  @override
  List<Object?> get props => [startupId, file, fileBytes, fileName];
}

final class AddMilestoneEvent extends StartupsEvent {
  const AddMilestoneEvent({
    required this.startupId,
    required this.title,
    this.description,
    this.targetDate,
  });

  final String startupId;
  final String title;
  final String? description;
  final DateTime? targetDate;

  @override
  List<Object?> get props => [startupId, title, description, targetDate];
}

final class UpdateMilestoneEvent extends StartupsEvent {
  const UpdateMilestoneEvent({
    required this.startupId,
    required this.milestoneId,
    this.title,
    this.description,
    this.targetDate,
    this.isCompleted,
    this.status,
  });

  final String startupId;
  final String milestoneId;
  final String? title;
  final String? description;
  final DateTime? targetDate;
  final bool? isCompleted;
  final String? status;

  @override
  List<Object?> get props => [
        startupId,
        milestoneId,
        title,
        description,
        targetDate,
        isCompleted,
        status,
      ];
}

final class DeleteMilestoneEvent extends StartupsEvent {
  const DeleteMilestoneEvent({
    required this.startupId,
    required this.milestoneId,
  });

  final String startupId;
  final String milestoneId;

  @override
  List<Object?> get props => [startupId, milestoneId];
}
