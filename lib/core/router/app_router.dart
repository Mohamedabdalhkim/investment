/// Central route names used by the app. Keep feature pages out of core widgets;
/// this file only owns navigation identifiers.
abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const verifyEmail = '/verify-email';
  static const home = '/home';
  static const profile = '/profile';
  static const myStartups = '/my-startups';
  static const startupWizard = '/startup-wizard';
  static const notifications = '/notifications';
  static const messages = '/messages';
  static const explore = '/explore';
  static const compareStartups = '/compare-startups';
  static const myAnalytics = '/my-analytics';
  static const startupAnalytics = '/startup-analytics';
  static const adminVerification = '/admin-verification';
}
