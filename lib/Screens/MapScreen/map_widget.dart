import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

const _mapTilerKey = 'AaiYy2rAaKaDLMQh2Esi';

class MapWidget extends StatefulWidget {
  final LatLng? userPosition;
  final LatLng? destination;
  final List<LatLng> carPositions;
  final List<Polyline> polylines;

  const MapWidget({
    super.key,
    this.userPosition,
    this.destination,
    this.carPositions = const [],
    this.polylines = const []
  });

  @override
  State<MapWidget> createState() => _MapWidgetState();
}

class _MapWidgetState extends State<MapWidget> {
  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant MapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the user's location changes, pan the map to the new coordinate
    if (widget.userPosition != null && widget.userPosition != oldWidget.userPosition) {
      _mapController.move(widget.userPosition!, _mapController.camera.zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.userPosition ?? const LatLng(0, 0);

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(initialCenter: center, initialZoom: 15),
      children: [
        TileLayer(
          urlTemplate: 'https://api.maptiler.com/maps/streets-v2/{z}/{x}/{y}.png?key=$_mapTilerKey',
          userAgentPackageName: 'com.example.uber',
        ),
        PolylineLayer(polylines: widget.polylines),
        MarkerLayer(markers: [
          if (widget.userPosition != null)
            Marker(
              point: widget.userPosition!,
              width: 40,
              height: 40,
              child: const Icon(Icons.person_pin_circle, color: Colors.blue, size: 40),
            ),
          if (widget.userPosition != null)
            Marker(
              point: widget.userPosition!,
              width: 44,
              height: 44,
              child: const Icon(Icons.location_pin, color: Colors.green, size: 44),
            ),
          if (widget.destination != null)
            Marker(
              point: widget.destination!,
              width: 44,
              height: 44,
              child: const Icon(Icons.location_pin, color: Colors.red, size: 44),
            ),
          ...widget.carPositions.map(
            (pos) => Marker(
              point: pos,
              width: 36,
              height: 36,
              child: const Icon(Icons.directions_car, color: Colors.black, size: 36),
            ),
          ),
        ]),
      ],
    );
  }
}