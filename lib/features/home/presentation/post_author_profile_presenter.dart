import 'package:flutter/material.dart';

import '../../explore/domain/entities/explore_founder.dart';
import '../../explore/domain/entities/explore_investor.dart';
import '../../explore/presentation/pages/founder_detail_page.dart';
import '../../explore/presentation/pages/investor_detail_page.dart';
import '../domain/entities/post_author_profile.dart';

Widget buildPostAuthorDetailPage(PostAuthorProfile profile) {
  if (profile.profileType == PostAuthorProfileType.investor) {
    return InvestorDetailPage(investor: _toInvestor(profile));
  }
  return FounderDetailPage(founder: _toFounder(profile));
}

ExploreInvestor _toInvestor(PostAuthorProfile profile) {
  final investorType = profile.investorType?.trim();
  final title = profile.title?.trim();
  return ExploreInvestor(
    id: -profile.userId,
    name: profile.name,
    type: title?.isNotEmpty == true
        ? title!
        : investorType?.isNotEmpty == true
        ? _formatInvestorType(investorType!)
        : 'Investor',
    firm: profile.firmName ?? '',
    avatarUrl: profile.avatarUrl ?? '',
    bio: profile.bio ?? '',
    thesis: profile.thesis ?? '',
    industries: profile.preferredIndustries,
    stages: profile.preferredStages,
    ticket: _formatTicketRange(profile),
    minTicket: profile.ticketMin ?? 0,
    maxTicket: profile.ticketMax ?? 0,
    location: profile.location ?? '',
    matchScore: 0,
    isVerified: profile.isVerified,
    portfolio: profile.portfolioHighlights,
    totalInvested: profile.totalInvested ?? '',
    activeDeals: profile.activeDeals ?? -1,
    followers: profile.followersCount,
    matchReasons: const [],
  );
}

ExploreFounder _toFounder(PostAuthorProfile profile) {
  return ExploreFounder(
    id: -profile.userId,
    name: profile.name,
    role: profile.startupRole ?? profile.title ?? 'Founder',
    startupName: profile.startupName ?? '',
    avatarUrl: profile.avatarUrl ?? '',
    location: profile.location ?? '',
    skills: profile.skills,
    followers: profile.followersCount,
    isVerified: profile.isVerified,
    bio: profile.bio ?? '',
    lookingFor: '',
  );
}

String _formatTicketRange(PostAuthorProfile profile) {
  final min = profile.ticketMin;
  final max = profile.ticketMax;
  if (min == null && max == null) return '';

  final currencySymbol = profile.currencySymbol?.trim();
  final prefix = currencySymbol?.isNotEmpty == true ? currencySymbol! : '';
  final range = min == null
      ? 'Up to $prefix${_formatAmount(max!)}'
      : max == null
      ? 'From $prefix${_formatAmount(min)}'
      : min == max
      ? '$prefix${_formatAmount(min)}'
      : '$prefix${_formatAmount(min)} - $prefix${_formatAmount(max)}';
  if (prefix.isNotEmpty) return range;
  final currency = profile.currencyCode?.trim();
  return currency == null || currency.isEmpty ? range : '$range $currency';
}

String _formatAmount(double amount) {
  final absoluteAmount = amount.abs();
  final (divisor, suffix) = absoluteAmount >= 1000000
      ? (1000000.0, 'M')
      : absoluteAmount >= 1000
      ? (1000.0, 'K')
      : (1.0, '');
  final compact = (amount / divisor).toStringAsFixed(1);
  return '${compact.endsWith('.0') ? compact.substring(0, compact.length - 2) : compact}$suffix';
}

String _formatInvestorType(String value) {
  return value
      .replaceAllMapped(
        RegExp(r'([a-z])([A-Z])'),
        (match) => '${match.group(1)} ${match.group(2)}',
      )
      .replaceAll('_', ' ');
}
