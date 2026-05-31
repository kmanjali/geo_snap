import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../providers/permission_provider.dart';
import '../../services/ad_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../common/terms_screen.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    AdService.loadInterstitial();

    WidgetsBinding.instance.addObserver(this);

    Future.microtask(() async {
      final provider =
      Provider.of<PermissionProvider>(context, listen: false);

      await provider.checkAllPermissions();

      if (provider.allGranted) {
        Navigator.pushReplacementNamed(context, '/CameraGallery');
      }
    });
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final provider =
      Provider.of<PermissionProvider>(context, listen: false);

      provider.checkAllPermissions();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PermissionProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Permissions'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Required Permissions',
              style: AppTextStyles.heading,
            ),
            const SizedBox(height: 12),

            /// Camera
            _PermissionTile(
              icon: Icons.camera_alt_outlined,
              title: 'Camera Access',
              subtitle: 'Required to capture photos',
              value: provider.cameraGranted,
              onChanged: provider.updateCamera,
            ),

            /// Location
            _PermissionTile(
              icon: Icons.location_on_outlined,
              title: 'Location Access',
              subtitle: 'Required to tag photo location',
              value: provider.locationGranted,
              onChanged: provider.updateLocation,
            ),

         /*   /// Gallery
            _PermissionTile(
              icon: Icons.photo_library_outlined,
              title: 'Photo Library Access',
              subtitle: 'Required to save photos',
              value: provider.galleryGranted,
              onChanged: (value) {
                print("val===>$value");
                provider.updateGallery(value);
              },

            ),*/

            const Spacer(),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: provider.allGranted
                    ? () async {
                  final accepted = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TermsScreen(),
                    ),
                  );

                  if (accepted == true) {
                    Navigator.pushReplacementNamed(context, '/CameraGallery');
                  }
                }
                    : null,
                child: Text(
                  'Next',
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


/// 🔹 Reusable Permission Tile (Theme Driven)
class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: SwitchListTile(
        secondary: Icon(icon, color: AppColors.primary),
        title: Text(title, style: AppTextStyles.title),
        subtitle: Text(subtitle, style: AppTextStyles.subtitle),
        value: value,

        //  IMPORTANT FIX
        onChanged: (val) {
          if (!value) {
            onChanged(true);
          } /*else {
            openAppSettings();
          }*/
        },

        activeColor: AppColors.primary,
      ),

    );
  }
}
