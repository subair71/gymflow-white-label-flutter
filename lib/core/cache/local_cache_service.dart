import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalCacheService {
  LocalCacheService._();
  static final LocalCacheService instance = LocalCacheService._();

  static const _prefix =
      bool.fromEnvironment('GYMFLOW_CLOSED_TEST') ? 'closed_test_' : '';
  static const _brandBoxName = '${_prefix}brand_config_box';
  static const _membersBoxName = '${_prefix}members_cache_box';
  static const _syncQueueBoxName = '${_prefix}sync_queue_box';
  static const _activeTenantKey = '${_prefix}active_tenant_id';

  late Box<String> _brandBox;
  late Box<String> _membersBox;
  late Box<String> _syncQueueBox;
  late SharedPreferences _prefs;

  Future<void> init() async {
    _brandBox = await Hive.openBox<String>(_brandBoxName);
    _membersBox = await Hive.openBox<String>(_membersBoxName);
    _syncQueueBox = await Hive.openBox<String>(_syncQueueBoxName);
    _prefs = await SharedPreferences.getInstance();
  }

  String? get activeTenantId => _prefs.getString(_activeTenantKey);

  Future<void> setActiveTenantId(String tenantId) async {
    await _prefs.setString(_activeTenantKey, tenantId);
  }

  Future<void> cacheTenantBrand(
    String tenantId,
    Map<String, dynamic> brandJson,
  ) async {
    await _brandBox.put(tenantId, jsonEncode(brandJson));
  }

  Map<String, dynamic>? getCachedTenantBrand(String tenantId) {
    final raw = _brandBox.get(tenantId);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> cacheMembers(
    String tenantId,
    List<Map<String, dynamic>> members,
  ) async {
    await _membersBox.put(tenantId, jsonEncode(members));
  }

  List<Map<String, dynamic>> getCachedMembers(String tenantId) {
    final raw = _membersBox.get(tenantId);
    if (raw == null) return const [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<void> enqueueOfflineMutation(Map<String, dynamic> operation) async {
    final id = operation['id']?.toString() ??
        DateTime.now().microsecondsSinceEpoch.toString();
    await _syncQueueBox.put(id, jsonEncode(operation));
  }

  List<Map<String, dynamic>> getPendingMutations() {
    return _syncQueueBox.values
        .map((e) => jsonDecode(e) as Map<String, dynamic>)
        .toList();
  }

  Future<void> removePendingMutation(String id) async {
    await _syncQueueBox.delete(id);
  }

  Future<void> clearAll() async {
    await _brandBox.clear();
    await _membersBox.clear();
    // Preserve pending check-ins for this operator when they sign back in.
    await _prefs.remove(_activeTenantKey);
  }
}
