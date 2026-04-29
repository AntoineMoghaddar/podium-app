import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_provider.dart';

class SystemReadyScreen extends ConsumerStatefulWidget {
  const SystemReadyScreen({super.key});

  @override
  ConsumerState<SystemReadyScreen> createState() => _SystemReadyScreenState();
}

class _SystemReadyScreenState extends ConsumerState<SystemReadyScreen> {
  final _nameController = TextEditingController();
  final _teamController = TextEditingController();
  final _countryController = TextEditingController();
  String _selectedCar = 'Ferrari 296 GT3';
  String _selectedTrack = 'Monza';
  String _selectedLevel = 'Intermediate';
  bool _loading = false;

  static const _cars = [
    'Ferrari 296 GT3',
    'Porsche 911 GT3 R',
    'Mercedes-AMG GT3',
    'BMW M4 GT3',
    'Audi R8 LMS GT3',
    'Lamborghini Huracan GT3',
    'McLaren 720S GT3',
    'Aston Martin V8 Vantage GT3',
  ];

  static const _tracks = [
    'Monza', 'Spa-Francorchamps', 'Silverstone', 'Nurburgring',
    'Imola', 'Suzuka', 'Brands Hatch', 'Donington Park',
    'Paul Ricard', 'Misano', 'Zandvoort', 'Barcelona',
    'Laguna Seca', 'Mount Panorama', 'Kyalami', 'Hungaroring',
  ];

  static const _levels = ['Beginner', 'Intermediate', 'Advanced', 'Pro'];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider);
    if (user != null) {
      _nameController.text = user.driverName;
      _teamController.text = user.teamName;
      _countryController.text = user.country;
      if (_cars.contains(user.preferredCar)) _selectedCar = user.preferredCar;
      if (_tracks.contains(user.preferredTrack)) _selectedTrack = user.preferredTrack;
      if (_levels.contains(user.driverLevel)) _selectedLevel = user.driverLevel;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _teamController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _loading = true);

    try {
      final user = ref.read(authProvider)!;
      await ref.read(authProvider.notifier).updateProfile(
        user.copyWith(
          driverName: name,
          teamName: _teamController.text.trim(),
          country: _countryController.text.trim(),
          preferredCar: _selectedCar,
          preferredTrack: _selectedTrack,
          driverLevel: _selectedLevel,
        ),
      );
      if (!mounted) return;
      context.go('/home');
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textDim, fontSize: 14),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.textDim.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: AppColors.cyan),
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),
              const Center(
                child: Text(
                  'Set Up Profile',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Tell us about yourself',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 40),

              // Driver name
              TextField(
                controller: _nameController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: _inputDecoration('Driver Name *'),
              ),
              const SizedBox(height: 16),

              // Team name
              TextField(
                controller: _teamController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: _inputDecoration('Team Name'),
              ),
              const SizedBox(height: 16),

              // Country
              TextField(
                controller: _countryController,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: _inputDecoration('Country'),
              ),
              const SizedBox(height: 16),

              // Preferred car
              _dropdown('Preferred Car', _selectedCar, _cars, (v) {
                setState(() => _selectedCar = v!);
              }),
              const SizedBox(height: 16),

              // Preferred track
              _dropdown('Preferred Track', _selectedTrack, _tracks, (v) {
                setState(() => _selectedTrack = v!);
              }),
              const SizedBox(height: 16),

              // Driver level
              _dropdown('Driver Level', _selectedLevel, _levels, (v) {
                setState(() => _selectedLevel = v!);
              }),
              const SizedBox(height: 32),

              _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.cyan))
                  : PodiumButton(
                      label: "Let's go!",
                      expanded: true,
                      color: AppColors.green,
                      textColor: AppColors.background,
                      onPressed: _nameController.text.trim().isNotEmpty ? _saveProfile : null,
                    ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dropdown(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      dropdownColor: AppColors.surface,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
      decoration: _inputDecoration(label),
      items: items.map((item) => DropdownMenuItem(
        value: item,
        child: Text(item),
      )).toList(),
    );
  }
}
