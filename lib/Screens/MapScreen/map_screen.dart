import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uber/GlobalComponents/search_bar.dart';
import 'package:uber/GlobalComponents/uber_app_bar.dart';
import 'package:uber/Screens/HomeScreen/home_screen.dart';
import 'package:uber/Screens/MapScreen/map_widget.dart';
import 'package:uber/services/route_service.dart';

class _Vehicle {
  final String name;
  final IconData icon;
  final double speedKmh;
  final double ratePerKm;
  final int people;

  const _Vehicle({
    required this.name,
    required this.icon,
    required this.speedKmh,
    required this.ratePerKm,
    required this.people,
  });
}

const _vehicles = [
  _Vehicle(name: 'UberX',   icon: Icons.directions_car,    speedKmh: 40, ratePerKm: 14 , people : 3),
  _Vehicle(name: 'Moto',    icon: Icons.two_wheeler,        speedKmh: 50, ratePerKm: 8 , people : 1),
  _Vehicle(name: 'Auto',    icon: Icons.electric_rickshaw,  speedKmh: 30, ratePerKm: 11 , people : 2),
];

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng? _userPosition;
  StreamSubscription<Position>? _positionStream;
  bool _isCustomPickup = false;

  LatLng? _destination;
  List<Polyline> _polylines = [];
  double? _routeDistanceKm;
  bool _loadingRoute = false;
  int _selectedVehicle = 0;

  final List<LatLng> _carPositions = [
    const LatLng(37.7755, -122.4180),
    const LatLng(37.7740, -122.4200),
  ];

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.deniedForever) return;

    final pos = await Geolocator.getCurrentPosition();
    _updatePosition(pos);
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen(_updatePosition);
  }

  void _updatePosition(Position pos) {
    if (!_isCustomPickup) {
      setState(() => _userPosition = LatLng(pos.latitude, pos.longitude));
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Future<void> _onPickupSelected(double lat, double lon, String label) async {
    setState(() {
      _userPosition = LatLng(lat, lon);
      _isCustomPickup = true;
    });
    _checkAndFetchRoute();
  }

  Future<void> _onDestinationSelected(double lat, double lon, String label) async {
    if (_userPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Waiting for GPS location...')),
      );
      return;
    }
    setState(() { _destination = LatLng(lat, lon); });
    _checkAndFetchRoute();
  }

  Future<void> _checkAndFetchRoute() async {
    if (_userPosition == null || _destination == null) return;
    setState(() => _loadingRoute = true);
    try {
      final result = await fetchRoute(_userPosition!, _destination!);
      setState(() {
        _polylines = [buildRoutePolyline(result)];
        _routeDistanceKm = result.distanceKm;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not fetch route: $e')),
      );
    } finally {
      setState(() => _loadingRoute = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.secondary,
      resizeToAvoidBottomInset: false,
      appBar: const UberAppBar(),
      body: Stack(
        children: [
          MapWidget(
            userPosition: _userPosition,
            destination: _destination,
            carPositions: _carPositions,
            polylines: _polylines,
          ),
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: Column(
              children: [
                UberSearchBar(
                  labelText: 'Pickup Location',
                  hintText: 'Enter your pickup',
                  initialText: 'Current Location',
                  onPlaceSelected: _onPickupSelected,
                ),
                const SizedBox(height: 8),
                UberSearchBar(
                  labelText: 'Destination',
                  hintText: 'Enter your destination',
                  onPlaceSelected: _onDestinationSelected,
                ),
              ],
            ),
          ),
          if (_loadingRoute)
            Container(
              color: Theme.of(context).colorScheme.secondary.withOpacity(0.38),
              child: Center(
                child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
              ),
            ),
          if (_routeDistanceKm != null)
            DraggableScrollableSheet(
              initialChildSize: 0.45,
              minChildSize: 0.1, // 10% height when fully collapsed
              maxChildSize: 0.5,
              builder: (context, scrollController) {
                return _VehicleSheet(
                  scrollController: scrollController,
                  distanceKm: _routeDistanceKm!,
                  selectedIndex: _selectedVehicle,
                  onSelect: (i) => setState(() => _selectedVehicle = i),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _VehicleSheet extends StatelessWidget {
  final double distanceKm;
  final int selectedIndex;
  final void Function(int) onSelect;
  final ScrollController scrollController;

  const _VehicleSheet({
    required this.distanceKm,
    required this.selectedIndex,
    required this.onSelect,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final selected = _vehicles[selectedIndex];
    final eta = (distanceKm / selected.speedKmh) * 60;
    final fare = (distanceKm * selected.ratePerKm).clamp(30, double.infinity);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // drag handle
            Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.24),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // distance row
          Row(
            children: [
              Icon(Icons.route, color: Theme.of(context).colorScheme.primary.withOpacity(0.54), size: 16),
              const SizedBox(width: 6),
              Text(
                '${distanceKm.toStringAsFixed(1)} km',
                style: TextStyle(color: Theme.of(context).colorScheme.primary.withOpacity(0.54), fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // vehicle selector
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _vehicles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final v = _vehicles[i];
                final isSelected = i == selectedIndex;
                return GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 100,
                    decoration: BoxDecoration(
                      color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.primary.withOpacity(0.24),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(v.icon, size: 26, color: isSelected ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.primary),
                        const SizedBox(height: 6),
                        Text(
                          v.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Theme.of(context).colorScheme.secondary : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        Text(
                          '${v.people} passengers',
                          style: TextStyle(
                            fontSize: 10,
                            color: isSelected ? Theme.of(context).colorScheme.secondary.withOpacity(0.54) : Theme.of(context).colorScheme.primary.withOpacity(0.38),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // ETA + fare details
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _InfoTile(
                  icon: Icons.access_time_rounded,
                  label: 'ETA',
                  value: '${eta.toStringAsFixed(0)} min',
                ),
                _Divider(),
                _InfoTile(
                  icon: Icons.speed,
                  label: 'Avg. Speed',
                  value: '${selected.speedKmh.toInt()} km/h',
                ),
                _Divider(),
                _InfoTile(
                  icon: Icons.currency_rupee,
                  label: 'Fare',
                  value: '₹${fare.toStringAsFixed(0)}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Book button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.secondary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: Text(
                'Book ${selected.name}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.4),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary.withOpacity(0.7), size: 18),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: Theme.of(context).colorScheme.primary.withOpacity(0.38), fontSize: 11)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 36, color: Theme.of(context).colorScheme.primary.withOpacity(0.12));
}
