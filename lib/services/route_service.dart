import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const _orsKey = 'eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6IjdiY2Q0ODdmMWEwYTRlOWU5YmFmNDVjMTE1YzMyZWY0IiwiaCI6Im11cm11cjY0In0=';

class RouteResult {
  final List<LatLng> points;
  final double durationMinutes;
  final double distanceKm;

  const RouteResult({required this.points, required this.durationMinutes, required this.distanceKm});
}

/// Fetches a driving route from ORS and returns decoded points + duration.
Future<RouteResult> fetchRoute(LatLng pickup, LatLng destination) async {
  final uri = Uri.parse('https://api.openrouteservice.org/v2/directions/driving-car/geojson');
  final res = await http.post(
    uri,
    headers: {
      'Authorization': _orsKey,
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'coordinates': [
        [pickup.longitude, pickup.latitude],
        [destination.longitude, destination.latitude],
      ],
    }),
  );

  if (res.statusCode != 200) throw Exception('ORS error ${res.statusCode}: ${res.body}');

  final json = jsonDecode(res.body);
  final feature = json['features'][0];
  final coords = feature['geometry']['coordinates'] as List;
  final durationSec = feature['properties']['summary']['duration'] as num;

  final points = coords.map<LatLng>((c) => LatLng(c[1].toDouble(), c[0].toDouble())).toList();

  final distanceM = feature['properties']['summary']['distance'] as num;
  return RouteResult(points: points, durationMinutes: durationSec / 60, distanceKm: distanceM / 1000);
}

/// Converts a RouteResult into a thick blue Polyline for flutter_map.
Polyline buildRoutePolyline(RouteResult route) {
  return Polyline(
    points: route.points,
    strokeWidth: 5.0,
    color: Colors.blue,
  );
}

/// Returns the LatLngBounds that fits the entire route.
LatLngBounds routeBounds(RouteResult route) {
  return LatLngBounds.fromPoints(route.points);
}
