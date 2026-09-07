import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../data/repositories/acc_connection_provider.dart';
import '../../data/repositories/coaching_provider.dart';
import '../../data/repositories/live_race_provider.dart';
import '../../data/services/acc_websocket_service.dart';

// Wraps the entire app and overlays a "live session detected" banner whenever
// the bridge is connected AND a sim is sending realtime updates. Tap → live
// race screen. Hidden on auth/splash routes and on the live race screen itself.
class LiveRaceBannerOverlay extends ConsumerStatefulWidget {
  final Widget child;
  const LiveRaceBannerOverlay({required this.child, super.key});

  @override
  ConsumerState<LiveRaceBannerOverlay> createState() => _LiveRaceBannerOverlayState();
}

class _LiveRaceBannerOverlayState extends ConsumerState<LiveRaceBannerOverlay> {
  late final GoRouter _router;
  String _location = '';

  static const _hiddenRoutePrefixes = [
    '/splash',
    '/welcome',
    '/sign-in',
    '/sign-up',
    '/system-login',
    '/profile-setup',
    '/system-ready',
    '/race/live',
  ];

  @override
  void initState() {
    super.initState();
    _router = ref.read(routerProvider);
    _router.routerDelegate.addListener(_onRouteChange);
    _onRouteChange();
    // Make sure the coaching engine is instantiated at app start so it
    // listens to telemetry from anywhere in the app.
    ref.read(coachingEngineProvider);
  }

  void _onRouteChange() {
    if (!mounted) return;
    final newLoc = _router.routerDelegate.currentConfiguration.uri.path;
    if (newLoc != _location) {
      setState(() => _location = newLoc);
    }
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRouteChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hidden = _hiddenRoutePrefixes.any(_location.startsWith);
    final liveRace = ref.watch(liveRaceStateProvider);
    final wsState = ref.watch(accConnectionStateProvider).valueOrNull;
    final source = ref.watch(activeSimSourceProvider);

    final shouldShow = !hidden &&
        wsState == AccConnectionState.connected &&
        liveRace.isActive;

    return Stack(
      children: [
        widget.child,
        if (shouldShow)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: _LiveBanner(
              trackName: liveRace.trackName,
              sessionType: liveRace.sessionType,
              source: source,
              onTap: () => _router.go('/race/live'),
            ),
          ),
      ],
    );
  }
}

class _LiveBanner extends StatefulWidget {
  final String trackName;
  final String sessionType;
  final String? source;
  final VoidCallback onTap;

  const _LiveBanner({
    required this.trackName,
    required this.sessionType,
    required this.source,
    required this.onTap,
  });

  @override
  State<_LiveBanner> createState() => _LiveBannerState();
}

class _LiveBannerState extends State<_LiveBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final simLabel = widget.source == 'lmu' ? 'LMU' : 'ACC';
    final trackText = widget.trackName.isNotEmpty ? widget.trackName : 'Live session';
    final subtitle = widget.sessionType.isNotEmpty
        ? '$simLabel · ${widget.sessionType} · Tap to view'
        : '$simLabel · Tap to view';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5), width: 1),
            boxShadow: [
              BoxShadow(
                color: AppColors.cyan.withValues(alpha: 0.25),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            children: [
              FadeTransition(
                opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_pulse),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      trackText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: AppColors.cyan),
            ],
          ),
        ),
      ),
    );
  }
}
