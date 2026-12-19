import 'package:flutter/material.dart';

/// Centralized color palette for KaamHub.
/// Matches the KaamHub visual design system:
/// Deep forest green (#0E6B4E), warm cream off-white (#F6F4EE),
/// crisp white surfaces (#FFFFFF), warm stone borders (#E3E0D6),
/// warm amber gold (#F2A516), and burnt orange emergency (#C2410C).
class AppColors {
  AppColors._();

  // Primary Brand Colors
  static const Color primary = Color(0xFF0E6B4E);
  static const Color primaryLight = Color(0xFF2FA36B);
  static const Color primaryDark = Color(0xFF0A4D38);
  static const Color primaryTint = Color(0xFFE2F1EA);
  static const Color primaryTintBorder = Color(0xFFBBDCCB);
  static const Color mintLightText = Color(0xFFD8F0E4);
  static const Color splashTextLight = Color(0xFFE6F4EC);
  static const Color splashSubtleLight = Color(0xFFCFE8DC);

  // Secondary Accent Colors
  static const Color secondary = Color(0xFF0E6B4E);
  static const Color secondaryLight = Color(0xFF2FA36B);

  // Accent (Warm Amber Gold)
  static const Color accent = Color(0xFFF2A516);
  static const Color accentLight = Color(0xFFFFE3A3);
  static const Color amberBg = Color(0xFFFFF1CC);
  static const Color amberBorder = Color(0xFFF0D78A);
  static const Color amberText = Color(0xFF7A4B00);
  static const Color amberDarkText = Color(0xFF5C4300);

  // Emergency / Burnt Orange
  static const Color emergency = Color(0xFFC2410C);
  static const Color emergencyLight = Color(0xFFFFE3D3);
  static const Color emergencyBg = Color(0xFFFDE6D8);
  static const Color emergencyBorder = Color(0xFFF3C3A8);
  static const Color emergencyDark = Color(0xFF9A3412);

  // Verified / Info Blue
  static const Color verifiedBg = Color(0xFFE3ECFB);
  static const Color verifiedText = Color(0xFF174BA6);
  static const Color focusBlue = Color(0xFF1D5FD0);

  // Neutral Surfaces & Borders
  static const Color background = Color(0xFFF6F4EE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFE9E6DC);
  static const Color surfaceAlt = Color(0xFFECEAE2);
  static const Color cardBorder = Color(0xFFE3E0D6);
  static const Color divider = Color(0xFFE3E0D6);

  // Map Surface Palette
  static const Color mapLand = Color(0xFFEEECE5);
  static const Color mapWater = Color(0xFFC9DEE6);
  static const Color mapPark = Color(0xFFD8E8D9);

  // Typography Colors
  static const Color textPrimary = Color(0xFF12201A);
  static const Color textBody = Color(0xFF2B3A33);
  static const Color textSecondary = Color(0xFF55635B);
  static const Color textMuted = Color(0xFF8E958E);

  // Semantic Feedback Colors
  static const Color success = Color(0xFF2FA36B);
  static const Color onlineGreen = Color(0xFF2FA36B);
  static const Color error = Color(0xFFC2410C);
  static const Color warning = Color(0xFFF2A516);
  static const Color info = Color(0xFF174BA6);

  // Status Badge Colors
  static const Color badgePendingBg = Color(0xFFFFF1CC);
  static const Color badgePendingText = Color(0xFF7A4B00);
  static const Color badgeApprovedBg = Color(0xFFE2F1EA);
  static const Color badgeApprovedText = Color(0xFF0A4D38);
  static const Color badgeRejectedBg = Color(0xFFFDE6D8);
  static const Color badgeRejectedText = Color(0xFF9A3412);
}
