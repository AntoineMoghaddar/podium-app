import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../data/repositories/coaching_provider.dart';
import '../../data/services/voice_chat_orchestrator.dart';

/// Inline diagnostic banner that shows what voice chat is hearing/saying
/// and any errors. Helps debug speech recognition issues without DevTools.
/// Renders nothing when voice chat is idle.
class VoiceChatBanner extends ConsumerWidget {
  const VoiceChatBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(voiceChatStateProvider);
    final transcript = ref.watch(voiceChatTranscriptProvider);

    if (state == VoiceChatState.idle && transcript.userSaid == null && transcript.error == null) {
      return const SizedBox.shrink();
    }

    final lines = <_BannerLine>[];

    switch (state) {
      case VoiceChatState.wake:
        lines.add(_BannerLine(label: 'Voice chat', value: 'Say "podium…"', color: AppColors.cyan));
        break;
      case VoiceChatState.capture:
        lines.add(_BannerLine(label: 'Listening', value: 'Speak your question', color: AppColors.green));
        break;
      case VoiceChatState.thinking:
        lines.add(_BannerLine(label: 'Coach', value: 'Thinking…', color: AppColors.yellow));
        break;
      case VoiceChatState.speaking:
        lines.add(_BannerLine(label: 'Coach', value: 'Replying…', color: AppColors.cyan));
        break;
      case VoiceChatState.error:
        lines.add(_BannerLine(label: 'Voice chat', value: 'Error', color: AppColors.red));
        break;
      case VoiceChatState.idle:
        break;
    }

    if (transcript.userSaid != null && transcript.userSaid!.isNotEmpty) {
      lines.add(_BannerLine(label: 'You', value: transcript.userSaid!, color: AppColors.textPrimary));
    }
    if (transcript.coachReply != null && transcript.coachReply!.isNotEmpty) {
      lines.add(_BannerLine(label: 'Coach', value: transcript.coachReply!, color: AppColors.cyan));
    }
    if (transcript.error != null && transcript.error!.isNotEmpty) {
      lines.add(_BannerLine(label: 'Error', value: transcript.error!, color: AppColors.red));
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: lines.map((l) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 56,
                child: Text(
                  l.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    color: l.color,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  l.value,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

class _BannerLine {
  final String label;
  final String value;
  final Color color;
  const _BannerLine({required this.label, required this.value, required this.color});
}
