import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/mail_provider.dart';

class MailInboxScreen extends ConsumerWidget {
  const MailInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mails = ref.watch(mailProvider);
    final unread = ref.watch(unreadCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('MAIL'),
            if (unread > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$unread', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ],
          ],
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: mails.length,
        separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
        itemBuilder: (context, i) {
          final m = mails[i];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            onTap: () {
              ref.read(mailProvider.notifier).markRead(m.id);
              context.push('/mail/${m.id}');
            },
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: m.isApplicantMail ? AppColors.cyan.withValues(alpha: 0.12) : AppColors.surfaceLight,
              ),
              child: Center(
                child: Text(
                  m.from[0],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: m.isApplicantMail ? AppColors.cyan : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            title: Text(
              m.from,
              style: TextStyle(
                fontSize: 14,
                fontWeight: m.isRead ? FontWeight.w400 : FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: Text(
              m.subject,
              style: TextStyle(
                fontSize: 12,
                color: m.isRead ? AppColors.textDim : AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  DateFormat('HH:mm').format(m.date),
                  style: const TextStyle(fontSize: 10, color: AppColors.textDim),
                ),
                if (!m.isRead) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(color: AppColors.cyan, shape: BoxShape.circle),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
