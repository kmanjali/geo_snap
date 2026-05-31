import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Theme
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key});

  Future<void> _onContinue(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_intro_seen', true);

    Navigator.pushReplacementNamed(context, '/permissions');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            /// App Icon
            /*Icon(
              Icons.map,
              size: 100,
              color: AppColors.primary,
            ),*/
            Image.asset(
              "assets/images/logo.png",
              ),
            const SizedBox(height: 20),

            /// Title
            Text(
              'Capture Photos with Live Location',
              textAlign: TextAlign.center,
              style: AppTextStyles.heading,
            ),

            const SizedBox(height: 12),

            /// Subtitle
            Text(
              'Photos will include GPS, date, time and map preview.',
              textAlign: TextAlign.center,
              style: AppTextStyles.subtitle,
            ),

            const SizedBox(height: 40),

            /// Continue Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => _onContinue(context),
                child: const Text(
                  'Continue',
                  style: AppTextStyles.button,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
