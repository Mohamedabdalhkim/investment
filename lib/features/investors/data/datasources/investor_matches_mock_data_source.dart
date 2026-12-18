import '../../domain/entities/investor_match.dart';
import '../../../home/domain/entities/post.dart';

abstract final class InvestorMatchesMockDataSource {
  static const List<InvestorMatch> matches = [
    InvestorMatch(
      id: 101,
      name: 'Omar Khalil',
      title: 'Principal',
      organization: 'Wamda Capital',
      matchPercentage: 92,
    ),
    InvestorMatch(
      id: 102,
      name: 'Ingrid Larsen',
      title: 'Partner',
      organization: 'Nordic Ventures',
      matchPercentage: 85,
    ),
    InvestorMatch(
      id: 103,
      name: 'Maya Haddad',
      title: 'Investment Director',
      organization: 'Shorooq Partners',
      matchPercentage: 81,
    ),
    InvestorMatch(
      id: 104,
      name: 'Daniel Mensah',
      title: 'Managing Partner',
      organization: 'Savannah Fund',
      matchPercentage: 77,
    ),
    InvestorMatch(
      id: 105,
      name: 'Aisha Rahman',
      title: 'Venture Partner',
      organization: 'BECO Capital',
      matchPercentage: 73,
    ),
  ];

  static const List<RecommendedFounder> founderMatches = [
    RecommendedFounder(
      id: 1,
      name: 'Sarah Al-Mansouri',
      role: 'Founder & CEO',
      startupName: 'NovaMed AI',
      avatarUrl:
          'https://images.unsplash.com/photo-1494790108755-2616b612b786?w=150',
      matchPercentage: 95,
      location: 'Dubai, UAE',
      bio:
          'Building AI diagnostics for MENA clinics. Stanford Medicine Research Fellow. USD 2.4M Seed raised.',
      skills: ['AI/ML', 'HealthTech', 'Fundraising', 'GTM'],
      lookingFor: 'Co-investors for Series A expansion',
    ),
    RecommendedFounder(
      id: 2,
      name: 'Lena Bergström',
      role: 'Co-founder & CEO',
      startupName: 'GreenStack',
      avatarUrl:
          'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=150',
      matchPercentage: 88,
      location: 'Cairo, Egypt',
      bio:
          'Former McKinsey consultant. Building the ESG compliance layer for enterprises.',
      skills: ['ESG', 'SaaS', 'Enterprise Sales', 'EU Regulation'],
      lookingFor: 'Series A investors with enterprise network',
    ),
    RecommendedFounder(
      id: 3,
      name: 'Khalid Al-Otaibi',
      role: 'CEO & Founder',
      startupName: 'FlowSync',
      avatarUrl:
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150',
      matchPercentage: 82,
      location: 'Riyadh, KSA',
      bio:
          'Prev ops lead at Saudi Telecom. Building workflow automation for MENA SMEs.',
      skills: ['Product', 'B2B Sales', 'Arabic Market', 'Operations'],
      lookingFor: 'Pre-Seed investors with KSA enterprise network',
    ),
    RecommendedFounder(
      id: 4,
      name: 'Yasmin Farouk',
      role: 'Founder & CEO',
      startupName: 'EduPath',
      avatarUrl:
          'https://images.unsplash.com/photo-1531746020798-e6953c6e8e04?w=150',
      matchPercentage: 79,
      location: 'Cairo, Egypt',
      bio:
          'Former Ministry of Education advisor. 50K students using EduPath. Seed round open.',
      skills: ['EdTech', 'Product', 'Arabic UX', 'Government Relations'],
      lookingFor: 'Impact investors with EdTech background',
    ),
  ];
}
