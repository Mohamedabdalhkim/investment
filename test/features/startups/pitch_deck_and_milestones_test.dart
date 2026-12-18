import 'dart:io';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fikraty/features/startups/data/datasources/startups_remote_data_source.dart';
import 'package:fikraty/features/startups/data/models/startups_model.dart';
import 'package:fikraty/features/startups/data/repositories/startups_repository_impl.dart';
import 'package:fikraty/features/startups/domain/entities/startups.dart';
import 'package:fikraty/features/startups/presentation/bloc/startups_bloc.dart';
import 'package:fikraty/features/startups/presentation/bloc/startups_event.dart';
import 'package:fikraty/features/startups/presentation/bloc/startups_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StartupsLocalDataSourceImpl dataSource;
  late StartupsRepositoryImpl repository;
  late StartupsBloc bloc;
  late StartupEntity testStartup;

  setUp(() async {
    dataSource = StartupsLocalDataSourceImpl();
    testStartup = const StartupEntity(
      id: '10',
      ownerUserId: '1',
      name: 'Test Venture',
      tagline: 'Building the future',
      description: 'A test startup description',
      problem: 'Inefficiency',
      solution: 'Automation',
      businessModel: 'SaaS',
      targetMarket: 'Enterprises',
      industryName: 'FinTech',
      stageName: 'Seed',
      cityName: 'Cairo',
      milestones: [],
    );
    await dataSource.saveStartup(StartupModel.fromEntity(testStartup));
    repository = StartupsRepositoryImpl(dataSource: dataSource);
    bloc = StartupsBloc(repository: repository);
  });

  tearDown(() => bloc.close());

  group('Pitch Deck & Milestones Unit Tests', () {
    test('uploadPitchDeck updates startup pitchDeckUrl in dataSource', () async {
      final file = File('test_deck.pdf');
      final url = await dataSource.uploadPitchDeck('10', file);

      expect(url, equals('/api/startups/10/pitch-deck'));
      final updated = await dataSource.getMyStartup();
      expect(updated?.pitchDeckUrl, equals('/api/startups/10/pitch-deck'));
    });

    test('createMilestone adds milestone with description in dataSource', () async {
      final milestone = await dataSource.createMilestone(
        '10',
        title: 'Launch MVP',
        description: 'First public version launched to early adopters',
        targetDate: DateTime(2027, 3, 1),
      );

      expect(milestone.title, equals('Launch MVP'));
      expect(milestone.description, equals('First public version launched to early adopters'));
      expect(milestone.isCompleted, isFalse);

      final milestones = await dataSource.getMilestones('10');
      expect(milestones.length, equals(1));
      expect(milestones.first.title, equals('Launch MVP'));
      expect(milestones.first.description, equals('First public version launched to early adopters'));
    });

    test('updateMilestone modifies description and completed status', () async {
      final created = await dataSource.createMilestone(
        '10',
        title: 'Initial Goal',
        description: 'Original text',
      );

      final updated = await dataSource.updateMilestone(
        '10',
        created.id,
        title: 'Achieved Goal',
        description: 'Updated accomplishment details',
        isCompleted: true,
        status: 'Completed',
      );

      expect(updated.title, equals('Achieved Goal'));
      expect(updated.description, equals('Updated accomplishment details'));
      expect(updated.isCompleted, isTrue);
      expect(updated.status, equals('Completed'));
      expect(updated.completionDate, isNotNull);
    });

    test('deleteMilestone removes milestone from startup', () async {
      final created = await dataSource.createMilestone('10', title: 'To Delete');
      var milestones = await dataSource.getMilestones('10');
      expect(milestones.any((m) => m.id == created.id), isTrue);

      final success = await dataSource.deleteMilestone('10', created.id);
      expect(success, isTrue);

      milestones = await dataSource.getMilestones('10');
      expect(milestones.any((m) => m.id == created.id), isFalse);
    });

    test('repository delegates pitch deck upload and milestone operations', () async {
      final url = await repository.uploadPitchDeck('10', File('deck.pdf'));
      expect(url, equals('/api/startups/10/pitch-deck'));

      final m = await repository.createMilestone('10', title: 'Repo Milestone', description: 'From repository');
      expect(m.title, equals('Repo Milestone'));
      expect(m.description, equals('From repository'));

      final list = await repository.getMilestones('10');
      expect(list.any((item) => item.title == 'Repo Milestone'), isTrue);

      final del = await repository.deleteMilestone('10', m.id);
      expect(del, isTrue);
    });

    blocTest<StartupsBloc, StartupsState>(
      'StartupsBloc updates pitchDeckUrl on UploadPitchDeckEvent',
      build: () => bloc,
      seed: () => StartupsLoadedState(testStartup),
      act: (bloc) => bloc.add(UploadPitchDeckEvent(startupId: '10', file: File('my_deck.pdf'))),
      wait: const Duration(milliseconds: 1200),
      expect: () => [
        const StartupsLoadingState(),
        predicate<StartupsState>((state) {
          if (state is! StartupActionSuccessState) return false;
          return state.message.contains('Pitch deck uploaded') &&
              state.startup.pitchDeckUrl == '/api/startups/10/pitch-deck';
        }),
        predicate<StartupsState>((state) {
          if (state is! StartupsLoadedState) return false;
          return state.startup?.pitchDeckUrl == '/api/startups/10/pitch-deck';
        }),
      ],
    );

    blocTest<StartupsBloc, StartupsState>(
      'StartupsBloc creates milestone on AddMilestoneEvent',
      build: () => bloc,
      seed: () => StartupsLoadedState(testStartup),
      act: (bloc) => bloc.add(const AddMilestoneEvent(
        startupId: '10',
        title: 'Series A Preparation',
        description: 'Organize data room and financial models',
      )),
      wait: const Duration(milliseconds: 1200),
      expect: () => [
        const StartupsLoadingState(),
        predicate<StartupsState>((state) {
          if (state is! StartupActionSuccessState) return false;
          return state.message.contains('Milestone created') &&
              state.startup.milestones.any((m) => m.title == 'Series A Preparation');
        }),
        predicate<StartupsState>((state) {
          if (state is! StartupsLoadedState) return false;
          return state.startup?.milestones.any((m) => m.title == 'Series A Preparation') == true;
        }),
      ],
    );
  });
}
