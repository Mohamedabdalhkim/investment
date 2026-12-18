import '../../domain/entities/startups.dart';

class StartupMemberModel extends StartupMemberEntity {
  const StartupMemberModel({
    required super.id,
    required super.fullName,
    required super.roleTitle,
    super.isCofounder,
    super.bio,
  });

  factory StartupMemberModel.fromJson(Map<String, dynamic> json) {
    return StartupMemberModel(
      id: json['id']?.toString() ?? '',
      fullName: (json['fullName'] ?? json['full_name']) as String? ?? '',
      roleTitle: (json['roleTitle'] ?? json['role_title']) as String? ?? '',
      isCofounder: (json['isCofounder'] ?? json['is_cofounder']) as bool? ?? false,
      bio: json['bio'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'role_title': roleTitle,
      'is_cofounder': isCofounder,
      'bio': bio,
    };
  }

  factory StartupMemberModel.fromEntity(StartupMemberEntity entity) {
    return StartupMemberModel(
      id: entity.id,
      fullName: entity.fullName,
      roleTitle: entity.roleTitle,
      isCofounder: entity.isCofounder,
      bio: entity.bio,
    );
  }
}

class MilestoneModel extends MilestoneEntity {
  const MilestoneModel({
    required super.id,
    required super.startupId,
    required super.title,
    super.description,
    super.targetDate,
    super.status,
    super.isCompleted,
    super.sequenceOrder,
    super.completionDate,
    super.createdAt,
  });

  factory MilestoneModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is DateTime) return val;
      return DateTime.tryParse(val.toString());
    }

    return MilestoneModel(
      id: json['id']?.toString() ?? '',
      startupId: (json['startupId'] ?? json['startup_id'])?.toString() ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      targetDate: parseDate(json['targetDate'] ?? json['target_date'] ?? json['milestoneDate'] ?? json['milestone_date']),
      status: json['status'] as String? ?? 'Planned',
      isCompleted: (json['isCompleted'] ?? json['is_completed']) as bool? ?? false,
      sequenceOrder: (json['sequenceOrder'] ?? json['sequence_order']) as int?,
      completionDate: parseDate(json['completionDate'] ?? json['completion_date']),
      createdAt: parseDate(json['createdAt'] ?? json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startup_id': startupId,
      'title': title,
      'description': description,
      'target_date': targetDate?.toIso8601String(),
      'status': status,
      'is_completed': isCompleted,
      'sequence_order': sequenceOrder,
      'completion_date': completionDate?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
    };
  }

  factory MilestoneModel.fromEntity(MilestoneEntity entity) {
    return MilestoneModel(
      id: entity.id,
      startupId: entity.startupId,
      title: entity.title,
      description: entity.description,
      targetDate: entity.targetDate,
      status: entity.status,
      isCompleted: entity.isCompleted,
      sequenceOrder: entity.sequenceOrder,
      completionDate: entity.completionDate,
      createdAt: entity.createdAt,
    );
  }
}

class StartupModel extends StartupEntity {
  const StartupModel({
    required super.id,
    required super.ownerUserId,
    required super.name,
    required super.tagline,
    required super.description,
    required super.problem,
    required super.solution,
    required super.businessModel,
    required super.targetMarket,
    required super.industryName,
    required super.stageName,
    required super.cityName,
    super.websiteUrl,
    super.demoUrl,
    super.foundedYear,
    super.verificationStatus,
    super.isPublished,
    super.profileCompletion,
    super.followerCount,
    super.members,
    super.milestones,
    super.logoUrl,
    super.coverImageUrl,
    super.targetRaise = '',
    super.fundingRound = '',
    super.minTicket = '',
    super.valuationCap = '',
    super.securityType = '',
    super.growthRate = '',
    super.useOfFunds = '',
    super.activeUsers = '',
    super.monthlyRevenue = '',
    super.pitchDeckUrl,
    super.pitchDeckFileName,
  });

  factory StartupModel.fromJson(Map<String, dynamic> json) {
    return StartupModel(
      id: json['id']?.toString() ?? '',
      ownerUserId: (json['owner_user_id'] ?? json['ownerUserId'])?.toString() ?? '',
      name: json['name'] as String? ?? '',
      tagline: json['tagline'] as String? ?? '',
      description: json['description'] as String? ?? '',
      problem: (json['problem'] ?? json['problem_statement'] ?? json['problemStatement']) as String? ?? '',
      solution: (json['solution'] ?? json['solution_overview'] ?? json['solutionOverview']) as String? ?? '',
      businessModel: (json['businessModel'] ?? json['business_model']) as String? ?? '',
      targetMarket: (json['targetMarket'] ?? json['target_market']) as String? ?? '',
      industryName: (json['industry_name'] ?? json['industryName']) as String? ?? 'FinTech',
      stageName: (json['stage_name'] ?? json['stageName']) as String? ?? 'MVP Ready',
      cityName: () {
        final rawCity = (json['city_name'] ?? json['cityName']) as String? ?? '';
        final rawCountry =
            (json['country_name'] ?? json['countryName']) as String? ?? '';
        if (rawCity.isEmpty) return rawCountry.isNotEmpty ? rawCountry : 'Cairo';
        if (rawCountry.isNotEmpty &&
            !rawCity.toLowerCase().contains(rawCountry.toLowerCase())) {
          return '$rawCity, $rawCountry';
        }
        return rawCity;
      }(),
      websiteUrl: (json['websiteUrl'] ?? json['website_url']) as String?,
      demoUrl: (json['demoUrl'] ?? json['demo_url']) as String?,
      foundedYear: (json['foundedYear'] ?? json['founded_year']) as int? ?? 2026,
      verificationStatus: normalizeStatus(
        (json['verificationStatus'] ?? json['verification_status']) as String?,
      ),
      isPublished: (json['isPublished'] ?? json['is_published']) as bool? ?? true,
      profileCompletion: (json['profileCompletion'] ?? json['profile_completion']) as int? ?? 80,
      followerCount: (json['followerCount'] ?? json['follower_count']) as int? ?? 0,
      logoUrl: (json['logoUrl'] ?? json['logo_url']) as String?,
      coverImageUrl: (json['coverUrl'] ?? json['coverImageUrl'] ?? json['cover_image_url']) as String?,
      pitchDeckUrl: (json['pitchDeckUrl'] ?? json['pitch_deck_url']) as String?,
      pitchDeckFileName: (json['pitchDeckFileName'] ?? json['pitch_deck_file_name']) as String?,
      targetRaise: (json['targetRaise'] ?? json['target_raise']) as String? ?? r'$250,000',
      fundingRound: (json['fundingRound'] ?? json['funding_round']) as String? ?? 'Seed Round',
      minTicket: (json['minTicket'] ?? json['min_ticket']) as String? ?? r'$5,000',
      valuationCap: (json['valuationCap'] ?? json['valuation_cap']) as String? ?? r'$2,500,000',
      securityType: (json['securityType'] ?? json['security_type']) as String? ?? 'SAFE (Post-Money)',
      growthRate: (json['growthRate'] ?? json['growth_rate']) as String? ?? '18% MoM',
      useOfFunds: (json['useOfFunds'] ?? json['use_of_funds']) as String? ??
          '45% Product & Tech, 35% Marketing, 20% Operations',
      activeUsers: (json['activeUsers'] ?? json['active_users']) as String? ?? '15,000+',
      monthlyRevenue: (json['monthlyRevenue'] ?? json['monthly_revenue']) as String? ?? r'$12,000/mo',
      members: (json['members'] as List<dynamic>?)
              ?.map((m) => StartupMemberModel.fromJson(m as Map<String, dynamic>))
              .toList() ??
          const [],
      milestones: (json['milestones'] as List<dynamic>?)
              ?.map((m) => MilestoneModel.fromJson(m as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  static String normalizeStatus(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'unverified';
    final clean = raw.trim().toLowerCase().replaceAll(' ', '_');
    switch (clean) {
      case 'approved':
      case 'verified':
        return 'approved';
      case 'pending':
        return 'pending';
      case 'underreview':
      case 'under_review':
        return 'under_review';
      case 'rejected':
        return 'rejected';
      default:
        return 'unverified';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_user_id': ownerUserId,
      'name': name,
      'tagline': tagline,
      'description': description,
      'problem': problem,
      'solution': solution,
      'business_model': businessModel,
      'businessModel': businessModel,
      'target_market': targetMarket,
      'targetMarket': targetMarket,
      'industry_name': industryName,
      'stage_name': stageName,
      'city_name': cityName,
      'website_url': websiteUrl,
      'demo_url': demoUrl,
      'founded_year': foundedYear,
      'verification_status': verificationStatus,
      'is_published': isPublished,
      'profile_completion': profileCompletion,
      'follower_count': followerCount,
      'logo_url': logoUrl,
      'cover_image_url': coverImageUrl,
      'target_raise': targetRaise,
      'funding_round': fundingRound,
      'min_ticket': minTicket,
      'valuation_cap': valuationCap,
      'security_type': securityType,
      'growth_rate': growthRate,
      'use_of_funds': useOfFunds,
      'active_users': activeUsers,
      'monthly_revenue': monthlyRevenue,
      'pitch_deck_url': pitchDeckUrl,
      'pitch_deck_file_name': pitchDeckFileName,
      'members': members
          .map((m) => StartupMemberModel.fromEntity(m).toJson())
          .toList(),
      'milestones': milestones
          .map((m) => MilestoneModel.fromEntity(m).toJson())
          .toList(),
    };
  }

  factory StartupModel.fromEntity(StartupEntity entity) {
    return StartupModel(
      id: entity.id,
      ownerUserId: entity.ownerUserId,
      name: entity.name,
      tagline: entity.tagline,
      description: entity.description,
      problem: entity.problem,
      solution: entity.solution,
      businessModel: entity.businessModel,
      targetMarket: entity.targetMarket,
      industryName: entity.industryName,
      stageName: entity.stageName,
      cityName: entity.cityName,
      websiteUrl: entity.websiteUrl,
      demoUrl: entity.demoUrl,
      foundedYear: entity.foundedYear,
      verificationStatus: entity.verificationStatus,
      isPublished: entity.isPublished,
      profileCompletion: entity.profileCompletion,
      followerCount: entity.followerCount,
      members: entity.members,
      milestones: entity.milestones,
      logoUrl: entity.logoUrl,
      coverImageUrl: entity.coverImageUrl,
      targetRaise: entity.targetRaise,
      fundingRound: entity.fundingRound,
      minTicket: entity.minTicket,
      valuationCap: entity.valuationCap,
      securityType: entity.securityType,
      growthRate: entity.growthRate,
      useOfFunds: entity.useOfFunds,
      activeUsers: entity.activeUsers,
      monthlyRevenue: entity.monthlyRevenue,
      pitchDeckUrl: entity.pitchDeckUrl,
      pitchDeckFileName: entity.pitchDeckFileName,
    );
  }
}
