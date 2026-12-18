import 'package:equatable/equatable.dart';

class Recommendation extends Equatable {
  final int id;
  final String itemType; // "Startup", "Investor"
  final int itemId;
  final String title;
  final String subtitle;
  final double matchScore;
  final String reason;
  final DateTime generatedAt;

  const Recommendation({
    required this.id,
    required this.itemType,
    required this.itemId,
    required this.title,
    required this.subtitle,
    required this.matchScore,
    required this.reason,
    required this.generatedAt,
  });

  @override
  List<Object?> get props => [id, itemType, itemId, title, matchScore];
}

class MatchItem extends Equatable {
  final int id;
  final int investorId;
  final String investorName;
  final int startupId;
  final String startupName;
  final DateTime matchedAt;
  final double? scoreAtMatch;
  final DateTime? closedAt;

  const MatchItem({
    required this.id,
    required this.investorId,
    required this.investorName,
    required this.startupId,
    required this.startupName,
    required this.matchedAt,
    this.scoreAtMatch,
    this.closedAt,
  });

  @override
  List<Object?> get props => [id, investorId, startupId, matchedAt];
}

class InterestResult extends Equatable {
  final int interestId;
  final bool isMutualMatch;
  final DateTime? matchedAt;
  final double? scoreAtMatch;
  final String message;

  const InterestResult({
    required this.interestId,
    required this.isMutualMatch,
    this.matchedAt,
    this.scoreAtMatch,
    required this.message,
  });

  @override
  List<Object?> get props => [interestId, isMutualMatch, scoreAtMatch];
}
