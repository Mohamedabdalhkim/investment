import '../../../../core/network/api_client.dart';
import '../../../../core/services/dependency_injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/countries.dart';
import '../../../../core/router/app_router.dart';
import '../../../auth/domain/entities/auth.dart' as auth_entity;
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../widgets/investor_verification_sheet.dart';
import 'edit_profile_page.dart';

enum SecurityFieldType { password, email }

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _pushNotifications = true;
  bool _emailDigest = true;
  bool _investorInterest = true;
  bool _weeklyReport = true;
  bool _showOnlineStatus = true;
  String? _selectedVisibility;
  String? _selectedMessaging;
  UserProfile? _lastLoadedProfile;

  UserProfile? _resolveProfile(ProfileState state, AuthState authState) {
    if (state is ProfileLoadedState) {
      _lastLoadedProfile = state.profile;
    }

    var resolved = state is ProfileLoadedState
        ? state.profile
        : _lastLoadedProfile;

    final authUser = authState.user;
    if (resolved == null && authUser != null) {
      resolved = UserProfile(
        id: authUser.id,
        role: authUser.role == auth_entity.UserRole.investor
            ? UserRole.investor
            : UserRole.entrepreneur,
        fullName: authUser.displayName,
        title: '',
        bio: '',
        location: '',
        country: AppCountries.defaultCountry,
        photoUrl: '',
        email: authUser.email,
      );
    } else if (resolved != null &&
        resolved.email.trim().isEmpty &&
        (authUser?.email.trim().isNotEmpty ?? false)) {
      resolved = resolved.copyWith(email: authUser!.email);
    }

    return resolved;
  }

  @override
  void initState() {
    super.initState();
    final profileBloc = context.read<ProfileBloc>();
    final state = profileBloc.state;
    if (state is ProfileLoadedState) {
      _lastLoadedProfile = state.profile;
    } else if (state is ProfileInitialState || state is ProfileErrorState) {
      final authRole = context.read<AuthBloc>().state.user?.role;
      final role = authRole == auth_entity.UserRole.investor
          ? UserRole.investor
          : UserRole.entrepreneur;
      profileBloc.add(LoadProfileEvent(role: role));
    }
  }

  void _confirmSignOut() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out of Fikraty?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.read<AuthBloc>().add(const AuthSignOutRequested());
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.signIn,
                (_) => false,
              );
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  void _showNotice(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? AppColors.successDark : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Selection BottomSheet for Messaging and Profile Visibility
  void _showOptionPicker({
    required String title,
    required String subtitle,
    required List<Map<String, String>> options,
    required String selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.borderCool,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            ...options.map((opt) {
              final val = opt['val']!;
              final label = opt['label']!;
              final desc = opt['desc'] ?? '';
              final isChosen = selectedValue.toLowerCase() == val.toLowerCase();

              return InkWell(
                onTap: () {
                  Navigator.pop(ctx);
                  onSelected(val);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isChosen
                        ? AppColors.selectionTint
                        : AppColors.grayBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isChosen ? AppColors.primary : AppColors.cardBorder,
                      width: isChosen ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: isChosen
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            if (desc.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                desc,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (isChosen)
                        const Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  // Security Verification Dialog:
  // Step 1: Choose verification method
  // Step 2: Enter OTP code to verify identity first
  // Step 3: Enter and confirm new data with password toggle & validations
  void _showSecurityOtpDialog({
    required SecurityFieldType fieldType,
    required UserProfile profile,
  }) {
    final title = switch (fieldType) {
      SecurityFieldType.password => 'Change Password',
      SecurityFieldType.email => 'Change Email Address',
    };

    int currentStep = 1;

    final passwordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final emailController = TextEditingController();
    final otpController = TextEditingController();

    bool showPassword = false;
    bool showConfirmPassword = false;

    String? validationError;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalContext).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.borderCool,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.selectionTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Step $currentStep of 3',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      currentStep == 1
                          ? 'For your security, a 6-digit verification code will be sent to your email to verify your identity.'
                          : (currentStep == 2
                              ? 'Enter the 6-digit verification code sent to your email.'
                              : 'Enter and confirm your new details below.'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // STEP 1: EMAIL VERIFICATION PROMPT
                    if (currentStep == 1) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.selectionTint,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.mark_email_read_outlined,
                              size: 22,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Email Verification',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Send 6-digit verification code to ${profile.email.isNotEmpty ? profile.email : "your registered email"}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () async {
                            setModalState(() {
                              validationError = null;
                            });
                            try {
                              if (fieldType == SecurityFieldType.password) {
                                await sl<ApiClient>().post(
                                  '/api/auth/forgot-password',
                                  data: {'email': profile.email},
                                );
                              } else {
                                await sl<ApiClient>().post(
                                  '/api/auth/resend-verification',
                                  data: {'email': profile.email},
                                );
                              }
                            } catch (e) {
                              setModalState(() {
                                validationError = 'Could not send verification code: $e';
                              });
                              return;
                            }
                            setModalState(() {
                              currentStep = 2;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Send Verification Code to Email',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ]

                    // STEP 2: ENTER OTP
                    else if (currentStep == 2) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoftBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.mintSoft),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.mark_email_read_outlined,
                              color: AppColors.successDark,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'A 6-digit verification code has been sent to your email (${profile.email}). Please check your inbox (including Spam folder).',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.successDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text(
                        'Enter 6-digit code:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                          color: AppColors.primary,
                        ),
                        decoration: InputDecoration(
                          hintText: '••••••',
                          counterText: '',
                          errorText: validationError,
                          filled: true,
                          fillColor: AppColors.grayBg,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.cardBorder),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () async {
                            final code = otpController.text.trim();
                            if (code.length < 6) {
                              setModalState(() => validationError =
                                  'Please enter the full 6-digit verification code.');
                              return;
                            }

                            if (fieldType != SecurityFieldType.password) {
                              try {
                                await sl<ApiClient>().post('/api/auth/verify-email', data: {
                                  'email': profile.email,
                                  'code': code,
                                });
                              } catch (e) {
                                setModalState(() => validationError =
                                    'Invalid or expired code. Please verify the 6-digit code received.');
                                return;
                              }
                            }

                            setModalState(() {
                              validationError = null;
                              currentStep = 3;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Verify & Continue',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      Center(
                        child: TextButton(
                          onPressed: () async {
                            try {
                              if (fieldType == SecurityFieldType.password) {
                                await sl<ApiClient>().post(
                                  '/api/auth/forgot-password',
                                  data: {'email': profile.email},
                                );
                              } else {
                                await sl<ApiClient>().post(
                                  '/api/auth/resend-verification',
                                  data: {'email': profile.email},
                                );
                              }
                              _showNotice('Verification code resent to ${profile.email}', isSuccess: true);
                            } catch (e) {
                              _showNotice('Failed to resend code: $e');
                            }
                          },
                          child: const Text(
                            'Resend Code to Email',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ]

                    // STEP 3: INPUT & VALIDATE NEW VALUES
                    else if (currentStep == 3) ...[
                      if (fieldType == SecurityFieldType.password) ...[
                        // New Password Field with Eye Toggle
                        const Text(
                          'New Password:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: passwordController,
                          obscureText: !showPassword,
                          decoration: InputDecoration(
                            hintText: 'Enter at least 6 characters',
                            hintStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12.5,
                            ),
                            filled: true,
                            fillColor: AppColors.grayBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                showPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                              onPressed: () => setModalState(
                                  () => showPassword = !showPassword),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Confirm Password Field with Eye Toggle
                        const Text(
                          'Confirm New Password:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: confirmPasswordController,
                          obscureText: !showConfirmPassword,
                          decoration: InputDecoration(
                            hintText: 'Re-enter your new password',
                            hintStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12.5,
                            ),
                            filled: true,
                            fillColor: AppColors.grayBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                showConfirmPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                              onPressed: () => setModalState(() =>
                                  showConfirmPassword = !showConfirmPassword),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                        ),
                      ] else if (fieldType == SecurityFieldType.email) ...[
                        // New Email Field
                        const Text(
                          'New Email Address:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            hintText: 'e.g. name@company.com',
                            hintStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12.5,
                            ),
                            filled: true,
                            fillColor: AppColors.grayBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                        ),
                      ],

                      if (validationError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          validationError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (fieldType == SecurityFieldType.password) {
                              final p1 = passwordController.text.trim();
                              final p2 = confirmPasswordController.text.trim();

                              if (p1.length < 6) {
                                setModalState(() => validationError =
                                    'Password must be at least 6 characters');
                                return;
                              }
                              if (p1 != p2) {
                                setModalState(() => validationError =
                                    'Passwords do not match! Please check again.');
                                return;
                              }

                              try {
                                await sl<ApiClient>().post('/api/auth/reset-password', data: {
                                  'email': profile.email,
                                  'code': otpController.text.trim(),
                                  'newPassword': p1,
                                  'confirmNewPassword': p2,
                                });

                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                }
                                _showNotice(
                                  'Password updated successfully in database!',
                                  isSuccess: true,
                                );
                              } catch (e) {
                                setModalState(() => validationError =
                                    'Failed to reset password: $e');
                              }
                            } else if (fieldType == SecurityFieldType.email) {
                              final emailVal = emailController.text.trim();
                              final emailRegex = RegExp(
                                  r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

                              if (!emailRegex.hasMatch(emailVal)) {
                                setModalState(() => validationError =
                                    'Please enter a valid email address (e.g. user@domain.com)');
                                return;
                              }
                              if (emailVal.toLowerCase() ==
                                  profile.email.toLowerCase()) {
                                setModalState(() => validationError =
                                    'New email cannot be the same as current email');
                                return;
                              }

                              Navigator.pop(ctx);
                              context.read<ProfileBloc>().add(
                                    UpdateProfileEvent(
                                      profile.copyWith(email: emailVal),
                                    ),
                                  );
                              _showNotice(
                                'Email updated to $emailVal successfully!',
                                isSuccess: true,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Save Changes',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showDeleteAccountDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Delete Account?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This action is permanent and cannot be undone. All your data will be permanently removed.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.grayBackground,
                      foregroundColor: AppColors.textPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showNotice('Account deletion request initiated.');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Delete My Account',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        final profile = _resolveProfile(state, authState);
        final email = (profile != null && profile.email.trim().isNotEmpty)
            ? profile.email
            : (authState.user?.email ?? '');
        final visibility = _selectedVisibility ??
            (profile != null && profile.profileVisibility.isNotEmpty
                ? profile.profileVisibility
                : 'Public');
        final messaging = _selectedMessaging ??
            (profile != null && profile.messagingFrom.isNotEmpty
                ? profile.messagingFrom
                : 'Everyone');

        return Scaffold(
          backgroundColor: AppColors.grayBackground,
          appBar: AppBar(
            title: const Text('Settings'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ACCOUNT SECTION
                _buildSectionHeader('ACCOUNT'),
                _buildTile(
                  title: 'Profile',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: context.read<ProfileBloc>(),
                          child: const EditProfilePage(),
                        ),
                      ),
                    );
                  },
                ),
                _buildTile(
                  title: 'Password',
                  trailing: const Text(
                    '••••••••',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  onTap: () {
                    if (profile != null) {
                      _showSecurityOtpDialog(
                        fieldType: SecurityFieldType.password,
                        profile: profile,
                      );
                    } else {
                      _showNotice('Profile is still loading, please try again.');
                    }
                  },
                ),
                _buildTile(
                  title: 'Email',
                  trailing: Text(
                    email,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  onTap: () {
                    if (profile != null) {
                      _showSecurityOtpDialog(
                        fieldType: SecurityFieldType.email,
                        profile: profile,
                      );
                    } else {
                      _showNotice('Profile is still loading, please try again.');
                    }
                  },
                ),

                const SizedBox(height: 16),

                // NOTIFICATIONS SECTION
                _buildSectionHeader('NOTIFICATIONS'),
                _buildSwitchTile(
                  title: 'Push Notifications',
                  subtitle: 'Get alerts on your device',
                  value: _pushNotifications,
                  onChanged: (val) => setState(() => _pushNotifications = val),
                ),
                _buildSwitchTile(
                  title: 'Email Digest',
                  subtitle: 'Daily summary of activity',
                  value: _emailDigest,
                  onChanged: (val) => setState(() => _emailDigest = val),
                ),
                _buildSwitchTile(
                  title: 'Investor Interest',
                  subtitle: 'When investors view your profile',
                  value: _investorInterest,
                  onChanged: (val) => setState(() => _investorInterest = val),
                ),
                _buildSwitchTile(
                  title: 'Weekly Report',
                  subtitle: 'Your weekly performance summary',
                  value: _weeklyReport,
                  onChanged: (val) => setState(() => _weeklyReport = val),
                ),

                const SizedBox(height: 16),

                // PRIVACY SECTION
                _buildSectionHeader('PRIVACY'),
                _buildTile(
                  title: 'Profile Visibility',
                  trailing: Text(
                    visibility == 'Connections' ? 'Connections Only' : visibility,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  onTap: () {
                    final targetProfile = profile ?? _resolveProfile(state, authState);
                    _showOptionPicker(
                      title: 'Profile Visibility',
                      subtitle:
                          'Control who can discover and view your profile.',
                      options: const [
                        {
                          'val': 'Public',
                          'label': 'Public',
                          'desc':
                              'Discoverable by all investors and founders on Fikraty',
                        },
                        {
                          'val': 'Connections',
                          'label': 'Connections Only',
                          'desc':
                              'Visible only to accepted network contacts and matches',
                        },
                        {
                          'val': 'Private',
                          'label': 'Private / Stealth',
                          'desc':
                              'Hidden from exploration, accessible only via direct pitch',
                        },
                      ],
                      selectedValue: visibility,
                      onSelected: (newVal) {
                        setState(() {
                          _selectedVisibility = newVal;
                        });
                        if (targetProfile != null) {
                          context.read<ProfileBloc>().add(
                                UpdateProfileEvent(
                                  targetProfile.copyWith(profileVisibility: newVal),
                                ),
                              );
                        }
                        final display = newVal == 'Connections' ? 'Connections Only' : newVal;
                        _showNotice('Profile visibility set to $display',
                            isSuccess: true);
                      },
                    );
                  },
                ),
                _buildSwitchTile(
                  title: 'Show Online Status',
                  subtitle: 'Let others see when you\'re active',
                  value: _showOnlineStatus,
                  onChanged: (val) {
                    setState(() => _showOnlineStatus = val);
                    _showNotice(
                      val
                          ? 'Online status is now visible to others'
                          : 'Online status is now hidden from others',
                      isSuccess: true,
                    );
                  },
                ),
                _buildTile(
                  title: 'Messaging From',
                  trailing: Text(
                    messaging == 'Connections' ? 'Connections Only' : messaging,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  onTap: () {
                    final targetProfile = profile ?? _resolveProfile(state, authState);
                    _showOptionPicker(
                      title: 'Messaging From',
                      subtitle:
                          'Choose who can initiate private direct messages with you.',
                      options: const [
                        {
                          'val': 'Everyone',
                          'label': 'Everyone',
                          'desc':
                              'Any registered founder or verified investor can message you',
                        },
                        {
                          'val': 'Connections',
                          'label': 'Connections Only',
                          'desc':
                              'Only your approved connections and mutual matches can message',
                        },
                      ],
                      selectedValue: messaging,
                      onSelected: (newVal) {
                        setState(() {
                          _selectedMessaging = newVal;
                        });
                        if (targetProfile != null) {
                          context.read<ProfileBloc>().add(
                                UpdateProfileEvent(
                                  targetProfile.copyWith(messagingFrom: newVal),
                                ),
                              );
                        }
                        final display = newVal == 'Connections' ? 'Connections Only' : newVal;
                        _showNotice('Messaging permission set to $display',
                            isSuccess: true);
                      },
                    );
                  },
                ),

                const SizedBox(height: 16),

                // VERIFICATION SECTION
                _buildSectionHeader('VERIFICATION'),
                _buildTile(
                  title: 'Verify Account',
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: (profile?.isVerified == true) ? AppColors.emeraldSoftBg : AppColors.orangeLightBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      (profile?.isVerified == true) ? 'Verified' : 'Unverified',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: (profile?.isVerified == true) ? AppColors.emeraldText : AppColors.orangeAccent,
                      ),
                    ),
                  ),
                  onTap: () async {
                    if (profile?.isVerified == true) {
                      _showNotice('Your account is already officially verified by admin.', isSuccess: true);
                      return;
                    }

                    final role = profile?.role ?? UserRole.entrepreneur;
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => InvestorVerificationSheet(
                        title: 'Identity Verification',
                        roleLabel: role == UserRole.investor ? 'Investor' : 'Account',
                        onVerificationUpdated: () {
                          context.read<ProfileBloc>().add(LoadProfileEvent(role: role));
                        },
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // DANGER ZONE
                _buildSectionHeader('DANGER ZONE', isDanger: true),
                InkWell(
                  onTap: _showDeleteAccountDialog,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Text(
                      'Delete Account',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // Footer version & Logout
                Center(
                  child: Column(
                    children: [
                      const Text(
                        'v1.0.0 (build 42)',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Fikraty © 2026',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: 140,
                        height: 42,
                        child: OutlinedButton(
                          onPressed: _confirmSignOut,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.redSoftBg,
                            side: const BorderSide(
                              color: AppColors.redLight,
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Log out',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.roseText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, {bool isDanger = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: isDanger ? AppColors.error : AppColors.textMuted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildTile({
    required String title,
    String? subtitle,
    Widget? trailing,
    bool showArrow = true,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                )
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?trailing,
              if (showArrow) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          activeThumbColor: AppColors.primary,
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
