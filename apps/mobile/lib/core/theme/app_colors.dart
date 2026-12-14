import 'package:material_ui/material_ui.dart';

/// VoiceMind brand palette. See docs/marketing/brand-guidelines.md.
abstract final class AppColors {
  static const primary = Color(0xFF635BFF);
  static const secondary = Color(0xFF8B5CF6);
  static const accent = Color(0xFF22C7A9);

  static const lightBackground = Color(0xFFF8F9FC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceMuted = Color(0xFFF0F1F6);
  static const lightBorder = Color(0xFFE4E6EE);
  static const lightText = Color(0xFF181A20);
  static const lightTextMuted = Color(0xFF5E6272);

  static const darkBackground = Color(0xFF101114);
  static const darkSurface = Color(0xFF17181C);
  static const darkSurfaceMuted = Color(0xFF1F2026);
  static const darkBorder = Color(0xFF2A2C33);
  static const darkText = Color(0xFFF4F5F7);
  static const darkTextMuted = Color(0xFFA1A4B0);

  static const danger = Color(0xFFE5484D);
  static const warning = Color(0xFFF5A524);
  static const success = Color(0xFF22C7A9);

  // Item-type tints (used sparingly: icons + small chips only).
  static const task = Color(0xFF635BFF);
  static const event = Color(0xFF3B82F6);
  static const reminder = Color(0xFFF5A524);
  static const note = Color(0xFF8B5CF6);
  static const idea = Color(0xFFEC4899);
  static const shopping = Color(0xFF22C7A9);
}
