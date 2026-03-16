import 'package:hive_flutter/hive_flutter.dart';

class SessionsManager {
  static const String _boxName = "sessions_box";

  static Future<void> saveSession(String token, String userId) async {
    var box = Hive.box(_boxName);
    await box.put('token', token);
    await box.put('userId', userId);
    await box.put('isLoggedIn', true);
  }


  static String? getToken() => Hive.box(_boxName).get('token');
  static bool isLoggedIn() => Hive.box(_boxName).get('isLoggedIn', defaultValue: false);

  static Future<void> clearSession() async {
    var box = Hive.box(_boxName);
    await box.clear();
  }
}