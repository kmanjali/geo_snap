import 'package:easy_audience_network/easy_audience_network.dart';

class AdService {
  static int captureCount = 0;
  static InterstitialAd? _interstitialAd;
  static bool _isLoaded = false;

  /// Call this ONCE (App start / CameraScreen init)
  static void loadInterstitial() {
    final interstitialAd =
    InterstitialAd(InterstitialAd.testPlacementId);

    interstitialAd.listener = InterstitialAdListener(
      onLoaded: () {
        _isLoaded = true;
        print('Interstitial loaded');
      },
      onError: (code, message) {
        _isLoaded = false;
        print('Interstitial error: $code $message');
      },
      onDismissed: () {
        // destroy & preload next
        interstitialAd.destroy();
        _isLoaded = false;
        loadInterstitial();
      },
    );

    interstitialAd.load();
    _interstitialAd = interstitialAd;
  }

  static void showAfterCapture() {
    captureCount++;

    if (captureCount % 3 == 0 &&
        _interstitialAd != null &&
        _isLoaded) {
      _interstitialAd!.show();
    }
  }

  /// Optional: cleanup
  static void dispose() {
    _interstitialAd?.destroy();
    _interstitialAd = null;
    _isLoaded = false;
  }
}
