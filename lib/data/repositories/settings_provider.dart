import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppSettings {
  final bool aiBeepBefore;
  final bool aiBeepAfter;
  final bool demoMode;
  final String subscriptionPlan;
  final DateTime? memberSince;
  final DateTime? renewalDate;

  const AppSettings({
    this.aiBeepBefore = true,
    this.aiBeepAfter = false,
    this.demoMode = true,
    this.subscriptionPlan = 'Pro',
    this.memberSince,
    this.renewalDate,
  });

  AppSettings copyWith({
    bool? aiBeepBefore,
    bool? aiBeepAfter,
    bool? demoMode,
    String? subscriptionPlan,
    DateTime? memberSince,
    DateTime? renewalDate,
  }) => AppSettings(
    aiBeepBefore: aiBeepBefore ?? this.aiBeepBefore,
    aiBeepAfter: aiBeepAfter ?? this.aiBeepAfter,
    demoMode: demoMode ?? this.demoMode,
    subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
    memberSince: memberSince ?? this.memberSince,
    renewalDate: renewalDate ?? this.renewalDate,
  );
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier();
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(AppSettings(
    memberSince: DateTime(2026, 1, 15),
    renewalDate: DateTime(2027, 1, 15),
  ));

  void toggleAiBeepBefore() => state = state.copyWith(aiBeepBefore: !state.aiBeepBefore);
  void toggleAiBeepAfter() => state = state.copyWith(aiBeepAfter: !state.aiBeepAfter);
  void toggleDemoMode() => state = state.copyWith(demoMode: !state.demoMode);
  void setPlan(String plan) => state = state.copyWith(subscriptionPlan: plan);
}
