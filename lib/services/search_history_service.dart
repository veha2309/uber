import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

const _boxName = 'search_history';
const _key = 'places';
const _maxStored = 10;
const maxShown = 5;

class SearchPlace {
  final String label;
  final double lat;
  final double lon;

  const SearchPlace({required this.label, required this.lat, required this.lon});

  Map<String, dynamic> toJson() => {'label': label, 'lat': lat, 'lon': lon};
  factory SearchPlace.fromJson(Map<String, dynamic> j) =>
      SearchPlace(label: j['label'], lat: j['lat'], lon: j['lon']);
}

class SearchHistoryService {
  static Box? _box;

  static Future<void> init() async {
    _box = await Hive.openBox(_boxName);
  }

  static List<SearchPlace> getAll() {
    final raw = (_box?.get(_key) ?? <String>[]) as List;
    return raw
        .map((e) => SearchPlace.fromJson(jsonDecode(e as String)))
        .toList();
  }

  /// Returns only the 5 most recent for display.
  static List<SearchPlace> getRecent() => getAll().take(maxShown).toList();

  static Future<void> save(SearchPlace place) async {
    final list = getAll();
    // Remove duplicate by label
    list.removeWhere((p) => p.label == place.label);
    list.insert(0, place);
    if (list.length > _maxStored) list.removeLast();
    await _box?.put(_key, list.map((p) => jsonEncode(p.toJson())).toList());
  }
}
