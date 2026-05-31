import 'package:flutter/material.dart';
import '../../services/ad_service.dart';
import '../common/terms_screen.dart';
import '../gallery/gallery_screen.dart';


class CameraGalleryHome extends StatefulWidget {
  const CameraGalleryHome({super.key});

  @override
  State<CameraGalleryHome> createState() => _CameraGalleryHomeState();
}

class _CameraGalleryHomeState extends State<CameraGalleryHome> {

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    AdService.loadInterstitial();

  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,

      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.white,
        title: const Text(
          "GeoSnap",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                _circleButton(
                  icon: Icons.camera_alt_rounded,
                  label: "Open Camera",
                  color: Colors.blue,
                  onTap: () {
                    Navigator.pushNamed(context, '/camera');
                  },
                ),

                const SizedBox(height: 50),

                _circleButton(
                  icon: Icons.photo_library_rounded,
                  label: "Open Gallery",
                  color: Colors.green,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GalleryScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          /// 🔽 Bottom Right Terms & Conditions
          Positioned(
            bottom: 20,
            right: 16,
            child: GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => const TermsScreen(),
                );
              },
              child: const Text(
                "Terms & Conditions",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget _circleButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(60),
          onTap: onTap,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.08),
              border: Border.all(color: color, width: 2),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 44,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}


