import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class RentGoGoogleMap extends StatelessWidget {
  const RentGoGoogleMap({
    super.key,
    required this.initialCamera,
    this.markers = const {},
    this.polylines = const {},
    this.mapType = MapType.normal,
    this.onMapCreated,
    this.myLocationEnabled = false,
    this.onTap,
  });

  final CameraPosition initialCamera;
  final Set<Marker> markers;
  final Set<Polyline> polylines;
  final MapType mapType;
  final void Function(GoogleMapController controller)? onMapCreated;
  final bool myLocationEnabled;
  final void Function(LatLng position)? onTap;

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: initialCamera,
      markers: markers,
      polylines: polylines,
      mapType: mapType,
      myLocationEnabled: myLocationEnabled,
      myLocationButtonEnabled: false,
      compassEnabled: false,
      mapToolbarEnabled: false,
      zoomControlsEnabled: false,
      onMapCreated: onMapCreated,
      onTap: onTap,
      gestureRecognizers: {
        Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
      },
    );
  }
}
