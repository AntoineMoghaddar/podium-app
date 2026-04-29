import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/onboarding_provider.dart';

class HireQuestionnaireScreen extends ConsumerStatefulWidget {
  const HireQuestionnaireScreen({super.key});

  @override
  ConsumerState<HireQuestionnaireScreen> createState() => _HireQuestionnaireScreenState();
}

class _HireQuestionnaireScreenState extends ConsumerState<HireQuestionnaireScreen> {
  int _step = 0;
  String? _selected;
  final Set<String> _multiSelected = {};

  List<_Question> get _questions => [
    _Question('What is your current driver level?', AppConstants.driverLevels, false),
    _Question('What type of support are you looking for first?', AppConstants.supportTypes, false),
    _Question('What simulation titles do you primarily drive?', AppConstants.simTitles, true),
    _Question('What kind of communication do you prefer?', AppConstants.communicationStyles, false),
    _Question('Do you have a language or voice preference?', AppConstants.voicePreferences, false),
    _Question('Are you open to mentoring a newer AI with potential?', AppConstants.mentoringOptions, false),
  ];

  void _selectAndNext(String value) {
    final notifier = ref.read(onboardingProvider.notifier);
    switch (_step) {
      case 0: notifier.setDriverLevel(value);
      case 1: notifier.setSupportType(value);
      case 3: notifier.setCommunicationStyle(value);
      case 4: notifier.setVoicePreference(value);
      case 5: notifier.setMentoring(value);
    }

    if (_step < _questions.length - 1) {
      setState(() { _step++; _selected = null; _multiSelected.clear(); });
    } else {
      notifier.complete();
      context.go('/team/hire/results');
    }
  }

  void _submitMulti() {
    ref.read(onboardingProvider.notifier).setSimTitles(_multiSelected.toList());
    setState(() { _step++; _selected = null; _multiSelected.clear(); });
  }

  @override
  Widget build(BuildContext context) {
    final q = _questions[_step];
    final progress = (_step + 1) / _questions.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      if (_step > 0) {
                        setState(() { _step--; _selected = null; _multiSelected.clear(); });
                      } else {
                        context.pop();
                      }
                    },
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation(AppColors.cyan),
                      minHeight: 3,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_step + 1}/${_questions.length}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textDim),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              const SectionLabel('QUESTION'),
              const SizedBox(height: 12),
              Text(
                q.text,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 28),
              Expanded(
                child: ListView.separated(
                  itemCount: q.options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final opt = q.options[i];
                    final isSelected = q.isMultiSelect
                        ? _multiSelected.contains(opt)
                        : _selected == opt;

                    return GestureDetector(
                      onTap: () {
                        if (q.isMultiSelect) {
                          setState(() {
                            if (_multiSelected.contains(opt)) {
                              _multiSelected.remove(opt);
                            } else {
                              _multiSelected.add(opt);
                            }
                          });
                        } else {
                          _selectAndNext(opt);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.cyan.withValues(alpha: 0.1) : AppColors.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppColors.cyan : AppColors.cardBorder,
                            width: isSelected ? 1.5 : 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                opt,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                  color: isSelected ? AppColors.cyan : AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check_circle, color: AppColors.cyan, size: 22),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (q.isMultiSelect && _multiSelected.isNotEmpty) ...[
                const SizedBox(height: 16),
                PodiumButton(
                  label: 'Continue',
                  expanded: true,
                  onPressed: _submitMulti,
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _Question {
  final String text;
  final List<String> options;
  final bool isMultiSelect;
  const _Question(this.text, this.options, this.isMultiSelect);
}
