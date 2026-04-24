import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/res/app_colors.dart';
import '../../../../core/res/app_constants.dart';
import '../../../../core/providers/fitness_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/widgets/input_control_group.dart';
import '../../../onboarding/presentation/bloc/onboarding_provider.dart';
import '../widgets/profile_components.dart';
import '../../../../core/widgets/premium_refresh_indicator.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<OnboardingProvider>();
    _nameController = TextEditingController(text: provider.userName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final provider = context.read<OnboardingProvider>();
    provider.setUserName(_nameController.text);
    provider.saveProfile();
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Profile updated successfully"), backgroundColor: AppColors.primaryIndigo),
    );
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primaryIndigo),
              title: Text("Take Photo", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7))),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primaryIndigo),
              title: Text("Choose from Gallery", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7))),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      final XFile? image = await picker.pickImage(source: source);
      if (image != null) {
        context.read<OnboardingProvider>().setProfileImage(image.path);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OnboardingProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final fitnessProvider = context.watch<FitnessProvider>();
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: PremiumRefreshIndicator(
          onRefresh: () => fitnessProvider.refreshSteps(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),
                
                // Top Action Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                     Text("Profile", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold)),
                     _isEditing 
                       ? TextButton(onPressed: _saveProfile, child: const Text("Save", style: TextStyle(color: AppColors.primaryIndigo, fontWeight: FontWeight.bold)))
                       : IconButton(
                          icon: Icon(Icons.edit_rounded, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), size: 20),
                          onPressed: () => setState(() => _isEditing = true),
                         ),
                  ],
                ),

                const SizedBox(height: 10),
                
                // Profile Header (Clickable for full screen)
                GestureDetector(
                  onTap: _isEditing ? _pickImage : () => Navigator.of(context).push(PageRouteBuilder(
                    opaque: false,
                    pageBuilder: (_, __, ___) => const _FullScreenProfileView(),
                  )),
                  child: Hero(
                    tag: 'profile_image',
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.primaryIndigo.withOpacity(0.2), width: 4),
                          ),
                          child: CircleAvatar(
                            radius: 54,
                            backgroundColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                            backgroundImage: provider.profileImagePath != null 
                                ? FileImage(File(provider.profileImagePath!)) 
                                : null,
                            child: provider.profileImagePath == null 
                                ? Icon(Icons.person_rounded, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3), size: 48)
                                : null,
                          ),
                        ),
                        if (_isEditing)
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryIndigo,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                          ),
                      ],
                    ),
                  ),
                ).animate().scale(delay: 100.ms, begin: const Offset(0.9, 0.9)).fadeIn(),

                const SizedBox(height: 16),

                if (_isEditing)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: TextField(
                      controller: _nameController,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 24, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        hintText: "Enter Name",
                        hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
                        border: InputBorder.none,
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1))),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primaryIndigo)),
                      ),
                    ),
                  )
                else 
                  Column(
                    children: [
                      Text(
                        provider.userName.isNotEmpty ? provider.userName : "Athlete",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface, 
                          fontSize: 24, 
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ).animate().fadeIn(delay: 200.ms),
                      Text(
                        provider.isPremium ? "Premium Member" : "Fitness Enthusiast",
                        style: TextStyle(color: provider.isPremium ? Colors.amber : Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 13, fontWeight: FontWeight.bold),
                      ).animate().fadeIn(delay: 250.ms),
                    ],
                  ),

                const SizedBox(height: 32),

                // Personal Info Section
                ProfileSection(
                  title: "Personal Info",
                  children: [
                    ProfileItem(
                      label: "Age", 
                      value: "${provider.age} years", 
                      onTap: _isEditing ? () => _showRulerPicker(
                        context: context,
                        title: "Age",
                        value: provider.age.toDouble(),
                        min: 10,
                        max: 100,
                        onChanged: (v) => provider.setAge(v.toInt()),
                      ) : null
                    ),
                    ProfileItem(
                      label: "Height", 
                      value: provider.isMetricHeight ? "${provider.height.toInt()} cm" : _formatImperialHeight(provider.height / AppConstants.inchesToCm), 
                      onTap: _isEditing ? () => _showRulerPicker(
                        context: context,
                        title: "Height",
                        value: provider.isMetricHeight ? provider.height : (provider.height / AppConstants.inchesToCm),
                        min: provider.isMetricHeight ? 100 : 39, 
                        max: provider.isMetricHeight ? 250 : 98,  
                        unit: provider.isMetricHeight ? "cm" : "in",
                        step: 1.0,
                        valueFormatter: (v) => provider.isMetricHeight ? v.toInt().toString() : _formatImperialHeight(v),
                        onChanged: (v) => provider.setHeight(provider.isMetricHeight ? v : (v * AppConstants.inchesToCm)),
                      ) : null
                    ),
                    ProfileItem(
                      label: "Weight", 
                      value: provider.isMetricWeight ? "${provider.weight.toStringAsFixed(1)} kg" : "${(provider.weight * AppConstants.kgToLbs).toStringAsFixed(1)} lbs", 
                      onTap: _isEditing ? () => _showRulerPicker(
                        context: context,
                        title: "Weight",
                        value: provider.isMetricWeight ? provider.weight : (provider.weight * AppConstants.kgToLbs),
                        min: provider.isMetricWeight ? 30 : 66,
                        max: provider.isMetricWeight ? 250 : 550,
                        unit: provider.isMetricWeight ? "kg" : "lbs",
                        step: 0.1,
                        onChanged: (v) => provider.setWeight(provider.isMetricWeight ? v : (v / AppConstants.kgToLbs)),
                      ) : null
                    ),
                    ProfileItem(
                      label: "Activity", 
                      value: provider.activityLevel.isNotEmpty ? provider.activityLevel : "Moderate", 
                      onTap: _isEditing ? () => _showSelectionSheet(
                        context: context,
                        title: "Activity Level",
                        options: AppConstants.activityLevels,
                        currentValue: provider.activityLevel,
                        onSelected: (v) => provider.setActivityLevel(v),
                      ) : null,
                      showDivider: false
                    ),
                  ],
                ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1),

                const SizedBox(height: 24),

                // Diet Section
                ProfileSection(
                  title: "Diet Preference",
                  children: [
                     ProfileItem(
                      label: "Preference", 
                      value: provider.diet.isNotEmpty ? provider.diet : "Non-Veg", 
                      onTap: _isEditing ? () => _showSelectionSheet(
                        context: context,
                        title: "Dietary Choice",
                        options: AppConstants.dietPreferences,
                        currentValue: provider.diet,
                        onSelected: (v) => provider.setDiet(v),
                      ) : null,
                      showDivider: false,
                    ),
                  ],
                ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),

                const SizedBox(height: 24),

                // App Permissions Section (New)
                ProfileSection(
                  title: "App Permissions",
                  children: [
                    PermissionStatusItem(
                      label: "Activity Recognition",
                      isGranted: fitnessProvider.isActivityRecognitionGranted,
                      onTap: () => fitnessProvider.requestActivityRecognitionPermission(),
                    ),
                    PermissionStatusItem(
                      label: "Battery Optimization",
                      isGranted: !fitnessProvider.isBatteryOptimizationEnabled,
                      onTap: () => fitnessProvider.requestDisableBatteryOptimization(),
                    ),
                    PermissionStatusItem(
                      label: "Notification Access",
                      isGranted: fitnessProvider.isNotificationGranted,
                      onTap: () => fitnessProvider.requestNotificationPermission(),
                      showDivider: false,
                    ),
                  ],
                ).animate().fadeIn(delay: 450.ms).slideY(begin: 0.1),

                const SizedBox(height: 24),

                // App Settings Section
                ProfileSection(
                  title: "App Settings",
                  children: [
                     ProfileItem(
                      label: "Step Tracking", 
                      value: fitnessProvider.isStepTrackingEnabled ? "Enabled (Live)" : "Disabled", 
                      onTap: () => fitnessProvider.toggleStepTracking(!fitnessProvider.isStepTrackingEnabled),
                      showDivider: true,
                    ),
                    ProfileItem(
                      label: "Auto-Start", 
                      value: "Manage", 
                      onTap: () {
                        fitnessProvider.openAutoStartSettings();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Opening auto-start settings...")),
                        );
                      },
                      showDivider: true,
                    ),
                    ProfileItem(
                      label: "Theme", 
                      value: themeProvider.themeMode == ThemeMode.system ? "System" : (themeProvider.themeMode == ThemeMode.dark ? "Dark" : "Light"), 
                      onTap: () => _showThemeSheet(context, themeProvider),
                      showDivider: true,
                    ),
                    ProfileItem(
                      label: "Units", 
                      value: provider.isMetricWeight ? "Metric (kg, cm)" : "Imperial (lbs, ft)", 
                      onTap: () => _showUnitSheet(context, provider),
                      showDivider: false,
                    ),
                  ],
                ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),

                const SizedBox(height: 32),

                // Premium Promo
                const PremiumCard().animate().fadeIn(delay: 600.ms).scale(),

                const SizedBox(height: 32),

                // Log Out Action
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      await provider.logout();
                      if (context.mounted) {
                        Navigator.of(context).pushNamedAndRemoveUntil('/onboarding', (route) => false);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 56,
                      width: double.infinity,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
                      ),
                      child: const Text(
                        "Log Out",
                        style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 700.ms),
                
                const SizedBox(height: 120), // Bottom padding
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showRulerPicker({
    required BuildContext context,
    required String title,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    double step = 1.0,
    String unit = '',
    String Function(double)? valueFormatter,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InputControlGroup(
              title: title, 
              value: value, 
              min: min, 
              max: max, 
              onChanged: onChanged,
              unit: unit,
              step: step,
              valueFormatter: valueFormatter,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
              child: const Text("Done"),
            ),
          ],
        ),
      ),
    );
  }

  void _showSelectionSheet({
    required BuildContext context,
    required String title,
    required List<String> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...options.map((opt) {
               final isSelected = opt == currentValue;
               return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(opt, style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(isSelected ? 1.0 : 0.7),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                )),
                trailing: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? AppColors.primaryIndigo : Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  child: isSelected ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryIndigo,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ) : null,
                ),
                onTap: () {
                  onSelected(opt);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showThemeSheet(BuildContext context, ThemeProvider themeProvider) {
    final String current = themeProvider.themeMode == ThemeMode.system ? "System" : (themeProvider.themeMode == ThemeMode.dark ? "Dark" : "Light");
    _showSelectionSheet(
      context: context,
      title: "Select Theme",
      options: ["System", "Light", "Dark"],
      currentValue: current,
      onSelected: (v) {
        if (v == "System") themeProvider.setThemeMode(ThemeMode.system);
        if (v == "Light") themeProvider.setThemeMode(ThemeMode.light);
        if (v == "Dark") themeProvider.setThemeMode(ThemeMode.dark);
      },
    );
  }

  void _showUnitSheet(BuildContext context, OnboardingProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Unit Selection", style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              
              // Height Section
              Text("HEIGHT", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
              _unitOption(
                label: "Centimeters (cm)", 
                isSelected: provider.isMetricHeight, 
                onTap: () {
                  provider.setUnitHeight(true);
                  provider.saveProfile();
                  setSheetState(() {});
                }
              ),
              _unitOption(
                label: "Inches (in)", 
                isSelected: !provider.isMetricHeight, 
                onTap: () {
                  provider.setUnitHeight(false);
                  provider.saveProfile();
                  setSheetState(() {});
                }
              ),
              
              const SizedBox(height: 24),

              // Weight Section
              Text("WEIGHT", style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
              _unitOption(
                label: "Kilograms (kg)", 
                isSelected: provider.isMetricWeight, 
                onTap: () {
                  provider.setUnitWeight(true);
                  provider.saveProfile();
                  setSheetState(() {});
                }
              ),
              _unitOption(
                label: "Pounds (lbs)", 
                isSelected: !provider.isMetricWeight, 
                onTap: () {
                  provider.setUnitWeight(false);
                  provider.saveProfile();
                  setSheetState(() {});
                }
              ),
              
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text("Done"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _unitOption({required String label, required bool isSelected, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                Text(label, style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(isSelected ? 1.0 : 0.7), 
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 15,
                )),
                const Spacer(),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? AppColors.primaryIndigo : theme.colorScheme.onSurface.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  child: isSelected ? Center(
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryIndigo,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, size: 8, color: Colors.white),
                    ),
                  ) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatImperialHeight(double totalInches) {
    if (totalInches <= 0) return "0' 0\"";
    final feet = (totalInches / 12).floor();
    final rem = (totalInches % 12).round();
    return "$feet' $rem\"";
  }
}

// Full Screen Profile Image View (WhatsApp Style)
class _FullScreenProfileView extends StatelessWidget {
  const _FullScreenProfileView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Dismissal Layer
          Positioned.fill(child: GestureDetector(onTap: () => Navigator.pop(context))),
          
          Center(
            child: Hero(
              tag: 'profile_image',
              child: Container(
                width: double.infinity,
                height: MediaQuery.of(context).size.width,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                ),
                child: const Icon(Icons.person_rounded, color: Colors.white24, size: 120),
              ),
            ),
          ),

          // Tools
          Positioned(
            top: 40,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Text("Profile Photo", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.share_rounded, color: Colors.white),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
