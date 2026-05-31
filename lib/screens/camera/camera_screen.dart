import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:easy_audience_network/ad/banner_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart' as pm;

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:watermark_kit/watermark_kit.dart';
import '../../services/ad_service.dart';
import '../gallery/gallery_screen.dart';
import '../map/full_map_screen.dart';


class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final GlobalKey _previewKey = GlobalKey();
  final GlobalKey _mapKey = GlobalKey();
  File? _lastCapturedFile;
  bool isCapturing = false;


  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  FlashMode _flashMode = FlashMode.off;

  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;


  double currentZoom = 1.0;
  bool isVideoMode = false;
  bool isRecording = false;

  Position? position;
  StreamSubscription<Position>? _positionStream;

  String address = '';
  String addressShort = '';
  Timer? timer;
  String currentTime = '';

  bool isLoading = true;
  GoogleMapController? _miniMapController;

  @override
  void initState() {
    super.initState();
    _requestMicPermission();
    _initializeCamera();
    _loadLatestMedia();
    AdService.loadInterstitial();
  }
  Future<void> _requestMicPermission() async {
    await Permission.microphone.request();
  }

  Future<void> _toggleFlash() async {
    if (_controller == null) return;

    final lensDirection = _cameras[_currentCameraIndex].lensDirection;

    // Front camera me flash nahi hota
    if (lensDirection == CameraLensDirection.front) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Flash not available on front camera')),
      );
      return;
    }

    FlashMode nextMode;

    if (_flashMode == FlashMode.off) {
      nextMode = isVideoMode ? FlashMode.torch : FlashMode.always;
    } else {
      nextMode = FlashMode.off;
    }

    try {
      await _controller!.setFlashMode(nextMode);
      setState(() => _flashMode = nextMode);
    } catch (e) {
      debugPrint("Flash error: $e");
    }
  }


  IconData _flashIcon() {
    switch (_flashMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.highlight;
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw Exception('No camera available');

      _controller = CameraController(
        _cameras[_currentCameraIndex],
        ResolutionPreset.high,
        enableAudio: isVideoMode,
      );

      await _controller!.initialize();
      _flashMode = FlashMode.off;
      await _controller!.setFlashMode(FlashMode.off);

      // 🔥 IMPORTANT
      _minZoom = await _controller!.getMinZoomLevel();
      _maxZoom = await _controller!.getMaxZoomLevel();

      currentZoom = 1.0;
      await _controller!.setZoomLevel(currentZoom);

      _startClock();
      await _checkAndStartLocation();

      if (mounted) setState(() => isLoading = false);
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }
  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;

    _currentCameraIndex =
        (_currentCameraIndex + 1) % _cameras.length;

    await _reinitializeCamera();
  }


  // ---------------- LOCATION ----------------

  Future<void> _checkAndStartLocation() async {
    // 1. Permission check
    LocationPermission permission = await Geolocator.checkPermission();

    debugPrint('Location permission: $permission');

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      position = null;
      return;
    }
    if (permission == LocationPermission.deniedForever) {
      debugPrint('Location denied forever');
      await Geolocator.openAppSettings();
      return;
    }

    // 2. Service check
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      position = null;
      return;
    }

    // 3. Fetch + stream
    await _getInitialLocation();
    _startLocationStream();
  }

  Future<void> _getInitialLocation() async {
    try {
      LocationSettings locationSettings;

      if (Platform.isAndroid) {
        locationSettings = AndroidSettings(
          accuracy: LocationAccuracy.bestForNavigation, // 🔥 BEST ACCURACY
          distanceFilter: 0,
          forceLocationManager: false,
          intervalDuration: const Duration(seconds: 1),
        );
      } else {
        locationSettings = const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 0,
        );
      }

      position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );

      await _getAddress();

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Initial location error: $e');
    }
  }

  Future<void> _getAddress() async {
    if (position == null) return;

    try {
      final placemarks = await placemarkFromCoordinates(
        position!.latitude,
        position!.longitude,
      );

      final p = placemarks.first;
      address =
      '${p.street}, ${p.subLocality}, ${p.locality}, ${p.administrativeArea}, ${p.postalCode}, ${p.country}';
      addressShort =
      '${p.locality}, ${p.administrativeArea}, ${p.country}';
    } catch (_) {
      address = '';
      addressShort = '';
    }
  }

  // ---------------- CLOCK ----------------

  void _startClock() {
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          currentTime =
              DateFormat('dd MMM yyyy | hh:mm:ss a').format(DateTime.now());
        });
      }
    });
  }

  // ---------------- CAMERA ACTIONS ----------------

  Future<void> _setZoom(double zoom) async {
    if (_controller == null) return;

    final safeZoom = zoom.clamp(_minZoom, _maxZoom);

    await _controller!.setZoomLevel(safeZoom);

    setState(() {
      currentZoom = safeZoom;
    });
  }


  // ---------------- UI HELPERS ----------------

  String _stampText() {
    if (position == null) {
      return
        'Location unavailable\n'
            '• Check GPS is ON\n'
            '• Allow location permission\n'
            '$currentTime';
    }

    return
      '${addressShort.isNotEmpty ? "$addressShort\n" : ""}'
      '${address.isNotEmpty ? "$address\n" : ""}'
          'Lat: ${position!.latitude.toStringAsFixed(5)}, '
          'Lng: ${position!.longitude.toStringAsFixed(5)}\n'
          '$currentTime\n'
    'Note: Captured by GeoSnap';
  }
  void _startLocationStream() {
    _positionStream?.cancel();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen(
          (pos) async {
        position = pos;
        await _getAddress();


        if (_miniMapController != null) {
          _miniMapController!.animateCamera(
            CameraUpdate.newLatLng(
              LatLng(pos.latitude, pos.longitude),
            ),
          );
        }

        if (mounted) setState(() {});
      },
      onError: (e) {
        debugPrint('Location stream error: $e');
      },
    );
  }


  Widget _miniMap() {
    if (position == null) return const SizedBox();

    final LatLng latLng =
    LatLng(position!.latitude, position!.longitude);

    return RepaintBoundary(
      key: _mapKey,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.white, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: latLng,
              zoom: 16,
            ),
            mapType: MapType.satellite,
            markers: {
              Marker(
                markerId: const MarkerId('current_location'),
                position: latLng,
              ),
            },
            zoomControlsEnabled: false,
            myLocationButtonEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            scrollGesturesEnabled: false,
            zoomGesturesEnabled: false,
            tiltGesturesEnabled: false,
            onMapCreated: (controller) {
              _miniMapController = controller;
            },
          ),
        ),
      ),
    );
  }


  final GlobalKey _captureKey = GlobalKey();
  final GlobalKey _captureStampKey = GlobalKey();

  Future<void> _capturePhoto() async {
    try {
      if (_flashMode != FlashMode.off) {
        await _controller?.setFlashMode(FlashMode.torch);
        await Future.delayed(const Duration(milliseconds: 150));
      }

      setState(() => isCapturing = true);

      final context = _captureKey.currentContext;
      if (context == null) return;

      final boundary = context.findRenderObject() as RenderRepaintBoundary;

      // final boundary =
      // _captureKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData =
      await image.toByteData(format: ui.ImageByteFormat.png);

      final pngBytes = byteData!.buffer.asUint8List();

      // final dir = await getExternalStorageDirectory();
      final dir = await getExternalStorageDirectory();
      if (dir == null) return;

      final folder = Directory('${dir!.path}/GeoSnap');

      if (!folder.existsSync()) {
        folder.createSync(recursive: true);
      }

      final filePath =
          '${folder.path}/IMG_${DateTime.now().millisecondsSinceEpoch}.png';

      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      setState(() {
        _lastCapturedFile = file;
        isCapturing = false;
      });
      if (_flashMode != FlashMode.off) {
        await _controller?.setFlashMode(FlashMode.off);
      }
    } catch (e) {
      setState(() => isCapturing = false);
      debugPrint('Capture error: $e');
    }
  }

  Future<void> _startVideo() async {
    if (_flashMode == FlashMode.torch) {
      await _controller?.setFlashMode(FlashMode.torch);
    }
    await _controller?.startVideoRecording();
  }

  final WatermarkKit _watermarkKit = WatermarkKit();

  Future<void> _stopVideo() async {
    try {
      final video = await _controller?.stopVideoRecording();
      if (video == null) return;

      setState(() => isCapturing = true);

      final overlayPath = await captureOverlayImage();

      final dir = await getExternalStorageDirectory();
      final folder = Directory('${dir!.path}/GeoSnap');
      if (!folder.existsSync()) folder.createSync(recursive: true);

      final outputPath =
          '${folder.path}/VID_${DateTime.now().millisecondsSinceEpoch}.mp4';

      if (overlayPath != null) {
        final overlayBytes = await File(overlayPath).readAsBytes();

        final task = await _watermarkKit.composeVideo(
          inputVideoPath: video.path,
          outputVideoPath: outputPath,
          watermarkImage: overlayBytes,
          anchor: 'bottom',
          margin: 0,
          widthPercent: 1.0,
          opacity: 1.0,
          codec: 'h264',
        );

        await task.done;
      } else {
        await File(video.path).copy(outputPath);
      }

      _lastCapturedFile = File(outputPath);

      await pm.PhotoManager.editor.saveVideo(
        _lastCapturedFile!,
        title: "GeoSnap_${DateTime.now().millisecondsSinceEpoch}",
      );

      setState(() {});
    } catch (e) {
      debugPrint("Stop video error: $e");
    } finally {
      setState(() => isCapturing = false);
    }
  }

  Future<String?> captureOverlayImage() async {
    try {
      final boundary =
      _captureStampKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData =
      await image.toByteData(format: ui.ImageByteFormat.png);

      final bytes = byteData!.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final path = '${tempDir.path}/overlay.png';

      await File(path).writeAsBytes(bytes);

      return path;
    } catch (e) {
      debugPrint("Overlay capture error: $e");
      return null;
    }
  }


  Future<void> _reinitializeCamera() async {
    try {
      final oldController = _controller;

      // preview ko temporarily stop karo
      setState(() {
        _controller = null;
        isLoading = true;
      });

      await oldController?.dispose();

      final controller = CameraController(
        _cameras[_currentCameraIndex],
        ResolutionPreset.high,
        enableAudio: isVideoMode,
      );

      await controller.initialize();

      _flashMode = FlashMode.off;
      await controller.setFlashMode(FlashMode.off);

      _minZoom = await controller.getMinZoomLevel();
      _maxZoom = await controller.getMaxZoomLevel();

      currentZoom = 1.0;
      await controller.setZoomLevel(currentZoom);

      if (mounted) {
        setState(() {
          _controller = controller;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Reinit camera error: $e");
    }
  }


  @override
  void dispose() {
    _positionStream?.cancel();
    timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    if (isLoading || _controller == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    strokeWidth: 4,
                    color: Colors.indigo,
                  ),
                ),
                ClipOval(
                  child: Image.asset(
                    "assets/images/logo.png",
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  top: 10,
                  bottom: 100,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: RepaintBoundary(
                      key: _captureKey,
                      child: Stack(
                        children: [
                          /// CAMERA PREVIEW
                          Positioned.fill(top:0,
                            child: CameraPreview(_controller!),
                          ),

                          /// STAMP + MAP OVERLAY
                          Positioned(
                            bottom:5,

                            left: 5,
                            right: 5,
                            child: RepaintBoundary(
                              key: _captureStampKey,
                              child: Container(

                                padding: const EdgeInsets.all(6),
                                color: Colors.black,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _miniMap(),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12, // default size
                                          ),
                                          children: [

                                            // addressShort (bigger)
                                            if (addressShort.isNotEmpty)
                                              TextSpan(
                                                text: "$addressShort\n",
                                                style: const TextStyle(
                                                  fontSize: 15, // बड़ा size
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),

                                            // address normal
                                            if (address.isNotEmpty)
                                              TextSpan(text: "$address\n"),

                                            // lat long + time
                                            if (position != null)
                                              TextSpan(
                                                text:
                                                'Lat: ${position!.latitude.toStringAsFixed(5)}, '
                                                    'Lng: ${position!.longitude.toStringAsFixed(5)}\n'
                                                    '$currentTime\n'
                                                    'Note: Captured by GeoSnap',
                                              )
                                            else
                                              TextSpan(
                                                text:
                                                'Location unavailable\n'
                                                    '• Check GPS is ON\n'
                                                    '• Allow location permission\n'
                                                    '$currentTime',
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),

                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  ),
                ),


                /// ZOOM
                Positioned(
                  bottom: 130,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_minZoom < 1.0) _zoomItem('0.5', 0.5),
                          _zoomItem('1x', 1.0),
                          if (_maxZoom >= 2.0) _zoomItem('2x', 2.0),
                        ],
                      ),
                    ),
                  ),
                ),

                /// MODE
                Positioned(
                  bottom: 90,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _modeText('PHOTO', !isVideoMode),
                      const SizedBox(width: 5),
                      _modeText('VIDEO', isVideoMode),
                    ],
                  ),
                ),

                Positioned(
                  bottom: 5,
                  left: 10,
                  right: 10,
                  child: _bottomBar(),
                ),

              ],
            ),
          ),
          Container(
            color: Colors.black,
            child:BannerAd(
              placementId:  BannerAd.testPlacementId,
              bannerSize: BannerSize.STANDARD,
              listener: BannerAdListener(
                onLoaded: () => debugPrint('Banner loaded'),
                onError: (code, message) =>
                    debugPrint('Banner error: $code $message'),
              ),
            ),

          ),
        ],
      ),
    );
  }
  void _refreshLastFile() async {
    if (_lastCapturedFile == null) {
      await _loadLatestMedia();
      return;
    }

    if (!_lastCapturedFile!.existsSync()) {
      await _loadLatestMedia();
    }
  }

  Future<void> _loadLatestMedia() async {
    try {
      final dir = await getExternalStorageDirectory();
      final folder = Directory('${dir!.path}/GeoSnap');

      if (!folder.existsSync()) {
        setState(() => _lastCapturedFile = null);
        return;
      }

      final files = folder
          .listSync()
          .whereType<File>()
          .toList();

      if (files.isEmpty) {
        setState(() => _lastCapturedFile = null);
        return;
      }

      // latest file sort by modified time
      files.sort((a, b) =>
          b.lastModifiedSync().compareTo(a.lastModifiedSync()));

      setState(() {
        _lastCapturedFile = files.first;
      });

    } catch (e) {
      debugPrint("Load latest media error: $e");
    }
  }


  // ---------------- SMALL WIDGETS ----------------
  Widget _bottomBar() {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [

          /// LEFT
         GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GalleryScreen(),
                ),
              );
              _refreshLastFile();
            },
            child: _lastCapturedFile == null
                ? SizedBox(height: 40,
              width: 40,
                  child: const Icon(Icons.photo_library,
                  color: Colors.grey, size: 28),
                )
                : SizedBox(height: 40,
              width: 40,
                  child: ClipOval(
                                child: _lastCapturedFile!.path.endsWith('.mp4')
                    ? Container(
                  width: 40,
                  height: 40,
                  color: Colors.black,
                  child: const Icon(Icons.play_arrow,
                      color: Colors.white),
                                )
                    : Image.file(
                  _lastCapturedFile!,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                                ),
                              ),
                ),
          ),

    actionButton(
              onTap: _toggleFlash,
              icon: SizedBox(height: 40,
                width: 40,
                child: Icon(
                  _flashIcon(),
                  color: Colors.grey,
                  size: 30,
                ),
              ),
            ),
          /// CENTER — CAPTURE
          Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: GestureDetector(
              onTap: () async {
                if (isVideoMode) {
                  if (isRecording) {
                    setState(() => isRecording = false);
                    await _stopVideo();
                  } else {
                    setState(() => isRecording = true);
                    await _startVideo();
                  }
                } else {

                  await _capturePhoto();
                  // AdService.showAfterCapture();
                }
              },
              child: Stack(
                alignment: Alignment.center,
                children: [

                  /// outer button
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey, width: 4),
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: isRecording ? 32 : 50,
                        height: isRecording ? 32 : 50,
                        decoration: BoxDecoration(
                          color: isVideoMode ? Colors.red : Colors.grey.shade400,
                          borderRadius:
                          BorderRadius.circular(isRecording ? 8 : 25),
                        ),
                      ),
                    ),
                  ),

                  /// loader overlay
                  if (isCapturing)
                    const SizedBox(
                      width: 60,
                      height: 60,
                      child: CircularProgressIndicator(
                        strokeWidth: 5,
                        color: Colors.grey,
                      ),
                    ),
                ],
              ),

            ),
          ),
          actionButton(
            onTap: _switchCamera,
            icon: SizedBox(
              height: 40,
              width: 40,
              child: const Icon(
                Icons.cameraswitch,
                color: Colors.grey,
                size: 30,
              ),
            ),
          ),
          /// RIGHT
          IconButton(
            icon: SizedBox(height: 40,
                width: 40,child: const Icon(Icons.map_outlined, color: Colors.grey, size: 28)),
            onPressed: () async {
              if (position == null) return;

              await _controller?.pausePreview();

              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FullMapScreen(position: position!),
                ),
              );

              await _controller?.resumePreview();
            },
          ),
        ],
      ),
    );
  }

  Widget _zoomItem(String label, double zoom) {
    final active = currentZoom == zoom;
    return GestureDetector(
      onTap: () => _setZoom(zoom),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active ? Colors.yellow : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _modeText(String text, bool active) {
    return GestureDetector(
      onTap: () async {
        bool newVideoMode = text == 'VIDEO';

        if (newVideoMode == isVideoMode) return;

        setState(() {
          isVideoMode = newVideoMode;
          isRecording = false;
        });

        await _reinitializeCamera();
      },
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          text,
          style: TextStyle(
            color: active ? Colors.yellow : Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget actionButton({
    required VoidCallback onTap,
    required Widget icon,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 48,
        width: 48,
        alignment: Alignment.center,
        child: icon,
      ),
    );
  }

}
