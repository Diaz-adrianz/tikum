import 'package:flutter/widgets.dart';
import 'package:tikum/features/profile/presentation/profile_form_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ProfileFormScreen(isOnboarding: true);
}
