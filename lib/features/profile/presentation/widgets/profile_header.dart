import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/countries.dart';
import '../../domain/entities/user_profile.dart';
import '../../../startups/presentation/widgets/custom_startup_image.dart';

class ProfileHeader extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEdit;
  final VoidCallback onShare;
  final ValueChanged<Country> onCountryChanged;
  final String? shareNotice;

  const ProfileHeader({
    super.key,
    required this.profile,
    required this.onEdit,
    required this.onShare,
    required this.onCountryChanged,
    this.shareNotice,
  });

  Future<void> _launchExternalUrl(BuildContext context, String rawUrl) async {
    if (rawUrl.trim().isEmpty) return;
    String url = rawUrl.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        final launched =
            await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open link: $url'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open link: $url'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  String _cleanLinkedInDisplay(String raw) {
    var v = raw.trim();
    v = v.replaceAll(RegExp(r'^https?:\/\/', caseSensitive: false), '');
    v = v.replaceAll(
        RegExp(r'^(www\.)?linkedin\.com\/in\/', caseSensitive: false), '');
    if (v.endsWith('/')) v = v.substring(0, v.length - 1);
    return v.isNotEmpty ? 'in/$v' : 'LinkedIn';
  }

  String _cleanTwitterDisplay(String raw) {
    var v = raw.trim();
    v = v.replaceAll(RegExp(r'^https?:\/\/', caseSensitive: false), '');
    v = v.replaceAll(
        RegExp(r'^(www\.)?(twitter|x)\.com\/', caseSensitive: false), '');
    if (v.endsWith('/')) v = v.substring(0, v.length - 1);
    if (!v.startsWith('@')) v = '@$v';
    return v;
  }

  String _cleanWebsiteDisplay(String raw) {
    var v = raw.trim();
    v = v.replaceAll(RegExp(r'^https?:\/\/', caseSensitive: false), '');
    if (v.endsWith('/')) v = v.substring(0, v.length - 1);
    return v;
  }

  String _normalizeLinkedIn(String raw) {
    var v = raw.trim();
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    if (v.startsWith('linkedin.com') || v.startsWith('www.linkedin.com')) {
      return 'https://$v';
    }
    return 'https://www.linkedin.com/in/$v';
  }

  String _normalizeTwitter(String raw) {
    var v = raw.trim();
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    if (v.startsWith('twitter.com') || v.startsWith('x.com')) {
      return 'https://$v';
    }
    if (v.startsWith('@')) {
      v = v.substring(1);
    }
    return 'https://x.com/$v';
  }

  String _normalizeWebsite(String raw) {
    var v = raw.trim();
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    return 'https://$v';
  }

  @override
  Widget build(BuildContext context) {
    final isEntrepreneur = profile.role == UserRole.entrepreneur;
    final initials = profile.fullName.trim().split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join('').toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cover & Avatar stack
        Stack(
          clipBehavior: Clip.none,
          children: [
            // Cover banner
            Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isEntrepreneur
                      ? [AppColors.primary, AppColors.accentPurple]
                      : [AppColors.selectionTint, AppColors.lavenderBorder],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: profile.coverUrl.isNotEmpty
                  ? CustomStartupImage(
                      imagePath: profile.coverUrl,
                      fit: BoxFit.cover,
                      placeholder: const SizedBox.shrink(),
                    )
                  : null,
            ),
            // Avatar
            Positioned(
              left: 16,
              bottom: -40,
              child: Stack(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.white, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: profile.photoUrl.isNotEmpty
                        ? CustomStartupImage(
                            imagePath: profile.photoUrl,
                            fit: BoxFit.cover,
                            placeholder: Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                  ),
                  if (profile.isVerified)
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.check,
                          size: 13,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Actions on top of cover: Share & Edit
            Positioned(
              right: 16,
              bottom: 12,
              child: Row(
                children: [
                  InkWell(
                    onTap: onShare,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Text(
                        'Share Profile',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onEdit,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        // Info container below avatar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Full Name & Verified Pill
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      profile.fullName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  profile.isVerified
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            profile.verificationBadge.isNotEmpty
                                ? profile.verificationBadge
                                : (isEntrepreneur ? 'Verified Founder' : 'Verified Investor'),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: profile.verificationBadge
                                    .toLowerCase()
                                    .contains('rejected')
                                ? AppColors.error.withValues(alpha: 0.12)
                                : (profile.verificationBadge
                                        .toLowerCase()
                                        .contains('pending')
                                    ? AppColors.warning.withValues(alpha: 0.14)
                                    : AppColors.cardBorder
                                        .withValues(alpha: 0.5)),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            profile.verificationBadge.isNotEmpty
                                ? profile.verificationBadge
                                : (isEntrepreneur ? 'Founder' : 'Investor'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: profile.verificationBadge
                                      .toLowerCase()
                                      .contains('rejected')
                                  ? AppColors.error
                                  : (profile.verificationBadge
                                          .toLowerCase()
                                          .contains('pending')
                                      ? AppColors.warning
                                      : AppColors.textMuted),
                            ),
                          ),
                        ),
                ],
              ),
              const SizedBox(height: 3),

              // Title / Company
              Text(
                profile.title.isNotEmpty ? profile.title : (profile.companyName.isNotEmpty ? 'Founder · ${profile.companyName}' : ''),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),

              // Location, Country badge with currency, & LinkedIn
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  // Country badge (Fixed from registration)
                  Tooltip(
                    message: 'Country is fixed at registration',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        border: Border.all(color: AppColors.cardBorder),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            profile.country.flagEmoji,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            profile.country.name,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              profile.country.currencyCode,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (profile.website.isNotEmpty)
                    InkWell(
                      onTap: () => _launchExternalUrl(
                        context,
                        _normalizeWebsite(profile.website),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.language,
                              size: 13,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _cleanWebsiteDisplay(profile.website),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (profile.linkedIn.isNotEmpty)
                    InkWell(
                      onTap: () => _launchExternalUrl(
                        context,
                        _normalizeLinkedIn(profile.linkedIn),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: const BoxDecoration(
                                color: AppColors.linkedInAlt,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'in',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _cleanLinkedInDisplay(profile.linkedIn),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (profile.twitter.isNotEmpty)
                    InkWell(
                      onTap: () => _launchExternalUrl(
                        context,
                        _normalizeTwitter(profile.twitter),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'X',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _cleanTwitterDisplay(profile.twitter),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Bio
              if (profile.bio.isNotEmpty)
                Text(
                  profile.background.isNotEmpty
                      ? '${profile.bio} Previously: ${profile.background}.'
                      : profile.bio,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textBody,
                    height: 1.5,
                  ),
                ),
              const SizedBox(height: 12),

              // Verification & Status Badges
              if (profile.verificationBadge.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: [
                    _Badge(
                      label: profile.verificationBadge,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              const SizedBox(height: 12),

              // Expertise chips
              if (profile.expertise.isNotEmpty)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: profile.expertise.map((exp) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.grayBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        exp,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  }).toList(),
                ),

              // Share notice notification
              if (shareNotice != null && shareNotice!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppColors.successDark,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        shareNotice!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.successDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
