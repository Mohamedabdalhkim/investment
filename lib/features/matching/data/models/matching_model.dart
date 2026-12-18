import '../../domain/entities/matching.dart';

class RecommendationModel extends Recommendation {
  const RecommendationModel({
    required super.id,
    required super.itemType,
    required super.itemId,
    required super.title,
    required super.subtitle,
    required super.matchScore,
    required super.reason,
    required super.generatedAt,
  });

  factory RecommendationModel.fromJson(Map<String, dynamic> json) {
    return RecommendationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      itemType: json['itemType']?.toString() ?? 'Startup',
      itemId: (json['itemId'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      matchScore: (json['matchScore'] as num?)?.toDouble() ?? 0.0,
      reason: json['reason']?.toString() ?? '',
      generatedAt: json['generatedAt'] != null
          ? DateTime.tryParse(json['generatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'itemType': itemType,
      'itemId': itemId,
      'title': title,
      'subtitle': subtitle,
      'matchScore': matchScore,
      'reason': reason,
      'generatedAt': generatedAt.toIso8601String(),
    };
  }
}

class MatchItemModel extends MatchItem {
  const MatchItemModel({
    required super.id,
    required super.investorId,
    required super.investorName,
    required super.startupId,
    required super.startupName,
    required super.matchedAt,
    super.scoreAtMatch,
    super.closedAt,
  });

  factory MatchItemModel.fromJson(Map<String, dynamic> json) {
    return MatchItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      investorId: (json['investorId'] as num?)?.toInt() ?? 0,
      investorName: json['investorName']?.toString() ?? '',
      startupId: (json['startupId'] as num?)?.toInt() ?? 0,
      startupName: json['startupName']?.toString() ?? '',
      matchedAt: json['matchedAt'] != null
          ? DateTime.tryParse(json['matchedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      scoreAtMatch: (json['scoreAtMatch'] as num?)?.toDouble(),
      closedAt: json['closedAt'] != null
          ? DateTime.tryParse(json['closedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'investorId': investorId,
      'investorName': investorName,
      'startupId': startupId,
      'startupName': startupName,
      'matchedAt': matchedAt.toIso8601String(),
      if (scoreAtMatch != null) 'scoreAtMatch': scoreAtMatch,
      if (closedAt != null) 'closedAt': closedAt!.toIso8601String(),
    };
  }
}

class InterestResultModel extends InterestResult {
  const InterestResultModel({
    required super.interestId,
    required super.isMutualMatch,
    super.matchedAt,
    super.scoreAtMatch,
    required super.message,
  });

  factory InterestResultModel.fromJson(Map<String, dynamic> json) {
    return InterestResultModel(
      interestId: (json['interestId'] as num?)?.toInt() ?? 0,
      isMutualMatch: json['isMutualMatch'] as bool? ?? false,
      matchedAt: json['matchedAt'] != null
          ? DateTime.tryParse(json['matchedAt'].toString())
          : null,
      scoreAtMatch: (json['scoreAtMatch'] as num?)?.toDouble(),
      message: json['message']?.toString() ?? '',
    );
  }
}
