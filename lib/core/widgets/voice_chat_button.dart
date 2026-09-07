import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../data/repositories/coaching_provider.dart';
import '../../data/services/voice_chat_orchestrator.dart';

/// Always-on voice chat button.
/// - Tap once to enable wake-word listening (or disable if already on).
/// - Long-press to instantly start talking, skipping wake.
class VoiceChatButton extends ConsumerWidget {
  final double size;
  const VoiceChatButton({super.key, this.size = 56});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(voiceChatStateProvider);
    final notifier = ref.read(voiceChatStateProvider.notifier);

    final enabled = state != VoiceChatState.idle && state != VoiceChatState.error;
    final color = _colorFor(state);
    final icon = _iconFor(state);
    final label = _labelFor(state);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () async {
            if (enabled) {
              await notifier.disable();
            } else {
              await notifier.enable();
            }
          },
          onLongPress: () => notifier.tapToTalk(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.background,
              border: Border.all(color: color, width: 2),
              boxShadow: [
                if (enabled)
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 16,
                    spreadRadius: 1,
                  ),
              ],
            ),
            child: Icon(icon, color: color, size: size * 0.5),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 12,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: label.isEmpty
                ? const SizedBox.shrink()
                : Text(
                    label,
                    key: ValueKey(label),
                    style: TextStyle(
                      fontSize: 9,
                      color: color,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  IconData _iconFor(VoiceChatState s) {
    switch (s) {
      case VoiceChatState.idle:
        return Icons.smart_toy_outlined;
      case VoiceChatState.wake:
        return Icons.hearing_rounded;
      case VoiceChatState.capture:
        return Icons.mic_rounded;
      case VoiceChatState.thinking:
        return Icons.more_horiz_rounded;
      case VoiceChatState.speaking:
        return Icons.graphic_eq_rounded;
      case VoiceChatState.error:
        return Icons.error_outline_rounded;
    }
  }

  Color _colorFor(VoiceChatState s) {
    switch (s) {
      case VoiceChatState.idle:
        return AppColors.textDim;
      case VoiceChatState.wake:
        return AppColors.cyan;
      case VoiceChatState.capture:
        return AppColors.green;
      case VoiceChatState.thinking:
        return AppColors.yellow;
      case VoiceChatState.speaking:
        return AppColors.cyan;
      case VoiceChatState.error:
        return AppColors.red;
    }
  }

  String _labelFor(VoiceChatState s) {
    switch (s) {
      case VoiceChatState.idle:
        return 'TAP TO ENABLE';
      case VoiceChatState.wake:
        return 'SAY "PODIUM"';
      case VoiceChatState.capture:
        return 'LISTENING';
      case VoiceChatState.thinking:
        return 'THINKING';
      case VoiceChatState.speaking:
        return 'SPEAKING';
      case VoiceChatState.error:
        return 'TAP TO RETRY';
    }
  }
}
