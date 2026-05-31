import 'dart:io';

//import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';

class PermissionProvider extends ChangeNotifier {
  bool cameraGranted = false;
  bool locationGranted = false;
  //bool galleryGranted = false;

  Future<void> updateCamera(bool value) async {
    // if (!value) {
    //   cameraGranted = false;
    //   notifyListeners();
    //   return;
    // }

    final status = await Permission.camera.request();

    if (status.isGranted) {
      cameraGranted = true;
    } else if (status.isPermanentlyDenied) {
      await openAppSettings();
    }

    notifyListeners();
  }

  /// 🔹 Location Permission
  Future<void> updateLocation(bool value) async {
    // if (!value) {
    //   locationGranted = false;
    //   notifyListeners();
    //   return;
    // }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      locationGranted = true;
    } else {
      locationGranted = false;
    }

    notifyListeners();
  }
/*  Future<void> updateGallery(bool value) async {
    // if (!value) {
    //   galleryGranted = false;
    //   notifyListeners();
    //   return;
    // }

    PermissionStatus status;

    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;

      if (androidInfo.version.sdkInt >= 33) {
        status = await Permission.photos.request(); // READ_MEDIA_IMAGES
      } else {
        status = await Permission.storage.request();
      }
    } else {
      status = await Permission.photos.request(); // iOS
    }

    if (status.isGranted) {
      galleryGranted = true;
    } else if (status.isPermanentlyDenied) {
      await openAppSettings();
    } else {
      galleryGranted = false;
    }

    notifyListeners();
  }*/

  Future<void> checkAllPermissions() async {
    final camera = await Permission.camera.status;
    final location = await Geolocator.checkPermission();
   /* final photos = await Permission.photos.status;
    final storage = await Permission.storage.status;*/

    cameraGranted = camera.isGranted;

    locationGranted = location == LocationPermission.always ||
        location == LocationPermission.whileInUse;

   // galleryGranted = photos.isGranted || storage.isGranted;

    notifyListeners();
  }

  bool get allGranted =>
      cameraGranted //&& locationGranted
;
}
