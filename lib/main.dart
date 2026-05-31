import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:photo_manager/photo_manager.dart' as pm;
import 'package:easy_audience_network/easy_audience_network.dart';

// Screens
import 'screens/splash/splash_screen.dart';
import 'screens/intro/intro_screen.dart';
import 'screens/intro/camera_gallery_home.dart';
import 'screens/permissions/permission_screen.dart';
import 'screens/camera/camera_screen.dart';

// Providers
import 'providers/permission_provider.dart';

// Theme
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  EasyAudienceNetwork.init(
    testMode: true,
  );
  await pm.PhotoManager.clearFileCache();
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('.env file not found or failed to load');
  }

  runApp(const GeoCameraApp());
}

class AppRoutes {
  static const splash = '/';
  static const intro = '/intro';
  static const permissions = '/permissions';
  static const camera = '/camera';
  static const CameraGallery = '/CameraGallery';
}

class GeoCameraApp extends StatelessWidget {
  const GeoCameraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<PermissionProvider>(
          create: (_) => PermissionProvider(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'GeoSnap',
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.splash,
        routes: {
          AppRoutes.splash: (_) => const SplashScreen(),
          AppRoutes.intro: (_) => const IntroScreen(),
          AppRoutes.permissions: (_) => const PermissionScreen(),
          AppRoutes.camera: (_) => const CameraScreen(),
          AppRoutes.CameraGallery: (_) => const CameraGalleryHome(),
        },
      ),
    );
  }
}
