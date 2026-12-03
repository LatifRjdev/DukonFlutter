import 'package:flutter/material.dart';

class AppColors {
  // Brand gradient (aligned with design spec: indigo-500 → violet-500)
  static const Color gradientStart = Color(0xFF6366F1);
  static const Color gradientMid = Color(0xFF7C6AF0);
  static const Color gradientEnd = Color(0xFF8B5CF6);

  // Primary brand
  static const Color primary = Color(0xFF4F52D0);       // indigo-600 region — passes WCAG AA (6.09:1 on white)
  static const Color primaryDark = Color(0xFF5E60EC);   // indigo-500 region for dark theme — passes WCAG AA (4.82:1 on white)
  static const Color onPrimary = Colors.white;

  // Secondary (gradient partner / accents)
  static const Color secondary = Color(0xFF8B5CF6);     // violet-500
  static const Color secondaryDark = Color(0xFFA78BFA); // violet-400

  // Light theme surfaces
  static const Color lightBackground = Color(0xFFF4F0FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF9F5FC);
  static const Color lightBorder = Color(0xFFE8E0F0);
  static const Color lightTextPrimary = Color(0xFF1E1B4B);
  static const Color lightTextSecondary = Color(0xFF475569);  // slate-600 — passes WCAG AA (7.58:1 on white)
  static const Color lightTextHint = Color(0xFF64748B);       // slate-500 — passes WCAG AA-large (4.76:1 on white)

  // Dark theme surfaces (not pure black — prevents OLED smear)
  static const Color darkBackground = Color(0xFF0F0A1A);
  static const Color darkSurface = Color(0xFF1A1128);
  static const Color darkSurfaceElevated = Color(0xFF241937);
  static const Color darkBorder = Color(0xFF2D2042);
  static const Color darkTextPrimary = Color(0xFFF0ECF8);
  static const Color darkTextSecondary = Color(0xFFC4B5FD);
  static const Color darkTextHint = Color(0xFFA09CB0);

  // Semantic accents (light theme values; dark variants via context.* extensions)
  static const Color success = Color(0xFF047857);       // emerald-700 — passes WCAG AA (5.48:1 white on success)
  static const Color successDark = Color(0xFF05865D);   // emerald-700 variant for dark — passes WCAG AA (4.59:1 white on successDark)
  static const Color successBg = Color(0xFFD1FAE5);

  // amber-700, not amber-500. The semantic accents around it each carry a
  // measured ratio in their comment; `warning` was the one the sweep that
  // produced those numbers missed, and amber-500 on white reads 2.15:1 —
  // under half of what AA asks for, and this is a till used in daylight.
  // amber-700 is the lightest step on the ramp that clears 4.5:1, so it
  // stays as close to the old hue as the requirement allows.
  static const Color warning = Color(0xFFB45309);       // amber-700 — passes WCAG AA (5.02:1 white on warning)
  static const Color warningDark = Color(0xFFFBBF24);   // amber-400 for dark — passes WCAG AA (9.91:1 on darkSurface)
  static const Color warningBg = Color(0xFFFEF3C7);

  static const Color error = Color(0xFFDC2626);         // red-600 — passes WCAG AA (4.83:1 white on error)
  static const Color errorDark = Color(0xFFDC2626);     // red-600 for dark — passes WCAG AA (4.83:1 white on errorDark)
  static const Color errorBg = Color(0xFFFEE2E2);

  static const Color info = Color(0xFF2563EB);          // blue-600 — passes WCAG AA (5.17:1 white on info)
  static const Color infoDark = Color(0xFF2563EB);      // blue-600 for dark — passes WCAG AA (5.17:1 white on infoDark)
  static const Color infoBg = Color(0xFFDBEAFE);

  // Accent tints for icon backgrounds (light mode)
  static const Color primaryTint = Color(0xFFEDE9FE);   // violet-100
  static const Color successTint = Color(0xFFD1FAE5);
  static const Color dangerTint = Color(0xFFFEE2E2);
  static const Color warningTint = Color(0xFFFEF3C7);
  static const Color infoTint = Color(0xFFDBEAFE);

  // Utility
  static const Color disabled = Color(0xFFCBD5E1);

  // Glassmorphism (dark theme only)
  static const Color glassBg = Color(0x14B387F5);       // rgba(139,92,246,0.08)
  static const Color glassBorder = Color(0x1FFFFFFF);   // rgba(255,255,255,0.12)
  static const Color glassElevated = Color(0x1FB387F5); // rgba(139,92,246,0.12)
}
