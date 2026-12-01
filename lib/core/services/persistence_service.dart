import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:trading_app_021/core/constants/app_constants.dart';
import 'package:trading_app_021/core/error/app_exception.dart';

/// Centralized local persistence service wrapping Hive boxes and SharedPreferences.
///
/// Stores domain data as JSON strings in Hive boxes to avoid code-generation
/// coupling and handle schema evolution or corrupted data gracefully.
class PersistenceService {
  PersistenceService();

  bool _initialized = false;
  String _activeUserScope = 'default';
  late SharedPreferences _prefs;
  late Box<String> _watchlistBox;
  late Box<String> _walletBox;
  late Box<String> _holdingsBox;
  late Box<String> _ordersBox;

  bool get isInitialized => _initialized;
  String get activeUserScope => _activeUserScope;

  /// Scopes persisted user data (watchlists, wallet, holdings, orders) to [phoneNumber].
  void setActiveUserScope(String? phoneNumber) {
    final trimmed = phoneNumber?.trim() ?? '';
    _activeUserScope = trimmed.isNotEmpty ? trimmed : 'default';
  }

  String _scopedKey(String key) => '${_activeUserScope}_$key';

  /// Initializes Hive (via Flutter path) and SharedPreferences.
  Future<void> init() async {
    if (_initialized) return;
    try {
      await Hive.initFlutter();
      await _openBoxes();
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
    } catch (e) {
      throw StorageException('Failed to initialize local storage', e);
    }
  }

  /// Initializes Hive at a custom directory (used in unit/integration tests).
  Future<void> initForTesting({
    required String hivePath,
    required SharedPreferences prefs,
  }) async {
    if (_initialized) return;
    Hive.init(hivePath);
    await _openBoxes();
    _prefs = prefs;
    _initialized = true;
  }

  Future<void> _openBoxes() async {
    _watchlistBox = await _openBoxSafely(AppConstants.watchlistBox);
    _walletBox = await _openBoxSafely(AppConstants.walletBox);
    _holdingsBox = await _openBoxSafely(AppConstants.holdingsBox);
    _ordersBox = await _openBoxSafely(AppConstants.ordersBox);
  }

  Future<Box<String>> _openBoxSafely(String name) async {
    try {
      return await Hive.openBox<String>(name);
    } catch (_) {
      // Recover from corrupted box on disk by deleting and recreating.
      await Hive.deleteBoxFromDisk(name);
      return Hive.openBox<String>(name);
    }
  }

  // --- Generic JSON Box Helpers ---

  String? readString(String boxName, String key) {
    _ensureInitialized();
    try {
      return _boxFor(boxName).get(_scopedKey(key));
    } catch (e) {
      throw StorageException('Failed to read $key from $boxName', e);
    }
  }

  Future<void> writeString(String boxName, String key, String value) async {
    _ensureInitialized();
    try {
      await _boxFor(boxName).put(_scopedKey(key), value);
    } catch (e) {
      throw StorageException('Failed to write $key to $boxName', e);
    }
  }

  List<Map<String, dynamic>>? readJsonList(String boxName, String key) {
    final raw = readString(boxName, key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    } catch (_) {
      // Corrupted JSON is treated as missing so the app can recover cleanly.
      return null;
    }
  }

  Future<void> writeJsonList(
    String boxName,
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    await writeString(boxName, key, jsonEncode(items));
  }

  int? readInt(String boxName, String key) {
    final raw = readString(boxName, key);
    if (raw == null) return null;
    return int.tryParse(raw);
  }

  Future<void> writeInt(String boxName, String key, int value) async {
    await writeString(boxName, key, value.toString());
  }

  // --- Simple App Settings (SharedPreferences) ---

  String _scopedSettingKey(String key) =>
      key == AppConstants.activeWatchlistIdKey ? _scopedKey(key) : key;

  String? getSettingString(String key) {
    _ensureInitialized();
    return _prefs.getString(_scopedSettingKey(key));
  }

  Future<void> setSettingString(String key, String value) async {
    _ensureInitialized();
    await _prefs.setString(_scopedSettingKey(key), value);
  }

  Future<void> removeSetting(String key) async {
    _ensureInitialized();
    await _prefs.remove(_scopedSettingKey(key));
  }

  Box<String> _boxFor(String boxName) {
    return switch (boxName) {
      AppConstants.watchlistBox => _watchlistBox,
      AppConstants.walletBox => _walletBox,
      AppConstants.holdingsBox => _holdingsBox,
      AppConstants.ordersBox => _ordersBox,
      _ => throw StorageException('Unknown Hive box: $boxName'),
    };
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw const StorageException('PersistenceService is not initialized.');
    }
  }

  Future<void> close() async {
    if (!_initialized) return;
    try {
      await Hive.close();
    } catch (_) {
      // Ignore lock-file cleanup races during rapid test teardown.
    }
    _initialized = false;
  }
}
