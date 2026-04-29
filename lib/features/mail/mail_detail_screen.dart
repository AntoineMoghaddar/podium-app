import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/mail_provider.dart';
import '../../data/repositories/crew_provider.dart';
import '../../data/mock/demo_data.dart';

class MailDetailScreen extends ConsumerWidget {
  final String messageId;

  const MailDetailScreen({super.key, required this.messageId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mails = ref.watch(mailProvider);
    final mail = mails.where((m) => m.id == messageId).firstOrNull;
    if (mail == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop())),
        body: const Center(child: Text('Message not found')),
      );
    }

    final applicant = mail.applicantId != null
        ? DemoData.crewCandidates.where((c) => c.id == mail.applicantId).firstOrNull
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('MESSAGE'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: mail.isApplicantMail ? AppColors.cyan.withValues(alpha: 0.12) : AppColors.surfaceLight,
                  ),
                  child: Center(
                    child: Text(mail.from[0], style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: mail.isApplicantMail ? AppColors.cyan : AppColors.textSecondary)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(mail.from, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      Text(DateFormat('MMMM d, yyyy HH:mm').format(mail.date), style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(mail.subject, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            Text(mail.body, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.6)),

            // Applicant profile
            if (applicant != null) ...[
              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 16),
              const SectionLabel('APPLICANT PROFILE'),
              const SizedBox(height: 16),
              // Portrait placeholder
              Center(
                child: Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.cyan.withValues(alpha: 0.12),
                    border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3), width: 2),
                  ),
                  child: Center(child: Text(applicant.name[0], style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.cyan))),
                ),
              ),
              const SizedBox(height: 12),
              Center(child: Text(applicant.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
              const SizedBox(height: 4),
              Center(child: Text(applicant.role, style: const TextStyle(fontSize: 14, color: AppColors.cyan))),
              const SizedBox(height: 20),
              _profileField('Country', applicant.country),
              _profileField('Voice', applicant.voice),
              _profileField('Personality Type', applicant.personalityType),
              _profileField('Background', applicant.background),
              _profileField('Training', applicant.training),
              _profileField('Sim Titles', applicant.simTitles.join(', ')),
              _profileField('Series Focus', applicant.seriesFocus),
              _profileField('Sessions Supported', '${applicant.sessionsSupported}'),
              _profileField('Strengths', applicant.strengths.join(', ')),
              _profileField('Badge', applicant.badge),
              const SizedBox(height: 28),
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: PodiumButton(
                      label: 'No',
                      color: AppColors.red,
                      textColor: Colors.white,
                      onPressed: () => context.pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PodiumOutlinedButton(
                      label: 'Interested',
                      onPressed: () => context.pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PodiumButton(
                      label: 'Hire',
                      color: AppColors.green,
                      textColor: AppColors.background,
                      onPressed: () {
                        ref.read(hiredCrewProvider.notifier).hire(applicant);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${applicant.name} hired as ${applicant.role}!'),
                            backgroundColor: AppColors.green,
                          ),
                        );
                        context.pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _profileField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDim)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}
