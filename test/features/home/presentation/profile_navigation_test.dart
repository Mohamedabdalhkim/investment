import 'package:flutter_test/flutter_test.dart';

import 'package:fikraty/features/explore/presentation/pages/founder_detail_page.dart';
import 'package:fikraty/features/explore/presentation/pages/investor_detail_page.dart';
import 'package:fikraty/features/home/domain/entities/post_author_profile.dart';
import 'package:fikraty/features/home/presentation/post_author_profile_presenter.dart';

void main() {
  group('buildPostAuthorDetailPage', () {
    test(
      'maps persisted investor profile data to the investor detail page',
      () {
        final page = buildPostAuthorDetailPage(
          _profile(
            profileType: PostAuthorProfileType.investor,
            title: 'Principal',
            investorType: 'VentureCapital',
            firmName: 'Wamda Capital',
            thesis: 'Early-stage companies.',
            preferredIndustries: const ['Software'],
            preferredStages: const ['Seed'],
            ticketMin: 100000,
            ticketMax: 500000,
            currencyCode: 'USD',
            currencySymbol: '\$',
            totalInvested: '\$28M USD',
            activeDeals: 3,
            portfolioHighlights: const ['Actual Startup'],
          ),
        );

        expect(page, isA<InvestorDetailPage>());
        final investor = (page as InvestorDetailPage).investor;
        expect(investor.name, 'Post Author');
        expect(investor.firm, 'Wamda Capital');
        expect(investor.type, 'Principal');
        expect(investor.thesis, 'Early-stage companies.');
        expect(investor.industries, ['Software']);
        expect(investor.stages, ['Seed']);
        expect(investor.ticket, '\$100K - \$500K');
        expect(investor.totalInvested, '\$28M USD');
        expect(investor.activeDeals, 3);
        expect(investor.portfolio, ['Actual Startup']);
        expect(investor.id, -42);
      },
    );

    test('maps persisted founder profile data to the founder detail page', () {
      final page = buildPostAuthorDetailPage(
        _profile(
          profileType: PostAuthorProfileType.founder,
          title: 'Co-founder',
          startupRole: 'Co-founder & CEO',
          startupName: 'Fikraty',
          location: 'Cairo',
          skills: const ['FinTech'],
        ),
      );

      expect(page, isA<FounderDetailPage>());
      final founder = (page as FounderDetailPage).founder;
      expect(founder.name, 'Post Author');
      expect(founder.role, 'Co-founder & CEO');
      expect(founder.startupName, 'Fikraty');
      expect(founder.location, 'Cairo');
      expect(founder.skills, ['FinTech']);
      expect(founder.id, -42);
    });
  });
}

PostAuthorProfile _profile({
  PostAuthorProfileType profileType = PostAuthorProfileType.founder,
  String? title,
  String? location,
  String? startupName,
  String? startupRole,
  String? investorType,
  String? firmName,
  String? thesis,
  List<String> skills = const [],
  List<String> preferredIndustries = const [],
  List<String> preferredStages = const [],
  double? ticketMin,
  double? ticketMax,
  String? currencyCode,
  String? currencySymbol,
  String? totalInvested,
  int? activeDeals,
  List<String> portfolioHighlights = const [],
}) {
  return PostAuthorProfile(
    userId: 42,
    profileType: profileType,
    name: 'Post Author',
    title: title,
    avatarUrl: 'avatar.png',
    bio: 'Profile biography.',
    location: location,
    isVerified: true,
    followersCount: 12,
    skills: skills,
    startupName: startupName,
    startupRole: startupRole,
    investorType: investorType,
    firmName: firmName,
    thesis: thesis,
    preferredIndustries: preferredIndustries,
    preferredStages: preferredStages,
    ticketMin: ticketMin,
    ticketMax: ticketMax,
    currencyCode: currencyCode,
    currencySymbol: currencySymbol,
    totalInvested: totalInvested,
    activeDeals: activeDeals,
    portfolioHighlights: portfolioHighlights,
  );
}
