import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/crew_provider.dart';

class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = ref.watch(crewSlotsProvider);
    final hasAny = slots.any((s) => s.isFilled);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('YOUR TEAM'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('CREW ROSTER'),
            const SizedBox(height: 8),
            Text(
              hasAny
                  ? 'Your team is coming together.'
                  : 'Build your team to get started.',
              style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),

            ...slots.map((slot) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: slot.isFilled
                  ? _FilledSlotCard(slot: slot, ref: ref)
                  : _EmptySlotCard(slot: slot, onTap: () => context.push('/team/hire/intro')),
            )),

            const SizedBox(height: 20),
            if (!hasAny)
              PodiumButton(
                label: "Let's build my Team",
                expanded: true,
                onPressed: () => context.push('/team/hire/intro'),
              ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _FilledSlotCard extends StatelessWidget {
  final CrewSlot slot;
  final WidgetRef ref;

  const _FilledSlotCard({required this.slot, required this.ref});

  @override
  Widget build(BuildContext context) {
    final m = slot.member!;
    return PodiumCard(
      borderColor: AppColors.cyan.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cyan.withValues(alpha: 0.12),
                ),
                child: Center(child: Text(m.name[0], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.cyan))),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    Text(m.role, style: const TextStyle(fontSize: 12, color: AppColors.cyan)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _info('Country', m.country),
              _info('Type', m.personalityType),
            ],
          ),
          if (m.employmentStart != null) ...[
            const SizedBox(height: 8),
            Text(
              'Employed since ${DateFormat('MMM d, yyyy').format(m.employmentStart!)}',
              style: const TextStyle(fontSize: 11, color: AppColors.textDim),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => ref.read(hiredCrewProvider.notifier).fire(m.id),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.red,
                side: const BorderSide(color: AppColors.red),
                shape: const StadiumBorder(),
              ),
              child: const Text('End contract', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textDim)),
          Text(value, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _EmptySlotCard extends StatelessWidget {
  final CrewSlot slot;
  final VoidCallback onTap;

  const _EmptySlotCard({required this.slot, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return PodiumCard(
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceLight,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(Icons.person_add_outlined, color: AppColors.textDim, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(slot.role, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const Text('Open position', style: TextStyle(fontSize: 12, color: AppColors.textDim)),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.cyan,
              side: const BorderSide(color: AppColors.cyan),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text('Fill', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
