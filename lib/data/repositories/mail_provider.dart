import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../mock/demo_data.dart';

final mailProvider = StateNotifierProvider<MailNotifier, List<MailMessage>>((ref) {
  return MailNotifier();
});

final unreadCountProvider = Provider<int>((ref) {
  return ref.watch(mailProvider).where((m) => !m.isRead).length;
});

class MailNotifier extends StateNotifier<List<MailMessage>> {
  MailNotifier() : super(DemoData.mails);

  void markRead(String id) {
    state = state.map((m) => m.id == id ? m.markRead() : m).toList();
  }

  void markAllRead() {
    state = state.map((m) => m.markRead()).toList();
  }
}
