import 'dart:convert';

import 'package:trading_app_021/core/services/persistence_service.dart';

/// Purely in-memory [PersistenceService] for fast, FakeAsync-safe widget tests.
class InMemoryPersistenceService extends PersistenceService {
  final Map<String, Map<String, String>> _boxes = {};
  final Map<String, String> _settings = {};
  String _activeUserScope = 'default';
  bool _initialized = true;

  @override
  bool get isInitialized => _initialized;

  @override
  String get activeUserScope => _activeUserScope;

  @override
  void setActiveUserScope(String? phoneNumber) {
    final trimmed = phoneNumber?.trim() ?? '';
    _activeUserScope = trimmed.isNotEmpty ? trimmed : 'default';
  }

  String _scopedKey(String key) => '${_activeUserScope}_$key';

  @override
  Future<void> init() async {
    _initialized = true;
  }

  @override
  String? readString(String boxName, String key) {
    return _boxes[boxName]?[_scopedKey(key)];
  }

  @override
  Future<void> writeString(String boxName, String key, String value) async {
    _boxes.putIfAbsent(boxName, () => {})[_scopedKey(key)] = value;
  }

  @override
  List<Map<String, dynamic>>? readJsonList(String boxName, String key) {
    final raw = readString(boxName, key);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! List) return null;
    return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  @override
  Future<void> writeJsonList(
    String boxName,
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    await writeString(boxName, key, jsonEncode(items));
  }

  @override
  int? readInt(String boxName, String key) {
    final raw = readString(boxName, key);
    return raw == null ? null : int.tryParse(raw);
  }

  @override
  Future<void> writeInt(String boxName, String key, int value) async {
    await writeString(boxName, key, value.toString());
  }

  @override
  String? getSettingString(String key) => _settings[key];

  @override
  Future<void> setSettingString(String key, String value) async {
    _settings[key] = value;
  }

  @override
  Future<void> removeSetting(String key) async {
    _settings.remove(key);
  }

  @override
  Future<void> close() async {
    _initialized = false;
  }
}
