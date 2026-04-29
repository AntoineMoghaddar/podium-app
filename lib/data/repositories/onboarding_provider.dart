import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks hire-assistant questionnaire progress
class OnboardingState {
  final int currentStep;   // 0-based
  final int totalSteps;
  final String? driverLevel;
  final String? supportType;
  final List<String> simTitles;
  final String? communicationStyle;
  final String? voicePreference;
  final String? mentoringAnswer;
  final bool isTeamNameSet;
  final bool isComplete;

  const OnboardingState({
    this.currentStep = 0,
    this.totalSteps = 8,
    this.driverLevel,
    this.supportType,
    this.simTitles = const [],
    this.communicationStyle,
    this.voicePreference,
    this.mentoringAnswer,
    this.isTeamNameSet = false,
    this.isComplete = false,
  });

  OnboardingState copyWith({
    int? currentStep,
    String? driverLevel,
    String? supportType,
    List<String>? simTitles,
    String? communicationStyle,
    String? voicePreference,
    String? mentoringAnswer,
    bool? isTeamNameSet,
    bool? isComplete,
  }) => OnboardingState(
    currentStep: currentStep ?? this.currentStep,
    totalSteps: totalSteps,
    driverLevel: driverLevel ?? this.driverLevel,
    supportType: supportType ?? this.supportType,
    simTitles: simTitles ?? this.simTitles,
    communicationStyle: communicationStyle ?? this.communicationStyle,
    voicePreference: voicePreference ?? this.voicePreference,
    mentoringAnswer: mentoringAnswer ?? this.mentoringAnswer,
    isTeamNameSet: isTeamNameSet ?? this.isTeamNameSet,
    isComplete: isComplete ?? this.isComplete,
  );

  double get progress => totalSteps > 0 ? (currentStep + 1) / totalSteps : 0;
}

final onboardingProvider = StateNotifierProvider<OnboardingNotifier, OnboardingState>((ref) {
  return OnboardingNotifier();
});

class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier() : super(const OnboardingState());

  void nextStep() => state = state.copyWith(currentStep: state.currentStep + 1);
  void prevStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }
  void setTeamName(bool v) => state = state.copyWith(isTeamNameSet: v);
  void setDriverLevel(String v) => state = state.copyWith(driverLevel: v);
  void setSupportType(String v) => state = state.copyWith(supportType: v);
  void setSimTitles(List<String> v) => state = state.copyWith(simTitles: v);
  void setCommunicationStyle(String v) => state = state.copyWith(communicationStyle: v);
  void setVoicePreference(String v) => state = state.copyWith(voicePreference: v);
  void setMentoring(String v) => state = state.copyWith(mentoringAnswer: v);
  void complete() => state = state.copyWith(isComplete: true);
  void reset() => state = const OnboardingState();
}
