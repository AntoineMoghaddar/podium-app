import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/settings_provider.dart';
import '../../data/repositories/acc_connection_provider.dart';
import '../../data/services/acc_websocket_service.dart';

class SystemSettingsScreen extends ConsumerStatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  ConsumerState<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends ConsumerState<SystemSettingsScreen> {
  late TextEditingController _hostController;
  late TextEditingController _portController;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: ref.read(accHostProvider));
    _portController = TextEditingController(text: ref.read(accPortProvider).toString());
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    super.dispose();
  }

  void _connectToAcc() {
    final host = _hostController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 8765;

    ref.read(accHostProvider.notifier).state = host;
    ref.read(accPortProvider.notifier).state = port;

    // If the page is on https, the WebSocket must be wss to avoid
    // mixed-content blocks. 8766 is the bridge's default WSS port.
    final secure = Uri.base.scheme == 'https';

    final service = ref.read(accWebSocketServiceProvider);
    service.connect(host, port, secure: secure);
  }

  void _disconnectFromAcc() {
    ref.read(accWebSocketServiceProvider).disconnect();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final accState = ref.watch(accConnectionStateProvider);
    final connectionState = accState.valueOrNull ?? AccConnectionState.disconnected;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('SYSTEM'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── ACC Connection ────────────────────
            const SectionLabel('ACC CONNECTION'),
            const SizedBox(height: 12),
            PodiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                          color: _connectionColor(connectionState),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _connectionLabel(connectionState),
                        style: TextStyle(
                          fontSize: 13,
                          color: _connectionColor(connectionState),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _hostController,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Bridge Host',
                      labelStyle: const TextStyle(color: AppColors.textDim, fontSize: 12),
                      hintText: 'localhost',
                      hintStyle: const TextStyle(color: AppColors.textDim),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: AppColors.textDim.withValues(alpha: 0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: AppColors.cyan),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _portController,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Bridge Port',
                      labelStyle: const TextStyle(color: AppColors.textDim, fontSize: 12),
                      hintText: '8765',
                      hintStyle: const TextStyle(color: AppColors.textDim),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: AppColors.textDim.withValues(alpha: 0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: AppColors.cyan),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: connectionState == AccConnectionState.connected
                            ? OutlinedButton(
                                onPressed: _disconnectFromAcc,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.red,
                                  side: const BorderSide(color: AppColors.red),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                ),
                                child: const Text('Disconnect', style: TextStyle(fontSize: 13)),
                              )
                            : OutlinedButton(
                                onPressed: connectionState == AccConnectionState.connecting ? null : _connectToAcc,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.cyan,
                                  side: const BorderSide(color: AppColors.cyan),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                ),
                                child: Text(
                                  connectionState == AccConnectionState.connecting ? 'Connecting...' : 'Connect',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Run the Pod1um Bridge on the PC running ACC, then connect here.',
                style: TextStyle(fontSize: 11, color: AppColors.textDim),
              ),
            ),
            const SizedBox(height: 24),

            // ─── AI Notifications ──────────────────
            const SectionLabel('AI NOTIFICATIONS'),
            const SizedBox(height: 12),
            _toggle(
              'AI notification beep before speaking',
              settings.aiBeepBefore,
              () => ref.read(settingsProvider.notifier).toggleAiBeepBefore(),
            ),
            const SizedBox(height: 8),
            _toggle(
              'AI notification beep after speaking',
              settings.aiBeepAfter,
              () => ref.read(settingsProvider.notifier).toggleAiBeepAfter(),
            ),
            const SizedBox(height: 28),

            // ─── App Version ───────────────────────
            const SectionLabel('APP VERSION'),
            const SizedBox(height: 12),
            PodiumCard(
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Current Version', style: TextStyle(fontSize: 12, color: AppColors.textDim)),
                        SizedBox(height: 4),
                        Text(AppConstants.version, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cyan,
                      side: const BorderSide(color: AppColors.cyan),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: const Text('Check Update', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Color _connectionColor(AccConnectionState state) {
    switch (state) {
      case AccConnectionState.connected:
        return AppColors.green;
      case AccConnectionState.connecting:
        return Colors.orange;
      case AccConnectionState.error:
        return AppColors.red;
      case AccConnectionState.disconnected:
        return AppColors.textDim;
    }
  }

  String _connectionLabel(AccConnectionState state) {
    switch (state) {
      case AccConnectionState.connected:
        return 'Connected to ACC Bridge';
      case AccConnectionState.connecting:
        return 'Connecting...';
      case AccConnectionState.error:
        return 'Connection failed — retrying';
      case AccConnectionState.disconnected:
        return 'Not connected';
    }
  }

  Widget _toggle(String label, bool value, VoidCallback onToggle) {
    return PodiumCard(
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
          ),
          Switch(
            value: value,
            onChanged: (_) => onToggle(),
            activeColor: AppColors.cyan,
          ),
        ],
      ),
    );
  }
}
