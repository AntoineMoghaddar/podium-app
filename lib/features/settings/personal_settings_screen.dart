import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_provider.dart';

class PersonalSettingsScreen extends ConsumerStatefulWidget {
  const PersonalSettingsScreen({super.key});

  @override
  ConsumerState<PersonalSettingsScreen> createState() => _PersonalSettingsScreenState();
}

class _PersonalSettingsScreenState extends ConsumerState<PersonalSettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _teamController;
  late TextEditingController _countryController;
  late String _selectedCar;
  late String _selectedTrack;
  late String _selectedLevel;
  bool _saving = false;
  bool _hasChanges = false;

  static const _cars = [
    'Ferrari 296 GT3', 'Porsche 911 GT3 R', 'Mercedes-AMG GT3', 'BMW M4 GT3',
    'Audi R8 LMS GT3', 'Lamborghini Huracan GT3', 'McLaren 720S GT3', 'Aston Martin V8 Vantage GT3',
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
    _nameController = TextEditingController(text: user?.driverName ?? '');
    _teamController = TextEditingController(text: user?.teamName ?? '');
    _countryController = TextEditingController(text: user?.country ?? '');
    _selectedCar = _cars.contains(user?.preferredCar) ? user!.preferredCar : _cars.first;
    _selectedTrack = _tracks.contains(user?.preferredTrack) ? user!.preferredTrack : _tracks.first;
    _selectedLevel = _levels.contains(user?.driverLevel) ? user!.driverLevel : 'Intermediate';

    _nameController.addListener(_checkChanges);
    _teamController.addListener(_checkChanges);
    _countryController.addListener(_checkChanges);
  }

  void _checkChanges() {
    final user = ref.read(authProvider);
    if (user == null) return;
    setState(() {
      _hasChanges = _nameController.text.trim() != user.driverName ||
          _teamController.text.trim() != user.teamName ||
          _countryController.text.trim() != user.country ||
          _selectedCar != user.preferredCar ||
          _selectedTrack != user.preferredTrack ||
          _selectedLevel != user.driverLevel;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _teamController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final user = ref.read(authProvider)!;
      await ref.read(authProvider.notifier).updateProfile(
        user.copyWith(
          driverName: _nameController.text.trim(),
          teamName: _teamController.text.trim(),
          country: _countryController.text.trim(),
          preferredCar: _selectedCar,
          preferredTrack: _selectedTrack,
          driverLevel: _selectedLevel,
        ),
      );
      setState(() { _saving = false; _hasChanges = false; });
    } catch (_) {
      setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await ref.read(authProvider.notifier).signOut();
    if (!mounted) return;
    context.go('/welcome');
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textDim, fontSize: 12),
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
    final user = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('PERSONAL'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Email (read-only)
            if (user?.email.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: PodiumCard(
                  child: Row(
                    children: [
                      const Icon(Icons.email_outlined, color: AppColors.textDim, size: 18),
                      const SizedBox(width: 12),
                      Text(user!.email, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ),

            const SectionLabel('PERSONAL INFORMATION'),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: _inputDecoration('Driver Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _teamController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: _inputDecoration('Team Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _countryController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: _inputDecoration('Country'),
            ),
            const SizedBox(height: 24),

            const SectionLabel('RACE PREFERENCES'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedCar,
              onChanged: (v) { setState(() => _selectedCar = v!); _checkChanges(); },
              dropdownColor: AppColors.surface,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              decoration: _inputDecoration('Preferred Car'),
              items: _cars.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedTrack,
              onChanged: (v) { setState(() => _selectedTrack = v!); _checkChanges(); },
              dropdownColor: AppColors.surface,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              decoration: _inputDecoration('Preferred Track'),
              items: _tracks.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedLevel,
              onChanged: (v) { setState(() => _selectedLevel = v!); _checkChanges(); },
              dropdownColor: AppColors.surface,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
              decoration: _inputDecoration('Driver Level'),
              items: _levels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
            ),
            const SizedBox(height: 24),

            // Save button
            if (_hasChanges)
              _saving
                  ? const Center(child: CircularProgressIndicator(color: AppColors.cyan))
                  : PodiumButton(
                      label: 'Save Changes',
                      expanded: true,
                      onPressed: _save,
                    ),
            if (_hasChanges) const SizedBox(height: 16),

            // Navigation to other settings
            PodiumOutlinedButton(
              label: 'System Settings',
              expanded: true,
              onPressed: () => context.push('/settings/system'),
            ),
            const SizedBox(height: 12),
            PodiumOutlinedButton(
              label: 'Subscription',
              expanded: true,
              onPressed: () => context.push('/settings/subscription'),
            ),
            const SizedBox(height: 32),

            // Sign out
            Center(
              child: TextButton(
                onPressed: _signOut,
                child: const Text(
                  'Sign Out',
                  style: TextStyle(color: AppColors.red, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
