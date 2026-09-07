import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/mail_provider.dart';

final _homePageProvider = StateProvider<int>((ref) => 0);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageIndex = ref.watch(_homePageProvider);
    final unread = ref.watch(unreadCountProvider);
    final pageCtrl = PageController(initialPage: pageIndex);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Swipeable pages
          PageView(
            controller: pageCtrl,
            onPageChanged: (i) => ref.read(_homePageProvider.notifier).state = i,
            children: [
              _HomePage(
                gradientColor: AppColors.cyan,
                icon: Icons.flag_rounded,
                title: 'RACE',
                subtitle: 'Hit the track',
                buttons: [
                  _HomeButton('HQ', AppColors.hqYellow, Icons.business_rounded, () => context.push('/hq')),
                  _HomeButton('Race', AppColors.cyan, Icons.flag_rounded, () => context.push('/race/tracks')),
                  _HomeButton('Practice', AppColors.practiceRed, Icons.sports_motorsports, () => context.push('/race/tracks')),
                ],
              ),
              _HomePage(
                gradientColor: AppColors.practiceRed,
                icon: Icons.show_chart_rounded,
                title: 'TELEMETRY',
                subtitle: 'Analyze your data',
                buttons: [
                  _HomeButton('Practice', AppColors.practiceRed, Icons.sports_motorsports, () => context.push('/race/tracks')),
                  _HomeButton('Telemetry', AppColors.cyan, Icons.show_chart_rounded, () => context.push('/telemetry/sessions')),
                  _HomeButton('Set up car', AppColors.textSecondary, Icons.build_rounded, null),
                ],
              ),
              _HomePage(
                gradientColor: AppColors.hqYellow,
                icon: Icons.business_rounded,
                title: 'HEADQUARTERS',
                subtitle: 'Manage your team',
                buttons: [
                  _HomeButton('HQ', AppColors.hqYellow, Icons.business_rounded, () => context.push('/hq')),
                  _HomeButton('Achievements', AppColors.cyan, Icons.emoji_events, () => context.push('/achievements')),
                  _HomeButton('Settings', AppColors.textSecondary, Icons.settings, () => context.push('/settings/personal')),
                ],
              ),
            ],
          ),

          // Top bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    VoiceOrb(size: 44),
                    SizedBox(width: 12),
                    VoiceChatButton(size: 44),
                  ],
                ),
                // Mail icon with badge
                GestureDetector(
                  onTap: () => context.push('/mail'),
                  child: Stack(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface.withValues(alpha: 0.8),
                          border: Border.all(color: AppColors.border, width: 0.5),
                        ),
                        child: const Icon(Icons.mail_outline, color: AppColors.textPrimary, size: 22),
                      ),
                      if (unread > 0)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              color: AppColors.red,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '$unread',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Page dots
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 0,
            right: 0,
            child: PageDots(count: 3, activeIndex: pageIndex),
          ),
        ],
      ),
    );
  }
}

class _HomePage extends StatelessWidget {
  final Color gradientColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<_HomeButton> buttons;

  const _HomePage({
    required this.gradientColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttons,
  });

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Background gradient
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                gradientColor.withValues(alpha: 0.12),
                AppColors.background,
                AppColors.background,
              ],
              stops: const [0.0, 0.35, 1.0],
            ),
          ),
        ),

        // Character silhouette
        Positioned(
          top: h * 0.08,
          left: 0,
          right: 0,
          child: Icon(
            icon,
            size: h * 0.28,
            color: gradientColor.withValues(alpha: 0.08),
          ),
        ),

        // Content
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const Spacer(flex: 3),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(flex: 1),
                // Action buttons
                ...buttons.map((btn) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: btn.onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: btn.color,
                        foregroundColor: btn.color == AppColors.hqYellow
                            ? AppColors.background
                            : btn.color == AppColors.textSecondary
                                ? AppColors.textPrimary
                                : AppColors.background,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: const StadiumBorder(),
                        disabledBackgroundColor: btn.color.withValues(alpha: 0.3),
                      ),
                      child: Text(
                        btn.label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                )),
                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeButton {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
  const _HomeButton(this.label, this.color, this.icon, this.onTap);
}
