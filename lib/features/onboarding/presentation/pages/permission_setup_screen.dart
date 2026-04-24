import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/services/permission_service.dart';
import 'success_onboarding_screen.dart';

class PermissionSetupScreen extends StatefulWidget {
  const PermissionSetupScreen({super.key});

  @override
  State<PermissionSetupScreen> createState() => _PermissionSetupScreenState();
}

class _PermissionSetupScreenState extends State<PermissionSetupScreen> {
  final PageController _pageController = PageController();
  final PermissionService _permissionService = PermissionService();
  int _currentPage = 0;

  final List<PermissionStep> _steps = [
    PermissionStep(
      title: 'Activity Tracking',
      description: 'We need this to detect your steps accurately using hardware sensors.',
      icon: Icons.directions_walk_rounded,
      color: Colors.blue,
    ),
    PermissionStep(
      title: 'Live Progress',
      description: 'Receive real-time notifications about your step goals and progress.',
      icon: Icons.notifications_active_outlined,
      color: Colors.purple,
    ),
    PermissionStep(
      title: 'Background Stability',
      description: 'Disable battery optimization to ensure tracking continues when your phone is locked.',
      icon: Icons.battery_saver_rounded,
      color: Colors.green,
    ),
    PermissionStep(
      title: 'Auto-Start Support',
      description: 'On some devices, you must manually allow the app to start automatically after a reboot.',
      icon: Icons.power_settings_new_rounded,
      color: Colors.orange,
      isOemSpecific: true,
    ),
  ];

  Future<void> _handlePermission() async {
    bool granted = false;
    
    switch (_currentPage) {
      case 0:
        granted = await _permissionService.requestActivityRecognition();
        break;
      case 1:
        granted = await _permissionService.requestNotificationPermission();
        break;
      case 2:
        granted = await _permissionService.requestBatteryOptimization();
        break;
      case 3:
        await _permissionService.openAutoStartSettings();
        granted = true; // We assume they checked it
        break;
    }

    if (granted) {
      if (_currentPage < _steps.length - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      } else {
        await _permissionService.setOnboardingComplete();
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const SuccessOnboardingScreen()),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission is required for tracking to work properly.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 40),
            _buildProgressIndicator(),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemCount: _steps.length,
                itemBuilder: (context, index) {
                  final step = _steps[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: step.color.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(step.icon, size: 80, color: step.color),
                        ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
                        const SizedBox(height: 40),
                        Text(
                          step.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),
                        const SizedBox(height: 20),
                        Text(
                          step.description,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(40),
              child: ElevatedButton(
                onPressed: _handlePermission,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _steps[_currentPage].color,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  _currentPage == 3 ? 'OPEN SETTINGS' : 'ALLOW ACCESS',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ).animate().fadeIn(delay: 600.ms),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_steps.length, (index) {
        return Container(
          width: 60,
          height: 4,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: index <= _currentPage
                ? _steps[_currentPage].color
                : Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}

class PermissionStep {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final bool isOemSpecific;

  PermissionStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    this.isOemSpecific = false,
  });
}
