import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/race_provider.dart';
import '../../data/repositories/acc_connection_provider.dart';
import '../../data/repositories/live_race_provider.dart';

class LiveRaceScreen extends ConsumerStatefulWidget {
  const LiveRaceScreen({super.key});

  @override
  ConsumerState<LiveRaceScreen> createState() => _LiveRaceScreenState();
}

class _LiveRaceScreenState extends ConsumerState<LiveRaceScreen> {
  // Demo mode state
  int _demoSeconds = 0;
  int _demoLap = 1;
  int _demoPosition = 4;
  Timer? _demoTimer;

  @override
  void initState() {
    super.initState();
    // Start demo timer — will be ignored if ACC is connected
    _demoTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isAccConnected) {
        setState(() {
          _demoSeconds++;
          if (_demoSeconds % 12 == 0) {
            _demoLap++;
            if (_demoPosition > 1 && _demoSeconds % 24 == 0) _demoPosition--;
          }
          if (_demoLap > 18) {
            _demoTimer?.cancel();
          }
        });
      }
    });
  }

  bool get _isAccConnected => ref.read(isAccConnectedProvider);

  @override
  void dispose() {
    _demoTimer?.cancel();
    super.dispose();
  }

  String _formatDemoTime() {
    final m = _demoSeconds ~/ 60;
    final s = _demoSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final track = ref.watch(selectedTrackProvider);
    final isConnected = ref.watch(isAccConnectedProvider);
    final liveState = ref.watch(liveRaceStateProvider);
    final coaching = ref.watch(liveCoachingMessagesProvider);
    final simSource = ref.watch(activeSimSourceProvider);

    // Determine display values based on mode
    final bool useLive = isConnected && liveState.isActive;

    final String displayPosition = useLive ? 'P${liveState.position}' : 'P$_demoPosition';
    final String displayTime = useLive ? liveState.currentLapFormatted : _formatDemoTime();
    final String displayLap = useLive
        ? 'Lap ${liveState.lapCount}'
        : 'Lap $_demoLap / 18';
    final String displayTrack = useLive
        ? liveState.trackName
        : (track?.name ?? 'Race');

    final String previousLap = useLive ? liveState.lastLapFormatted : '1:49.012';
    final String fastestLap = useLive ? liveState.bestLapFormatted : '1:47.891';

    final String gapBehind = useLive
        ? (liveState.gapBehind != null ? '+${liveState.gapBehind!.toStringAsFixed(3)}' : '--')
        : '+1.234';
    final String gapAhead = useLive
        ? (liveState.gapAhead != null ? '-${liveState.gapAhead!.abs().toStringAsFixed(3)}' : '--')
        : '-0.567';

    final bool isFinished = useLive
        ? (liveState.phase == 'SessionOver' || liveState.phase == 'PostSession')
        : _demoLap > 18;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  // Top bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () {
                          _demoTimer?.cancel();
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
                      ),
                      Column(
                        children: [
                          Text(
                            displayTrack,
                            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                          ),
                          if (!isConnected)
                            const Text(
                              'DEMO MODE',
                              style: TextStyle(fontSize: 10, color: AppColors.textDim),
                            ),
                          if (isConnected && useLive)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6, height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.green,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${simSource == 'lmu' ? 'LMU' : 'ACC'} — ${liveState.sessionType.toUpperCase()}',
                                  style: const TextStyle(fontSize: 10, color: AppColors.green),
                                ),
                              ],
                            ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          VoiceOrb(size: 40),
                          SizedBox(width: 8),
                          VoiceChatButton(size: 40),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                  const SectionLabel('LIVE RACE'),
                  const SizedBox(height: 24),
                  // Position
                  Text(
                    displayPosition,
                    style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w800,
                      color: AppColors.cyan,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Race timer / current lap time
                  Text(
                    displayTime,
                    style: const TextStyle(
                      fontSize: 72,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: 4,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        displayLap,
                        style: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
                      ),
                      if (useLive) ...[
                        const SizedBox(width: 16),
                        Text(
                          '${liveState.speedKmh.toInt()} km/h',
                          style: const TextStyle(fontSize: 16, color: AppColors.textDim),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Live telemetry gauges (throttle / brake / gear / RPM).
                  // Renders only when ACC shared memory is producing data.
                  const TelemetryGauges(),
                  const SizedBox(height: 8),
                  const VoiceChatBanner(),
                  const Spacer(flex: 1),
                  // Stat cards
                  Row(
                    children: [
                      Expanded(
                        child: PodiumCard(
                          child: Column(
                            children: [
                              const Text('Previous lap', style: TextStyle(fontSize: 11, color: AppColors.textDim)),
                              const SizedBox(height: 6),
                              Text(previousLap, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PodiumCard(
                          borderColor: AppColors.cyan.withValues(alpha: 0.3),
                          child: Column(
                            children: [
                              const Text('Fastest lap', style: TextStyle(fontSize: 11, color: AppColors.cyan)),
                              const SizedBox(height: 6),
                              Text(fastestLap, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.cyan)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Gap cards
                  Row(
                    children: [
                      Expanded(
                        child: PodiumCard(
                          child: Column(
                            children: [
                              const Text('Car behind', style: TextStyle(fontSize: 11, color: AppColors.textDim)),
                              const SizedBox(height: 6),
                              Text(gapBehind, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.green)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PodiumCard(
                          child: Column(
                            children: [
                              const Text('Car in front', style: TextStyle(fontSize: 11, color: AppColors.textDim)),
                              const SizedBox(height: 6),
                              Text(gapAhead, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.red)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(flex: 1),
                  if (isFinished)
                    PodiumButton(
                      label: 'View Results',
                      expanded: true,
                      onPressed: () => context.go('/race/performance'),
                    ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
            // Coaching banners overlay
            if (coaching.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: isFinished ? 100 : 40,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: coaching.reversed.take(2).map((msg) {
                    return CoachingBanner(
                      key: ValueKey(msg.id),
                      message: msg,
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
