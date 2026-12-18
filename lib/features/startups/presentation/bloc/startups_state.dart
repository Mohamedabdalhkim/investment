import 'package:equatable/equatable.dart';
import '../../../admin/domain/entities/admin.dart';
import '../../domain/entities/startups.dart';

sealed class StartupsState extends Equatable {
  const StartupsState();

  @override
  List<Object?> get props => [];
}

final class StartupsInitialState extends StartupsState {
  const StartupsInitialState();
}

final class StartupsLoadingState extends StartupsState {
  const StartupsLoadingState();
}

final class StartupsLoadedState extends StartupsState {
  const StartupsLoadedState(
    this.startup, {
    this.verificationDetails,
  });

  /// Nullable because the entrepreneur may not have created a startup yet
  final StartupEntity? startup;
  final VerificationStatusEntity? verificationDetails;

  bool get hasStartup => startup != null;

  @override
  List<Object?> get props => [startup, verificationDetails];
}

final class StartupActionSuccessState extends StartupsState {
  const StartupActionSuccessState({
    required this.startup,
    required this.message,
    this.verificationDetails,
  });

  final StartupEntity startup;
  final String message;
  final VerificationStatusEntity? verificationDetails;

  @override
  List<Object?> get props => [startup, message, verificationDetails];
}

final class StartupsErrorState extends StartupsState {
  const StartupsErrorState(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
