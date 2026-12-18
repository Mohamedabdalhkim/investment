import '../../domain/entities/post_author_profile.dart';

class PostAuthorProfileModel extends PostAuthorProfile {
  const PostAuthorProfileModel({
    required super.userId,
    required super.profileType,
    required super.name,
    required super.isVerified,
    required super.followersCount,
    required super.skills,
    required super.preferredIndustries,
    required super.preferredStages,
    super.title,
    super.avatarUrl,
    super.bio,
    super.location,
    super.startupName,
    super.startupRole,
    super.investorType,
    super.firmName,
    super.thesis,
    super.ticketMin,
    super.ticketMax,
    super.currencyCode,
    super.currencySymbol,
    super.totalInvested,
    super.activeDeals,
    super.portfolioHighlights,
  });

  factory PostAuthorProfileModel.fromJson(Map<String, dynamic> json) {
    final profileType = switch ((json['profileType'] as String?)
        ?.toLowerCase()) {
      'founder' => PostAuthorProfileType.founder,
      'investor' => PostAuthorProfileType.investor,
      _ => throw const FormatException(
        'Unknown author profile type in profile response.',
      ),
    };

    return PostAuthorProfileModel(
      userId: (json['userId'] as num).toInt(),
      profileType: profileType,
      name: json['name'] as String? ?? '',
      title: json['title'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      bio: json['bio'] as String?,
      location: json['location'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      followersCount: (json['followersCount'] as num?)?.toInt() ?? 0,
      skills: _stringList(json['skills']),
      startupName: json['startupName'] as String?,
      startupRole: json['startupRole'] as String?,
      investorType: json['investorType'] as String?,
      firmName: json['firmName'] as String?,
      thesis: json['thesis'] as String?,
      preferredIndustries: _stringList(json['preferredIndustries']),
      preferredStages: _stringList(json['preferredStages']),
      ticketMin: (json['ticketMin'] as num?)?.toDouble(),
      ticketMax: (json['ticketMax'] as num?)?.toDouble(),
      currencyCode: json['currencyCode'] as String?,
      currencySymbol: json['currencySymbol'] as String?,
      totalInvested: json['totalInvested'] as String?,
      activeDeals: (json['activeDeals'] as num?)?.toInt(),
      portfolioHighlights: _stringList(json['portfolioHighlights']),
    );
  }

  static List<String> _stringList(dynamic value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const FormatException('Expected an array of strings in profile.');
    }
    return value.map((item) => item as String).toList();
  }
}
