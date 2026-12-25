import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String kConfig = 'mmchat_config_v1';
  static const String kGroupMsgs = 'mmchat_group_msgs_v1';
  static const String kDmMsgs = 'mmchat_dm_msgs_v1';
  static const String kGroups = 'mmchat_groups_v1';
  static const String kActiveGroup = 'mmchat_active_group_v1';
  static const String kTasks = 'mmchat_tasks_v1';
  static const String kStats = 'mmchat_stats_v1';
  static const String kStatus = 'mmchat_status_v1';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Map<String, dynamic>? getJsonMap(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  List<dynamic>? getJsonList(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> setJson(String key, Object value) async {
    await _prefs?.setString(key, jsonEncode(value));
  }
}
