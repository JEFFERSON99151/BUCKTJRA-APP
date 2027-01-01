import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class StoreSyncService {
  StoreSyncService._();
  static final StoreSyncService instance = StoreSyncService._();

  static const String publicStateUrl =
      'https://raw.githubusercontent.com/JEFFERSON99151/BUCKTJRA-APP/main/store_config/live_store_state.json';
  static const String apiBaseUrl = String.fromEnvironment(
    'BUCKTJRA_API_URL',
    defaultValue: 'https://bucktjra-api.onrender.com',
  );
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 15),
    headers: const {'Accept': 'application/json', 'User-Agent': 'BUCKTJRA-App/4.1'},
  ));

  Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    final root = await getDatabasesPath();
    _database = await openDatabase(
      p.join(root, 'bucktjra_store_cache.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE store_cache (cache_key TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at TEXT NOT NULL)');
      },
    );
    return _database!;
  }

  Future<void> _cache(Map<String, dynamic> state) async {
    final db = await database;
    await db.insert('store_cache', {
      'cache_key': 'global_store',
      'payload': jsonEncode(state),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>?> _readCache() async {
    final db = await database;
    final rows = await db.query('store_cache', where: 'cache_key = ?', whereArgs: ['global_store'], limit: 1);
    if (rows.isEmpty) return null;
    try {
      final decoded = jsonDecode(rows.first['payload'] as String);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> fetchState() async {
    if (apiBaseUrl.isNotEmpty) {
      try {
        final response = await _dio.get<Map<String, dynamic>>(
          '${apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/store/sync',
        );
        final state = response.data;
        if (state != null) {
          await _cache(state);
          return state;
        }
      } catch (_) {
        // The public immutable snapshot is the next source of truth.
      }
    }
    try {
      final response = await _dio.get<Object?>(publicStateUrl);
      final value = response.data is String ? jsonDecode(response.data as String) : response.data;
      if (value is! Map) throw const FormatException('Global store JSON is invalid');
      final state = Map<String, dynamic>.from(value);
      await _cache(state);
      return state;
    } catch (_) {
      final cached = await _readCache();
      if (cached != null) return cached;
      rethrow;
    }
  }

  Future<Map<String, dynamic>> publishAdminState({
    required String adminKey,
    required Map<String, dynamic> state,
  }) async {
    if (!hasTransactionalApi) throw StateError('BUCKTJRA_API_URL is not configured.');
    final response = await _dio.post<Map<String, dynamic>>(
      '${apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/admin/store/update',
      data: state,
      options: Options(headers: {'X-Admin-Key': adminKey}),
    );
    final data = response.data;
    if (data == null || data['ok'] != true) {
      throw StateError('The backend did not confirm the admin update.');
    }
    final updated = Map<String, dynamic>.from(data['state'] as Map);
    await _cache(updated);
    return updated;
  }

  bool get hasTransactionalApi => apiBaseUrl.isNotEmpty;

  Future<Map<String, dynamic>> checkout({
    required String customerName,
    required String address,
    required String paymentMethod,
    required List<Map<String, dynamic>> items,
    required String coupon,
    required double shipping,
    required String deliveryNote,
  }) async {
    if (!hasTransactionalApi) {
      throw StateError('Transactional checkout requires BUCKTJRA_API_URL.');
    }
    final response = await _dio.post<Map<String, dynamic>>(
      '${apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/orders/checkout',
      data: {
        'customer_name': customerName,
        'address': address,
        'payment_method': paymentMethod,
        'items': items,
        'coupon': coupon.isEmpty ? null : coupon,
        'shipping': shipping,
        'delivery_note': deliveryNote,
      },
    );
    final data = response.data;
    if (data == null || data['ok'] != true) {
      throw StateError('Transactional checkout was not confirmed by the server.');
    }
    final state = data['store'];
    if (state is Map) await _cache(Map<String, dynamic>.from(state));
    return Map<String, dynamic>.from(data['order'] as Map);
  }

  Future<Map<String, dynamic>> getOrder(String orderId) async {
    if (!hasTransactionalApi) throw StateError('Order tracking API is not configured.');
    final response = await _dio.get<Map<String, dynamic>>(
      '${apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/orders/$orderId',
    );
    return response.data ?? <String, dynamic>{};
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
    _dio.close(force: true);
  }
}
