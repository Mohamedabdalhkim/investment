import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fikraty/core/network/api_client.dart';
import 'package:fikraty/features/home/data/datasources/feed_remote_data_source.dart';
import 'package:fikraty/features/home/domain/entities/post_author_profile.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late MockApiClient apiClient;
  late FeedRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = MockApiClient();
    dataSource = FeedRemoteDataSourceImpl(apiClient: apiClient);
  });

  test('loads and parses an authenticated author profile by user ID', () async {
    when(() => apiClient.get('/api/profiles/42')).thenAnswer(
      (_) async => {
        'success': true,
        'data': {
          'userId': 42,
          'profileType': 'investor',
          'name': 'Investor Person',
          'title': 'Principal',
          'avatarUrl': 'https://example.com/avatar.png',
          'bio': 'Investor biography.',
          'location': 'Cairo',
          'isVerified': true,
          'followersCount': 9,
          'skills': ['SaaS'],
          'startupName': null,
          'startupRole': null,
          'investorType': 'VentureCapital',
          'firmName': 'North Fund',
          'thesis': 'Early-stage software.',
          'preferredIndustries': ['Software'],
          'preferredStages': ['Seed'],
          'ticketMin': 100000,
          'ticketMax': 500000,
          'currencyCode': 'USD',
          'totalInvested': '\$28M USD',
          'activeDeals': 2,
          'portfolioHighlights': ['Real Portfolio Startup'],
          'currencySymbol': '\$',
        },
      },
    );

    final profile = await dataSource.getPostAuthorProfile(42);

    expect(profile.userId, 42);
    expect(profile.profileType, PostAuthorProfileType.investor);
    expect(profile.name, 'Investor Person');
    expect(profile.firmName, 'North Fund');
    expect(profile.preferredIndustries, ['Software']);
    expect(profile.totalInvested, '\$28M USD');
    expect(profile.currencySymbol, '\$');
    expect(profile.activeDeals, 2);
    expect(profile.portfolioHighlights, ['Real Portfolio Startup']);
    verify(() => apiClient.get('/api/profiles/42')).called(1);
  });

  test('rejects unknown author profile types', () async {
    when(() => apiClient.get('/api/profiles/42')).thenAnswer(
      (_) async => {
        'success': true,
        'data': {'userId': 42, 'profileType': 'admin'},
      },
    );

    expect(() => dataSource.getPostAuthorProfile(42), throwsFormatException);
  });
}
