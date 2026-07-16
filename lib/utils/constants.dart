import 'package:flutter/material.dart';

/// The interest options shown during onboarding (requirement #2).
/// This is the single source of truth — add/remove an interest here and
/// the AI service's per-interest prompt tailoring in ai_service.dart.
const List<Map<String, dynamic>> kInterestOptions = [
  {'label': 'Tech', 'icon': Icons.memory},
  {'label': 'Fitness', 'icon': Icons.fitness_center},
  {'label': 'Travel', 'icon': Icons.flight_takeoff},
  {'label': 'Food', 'icon': Icons.restaurant},
  {'label': 'Finance', 'icon': Icons.account_balance_wallet},
];

class AppColors {
  static const primary = Color(0xFF5B5FEF);
  static const primaryDark = Color(0xFF3F42B0);
  static const background = Color(0xFFF7F7FB);
  static const bubbleUser = Color(0xFF5B5FEF);
  static const bubbleAssistant = Color(0xFFFFFFFF);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorSchemeSeed: AppColors.primary,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: Colors.black87,
      elevation: 0,
    ),
  );
}
