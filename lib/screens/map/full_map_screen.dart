import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class FullMapScreen extends StatelessWidget {
  final Position position;

  const FullMapScreen({super.key, required this.position});

  @override
  Widget build(BuildContext context) {
    final LatLng latLng =
    LatLng(position.latitude, position.longitude);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Map'),
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: latLng,
          zoom: 17,
        ),
        mapType: MapType.satellite,
        markers: {
          Marker(
            markerId: const MarkerId('current'),
            position: latLng,
          ),
        },
        myLocationEnabled: true,
        zoomControlsEnabled: true,
      ),
    );
  }
}
