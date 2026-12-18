import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/network_exceptions.dart';
import '../../../admin/domain/entities/admin.dart';
import '../../data/models/startups_model.dart';
import '../../domain/entities/startups.dart';
import '../../domain/repositories/startups_repository.dart';
import '../../domain/usecases/create_startups.dart';
import '../../domain/usecases/get_startups.dart';
import '../../domain/usecases/update_startups.dart';
import '../bloc/startups_event.dart';
import '../bloc/startups_state.dart';

class StartupsBloc extends Bloc<StartupsEvent, StartupsState> {
  StartupsBloc({
    required StartupsRepository repository,
  })  : _repository = repository,
        _getMyStartupUseCase = GetMyStartupUseCase(repository),
        _saveStartupUseCase = SaveStartupUseCase(repository),
        _submitVerificationUseCase =
            SubmitStartupVerificationUseCase(repository),
        super(const StartupsInitialState()) {
    on<LoadMyStartupEvent>(_onLoadMyStartup);
    on<SaveStartupEvent>(_onSaveStartup);
    on<SubmitVerificationEvent>(_onSubmitVerification);
    on<LoadStartupVerificationStatusEvent>(_onLoadVerificationStatus);
    on<UploadPitchDeckEvent>(_onUploadPitchDeck);
    on<AddMilestoneEvent>(_onAddMilestone);
    on<UpdateMilestoneEvent>(_onUpdateMilestone);
    on<DeleteMilestoneEvent>(_onDeleteMilestone);
  }

  final StartupsRepository _repository;
  final GetMyStartupUseCase _getMyStartupUseCase;
  final SaveStartupUseCase _saveStartupUseCase;
  final SubmitStartupVerificationUseCase _submitVerificationUseCase;

  Future<(StartupEntity?, VerificationStatusEntity?)>
      _fetchStartupAndVerification() async {
    final startup = await _getMyStartupUseCase();
    VerificationStatusEntity? verStatus;
    try {
      verStatus = await _repository.getVerificationStatus();
    } catch (_) {
      verStatus = null;
    }

    if (startup != null && verStatus != null) {
      final rawSt =
          verStatus.startupVerificationStatus ?? verStatus.latestRequestStatus;
      if (rawSt != null && rawSt.trim().isNotEmpty) {
        final normalized = StartupModel.normalizeStatus(rawSt);
        return (startup.copyWith(verificationStatus: normalized), verStatus);
      }
    }

    return (startup, verStatus);
  }

  Future<void> _onLoadMyStartup(
    LoadMyStartupEvent event,
    Emitter<StartupsState> emit,
  ) async {
    emit(const StartupsLoadingState());
    try {
      final (startup, verStatus) = await _fetchStartupAndVerification();
      emit(StartupsLoadedState(startup, verificationDetails: verStatus));
    } catch (e) {
      emit(StartupsErrorState('Failed to load startup profile: $e'));
    }
  }

  Future<void> _onLoadVerificationStatus(
    LoadStartupVerificationStatusEvent event,
    Emitter<StartupsState> emit,
  ) async {
    final currentStartup = state is StartupsLoadedState
        ? (state as StartupsLoadedState).startup
        : null;
    try {
      final verStatus = await _repository.getVerificationStatus();
      StartupEntity? updatedStartup = currentStartup;
      if (updatedStartup != null) {
        final rawSt = verStatus.startupVerificationStatus ??
            verStatus.latestRequestStatus;
        if (rawSt != null && rawSt.trim().isNotEmpty) {
          updatedStartup = updatedStartup.copyWith(
            verificationStatus: StartupModel.normalizeStatus(rawSt),
          );
        }
      }
      emit(StartupsLoadedState(updatedStartup, verificationDetails: verStatus));
    } catch (e) {
      emit(StartupsErrorState('Failed to load verification status: $e'));
    }
  }

  Future<void> _onSaveStartup(
    SaveStartupEvent event,
    Emitter<StartupsState> emit,
  ) async {
    emit(const StartupsLoadingState());
    try {
      var savedStartup = await _saveStartupUseCase(event.startup);

      final hasPendingVerification =
          event.pendingVerificationDocType != null &&
              event.pendingVerificationRegNumber != null &&
              event.pendingVerificationRegNumber!.trim().isNotEmpty &&
              (event.pendingVerificationFile != null ||
                  event.pendingVerificationBytes != null);

      if (hasPendingVerification && savedStartup.id.isNotEmpty) {
        await _submitVerificationUseCase(
          startupId: savedStartup.id,
          documentType: event.pendingVerificationDocType!,
          registrationNumber: event.pendingVerificationRegNumber!,
          note: event.pendingVerificationNote,
          documentFile: event.pendingVerificationFile,
          documentBytes: event.pendingVerificationBytes,
          documentFileName: event.pendingVerificationFileName,
        );
      }

      final (refreshedStartup, verStatus) =
          await _fetchStartupAndVerification();
      final finalStartup = refreshedStartup ?? savedStartup;

      emit(StartupActionSuccessState(
        startup: finalStartup,
        verificationDetails: verStatus,
        message: event.isEditing
            ? 'Startup profile updated successfully!'
            : 'Startup profile saved and published successfully!',
      ));
      emit(StartupsLoadedState(finalStartup, verificationDetails: verStatus));
    } on ApiException catch (e) {
      emit(StartupsErrorState(e.message));
    } catch (e) {
      emit(StartupsErrorState('Failed to save startup profile: $e'));
    }
  }

  Future<void> _onSubmitVerification(
    SubmitVerificationEvent event,
    Emitter<StartupsState> emit,
  ) async {
    emit(const StartupsLoadingState());
    try {
      await _submitVerificationUseCase(
        startupId: event.startupId,
        documentType: event.documentType,
        registrationNumber: event.registrationNumber,
        note: event.note,
        documentFile: event.documentFile,
        documentBytes: event.documentBytes,
        documentFileName: event.documentFileName,
      );
      final (updated, verStatus) = await _fetchStartupAndVerification();
      if (updated != null) {
        emit(StartupActionSuccessState(
          startup: updated,
          verificationDetails: verStatus,
          message: 'Verification request submitted for review successfully!',
        ));
      }
      emit(StartupsLoadedState(updated, verificationDetails: verStatus));
    } on ApiException catch (e) {
      emit(StartupsErrorState(e.message));
    } catch (e) {
      emit(StartupsErrorState('Failed to submit verification request: $e'));
    }
  }

  Future<void> _onUploadPitchDeck(
    UploadPitchDeckEvent event,
    Emitter<StartupsState> emit,
  ) async {
    emit(const StartupsLoadingState());
    try {
      final url = await _repository.uploadPitchDeck(
        event.startupId,
        event.file,
        event.fileBytes,
        event.fileName,
      );
      final (updated, verStatus) = await _fetchStartupAndVerification();
      final startup = updated ??
          (state is StartupsLoadedState
              ? (state as StartupsLoadedState).startup
              : null);
      if (startup != null) {
        final withDeck = startup.copyWith(pitchDeckUrl: url);
        emit(StartupActionSuccessState(
          startup: withDeck,
          verificationDetails: verStatus,
          message: 'Pitch deck uploaded successfully!',
        ));
        emit(StartupsLoadedState(withDeck, verificationDetails: verStatus));
      }
    } catch (e) {
      emit(StartupsErrorState('Failed to upload pitch deck: $e'));
    }
  }

  Future<void> _onAddMilestone(
    AddMilestoneEvent event,
    Emitter<StartupsState> emit,
  ) async {
    emit(const StartupsLoadingState());
    try {
      await _repository.createMilestone(
        event.startupId,
        title: event.title,
        description: event.description,
        targetDate: event.targetDate,
      );
      final (updated, verStatus) = await _fetchStartupAndVerification();
      if (updated != null) {
        emit(StartupActionSuccessState(
          startup: updated,
          verificationDetails: verStatus,
          message: 'Milestone created successfully!',
        ));
        emit(StartupsLoadedState(updated, verificationDetails: verStatus));
      }
    } catch (e) {
      emit(StartupsErrorState('Failed to create milestone: $e'));
    }
  }

  Future<void> _onUpdateMilestone(
    UpdateMilestoneEvent event,
    Emitter<StartupsState> emit,
  ) async {
    emit(const StartupsLoadingState());
    try {
      await _repository.updateMilestone(
        event.startupId,
        event.milestoneId,
        title: event.title,
        description: event.description,
        targetDate: event.targetDate,
        isCompleted: event.isCompleted,
        status: event.status,
      );
      final (updated, verStatus) = await _fetchStartupAndVerification();
      if (updated != null) {
        emit(StartupActionSuccessState(
          startup: updated,
          verificationDetails: verStatus,
          message: 'Milestone updated successfully!',
        ));
        emit(StartupsLoadedState(updated, verificationDetails: verStatus));
      }
    } catch (e) {
      emit(StartupsErrorState('Failed to update milestone: $e'));
    }
  }

  Future<void> _onDeleteMilestone(
    DeleteMilestoneEvent event,
    Emitter<StartupsState> emit,
  ) async {
    emit(const StartupsLoadingState());
    try {
      await _repository.deleteMilestone(event.startupId, event.milestoneId);
      final (updated, verStatus) = await _fetchStartupAndVerification();
      if (updated != null) {
        emit(StartupActionSuccessState(
          startup: updated,
          verificationDetails: verStatus,
          message: 'Milestone deleted.',
        ));
        emit(StartupsLoadedState(updated, verificationDetails: verStatus));
      }
    } catch (e) {
      emit(StartupsErrorState('Failed to delete milestone: $e'));
    }
  }
}
