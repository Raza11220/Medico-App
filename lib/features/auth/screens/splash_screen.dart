import 'package:material_ui/material_ui.dart';
import 'package:medico/core/theme/app_colors.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.navy,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/medical-kit-3d.png',
                height: 290,
                excludeFromSemantics: true,
              ),
              const Text(
                'Medico',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 48,
                ),
              ),
              const Text(
                'Care that connects.',
                style: TextStyle(color: Color(0xFFB8EAF0), fontSize: 18),
              ),
              const SizedBox(height: 64),
              const Text(
                'Your care. Your time. Your Medico.',
                style: TextStyle(color: Color(0xFFB8EAF0), fontSize: 14),
              ),
              const SizedBox(height: 32),
              const CircularProgressIndicator(
                color: AppColors.teal,
                semanticsLabel: 'Loading your account',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
