import 'package:equatable/equatable.dart';

enum PostAuthorProfileType { founder, investor }

class PostAuthorProfile extends Equatable {
  const PostAuthorProfile({
    required this.userId,
    required this.profileType,
    required this.name,
    required this.isVerified,
    required this.followersCount,
    required this.skills,
    required this.preferredIndustries,
    required this.preferredStages,
    this.title,
    this.avatarUrl,
    this.bio,
    this.location,
    this.startupName,
    this.startupRole,
    this.investorType,
    this.firmName,
    this.thesis,
    this.ticketMin,
    this.ticketMax,
    this.currencyCode,
    this.currencySymbol,
    this.totalInvested,
    this.activeDeals,
    this.portfolioHighlights = const [],
  });

  final int userId;
  final PostAuthorProfileType profileType;
  final String name;
  final String? title;
  final String? avatarUrl;
  final String? bio;
  final String? location;
  final bool isVerified;
  final int followersCount;
  final List<String> skills;
  final String? startupName;
  final String? startupRole;
  final String? investorType;
  final String? firmName;
  final String? thesis;
  final List<String> preferredIndustries;
  final List<String> preferredStages;
  final double? ticketMin;
  final double? ticketMax;
  final String? currencyCode;
  final String? currencySymbol;
  final String? totalInvested;
  final int? activeDeals;
  final List<String> portfolioHighlights;

  @override
  List<Object?> get props => [
    userId,
    profileType,
    name,
    title,
    avatarUrl,
    bio,
    location,
    isVerified,
    followersCount,
    skills,
    startupName,
    startupRole,
    investorType,
    firmName,
    thesis,
    preferredIndustries,
    preferredStages,
    ticketMin,
    ticketMax,
    currencyCode,
    currencySymbol,
    totalInvested,
    activeDeals,
    portfolioHighlights,
  ];
}
