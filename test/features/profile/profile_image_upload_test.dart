import 'dart:io';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fikraty/features/profile/data/datasources/profile_dummy_data_source.dart';
import 'package:fikraty/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:fikraty/features/profile/domain/usecases/get_profile.dart';
import 'package:fikraty/features/profile/domain/usecases/update_profile.dart';
import 'package:fikraty/features/profile/domain/usecases/switch_role.dart';
import 'package:fikraty/features/profile/domain/usecases/get_interests.dart';
import 'package:fikraty/features/profile/domain/usecases/update_interest_status.dart';
import 'package:fikraty/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:fikraty/features/profile/presentation/bloc/profile_event.dart';
import 'package:fikraty/features/profile/presentation/bloc/profile_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProfileDummyDataSource dataSource;
  late ProfileRepositoryImpl repository;
  late ProfileBloc bloc;
  late dynamic initialProfile;

  setUp(() async {
    dataSource = ProfileDummyDataSource();
    repository = ProfileRepositoryImpl(dataSource: dataSource);
    initialProfile = await dataSource.getProfile();
    bloc = ProfileBloc(
      getProfileUseCase: GetProfileUseCase(repository),
      updateProfileUseCase: UpdateProfileUseCase(repository),
      switchRoleUseCase: SwitchRoleUseCase(repository),
      getInterestsUseCase: GetInterestsUseCase(repository),
      updateInterestStatusUseCase: UpdateInterestStatusUseCase(repository),
      profileRepository: repository,
    );
  });

  tearDown(() => bloc.close());

  group('Profile Image Upload Unit Tests', () {
    test('ProfileDummyDataSource uploadAvatar updates photoUrl', () async {
      final file = File('test_avatar.png');
      final path = await dataSource.uploadAvatar(file);

      expect(path, contains('files/avatars/test_avatar.png'));
      final profile = await dataSource.getProfile();
      expect(profile.photoUrl, contains('files/avatars/test_avatar.png'));
    });

    test('ProfileDummyDataSource uploadCover updates coverUrl', () async {
      final file = File('test_cover.png');
      final path = await dataSource.uploadCover(file);

      expect(path, contains('files/covers/test_cover.png'));
      final profile = await dataSource.getProfile();
      expect(profile.coverUrl, contains('files/covers/test_cover.png'));
    });

    test('ProfileRepositoryImpl uploadAvatar returns Right with url', () async {
      final file = File('repo_avatar.png');
      final result = await repository.uploadAvatar(file);

      expect(result.isRight, isTrue);
      expect(result.rightOrNull, contains('files/avatars/repo_avatar.png'));
    });

    test('ProfileRepositoryImpl uploadCover returns Right with url', () async {
      final file = File('repo_cover.png');
      final result = await repository.uploadCover(file);

      expect(result.isRight, isTrue);
      expect(result.rightOrNull, contains('files/covers/repo_cover.png'));
    });

    blocTest<ProfileBloc, ProfileState>(
      'ProfileBloc updates photoUrl on UploadAvatarEvent',
      build: () => bloc,
      seed: () => ProfileLoadedState(profile: initialProfile),
      act: (bloc) => bloc.add(UploadAvatarEvent(File('bloc_avatar.png'))),
      wait: const Duration(milliseconds: 300),
      expect: () => [
        isA<ProfileLoadedState>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<ProfileLoadedState>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having((s) => s.profile.photoUrl, 'photoUrl', contains('files/avatars/bloc_avatar.png'))
            .having((s) => s.successMessage, 'successMessage', 'Avatar uploaded successfully!'),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'ProfileBloc updates coverUrl on UploadCoverEvent',
      build: () => bloc,
      seed: () => ProfileLoadedState(profile: initialProfile),
      act: (bloc) => bloc.add(UploadCoverEvent(File('bloc_cover.png'))),
      wait: const Duration(milliseconds: 300),
      expect: () => [
        isA<ProfileLoadedState>().having((s) => s.isSaving, 'isSaving', isTrue),
        isA<ProfileLoadedState>()
            .having((s) => s.isSaving, 'isSaving', isFalse)
            .having((s) => s.profile.coverUrl, 'coverUrl', contains('files/covers/bloc_cover.png'))
            .having((s) => s.successMessage, 'successMessage', 'Cover uploaded successfully!'),
      ],
    );
  });
}
