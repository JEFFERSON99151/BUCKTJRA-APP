import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HotUiConfig {
  const HotUiConfig({
    this.accentHex = '#8B5CF6',
    this.announcement = '',
    this.bannerTitle = '',
    this.bannerSubtitle = '',
    this.discountPercent = 0,
    this.maintenanceMode = false,
    this.freeShipping = false,
  });

  final String accentHex;
  final String announcement;
  final String bannerTitle;
  final String bannerSubtitle;
  final int discountPercent;
  final bool maintenanceMode;
  final bool freeShipping;

  HotUiConfig copyWith({String? accentHex, String? announcement, String? bannerTitle, String? bannerSubtitle, int? discountPercent, bool? maintenanceMode, bool? freeShipping}) => HotUiConfig(
    accentHex: accentHex ?? this.accentHex,
    announcement: announcement ?? this.announcement,
    bannerTitle: bannerTitle ?? this.bannerTitle,
    bannerSubtitle: bannerSubtitle ?? this.bannerSubtitle,
    discountPercent: discountPercent ?? this.discountPercent,
    maintenanceMode: maintenanceMode ?? this.maintenanceMode,
    freeShipping: freeShipping ?? this.freeShipping,
  );

  Color get accentColor {
    final value = int.tryParse(accentHex.replaceFirst('#', ''), radix: 16);
    return Color(0xFF000000 | (value ?? 0x8B5CF6));
  }

  factory HotUiConfig.fromJson(Map<String, dynamic> json) {
    final rawHex = json['accent_hex'] as String?;
    final validHex = rawHex != null && RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(rawHex);
    final discount = json['flash_discount_percent'];
    return HotUiConfig(
      accentHex: validHex ? rawHex! : '#8B5CF6',
      announcement: (json['secret_announcement'] as String? ?? '').trim(),
      bannerTitle: (json['promo_banner_title'] as String? ?? '').trim(),
      bannerSubtitle: (json['promo_banner_subtitle'] as String? ?? '').trim(),
      discountPercent: discount is num ? discount.toInt().clamp(0, 90).toInt() : 0,
      maintenanceMode: json['maintenance_mode'] == true,
      freeShipping: json['flash_free_shipping'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'accent_hex': accentHex,
    'secret_announcement': announcement,
    'promo_banner_title': bannerTitle,
    'promo_banner_subtitle': bannerSubtitle,
    'flash_discount_percent': discountPercent,
    'maintenance_mode': maintenanceMode,
    'flash_free_shipping': freeShipping,
  };
}

class HotUiService extends ChangeNotifier {
  HotUiService._();
  static final HotUiService _instance = HotUiService._();
  factory HotUiService() => _instance;

  static const String configUrl =
      'https://raw.githubusercontent.com/JEFFERSON99151/BUCKTJRA-APP/main/live_config.json';
  static const String _cacheKey = 'bucktjra_hot_ui_config_v1';

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 12),
    headers: const {'Accept': 'application/json', 'User-Agent': 'BUCKTJRA-App'},
  ));

  HotUiConfig _config = const HotUiConfig();
  bool _syncing = false;
  String? _lastError;

  HotUiConfig get config => _config;
  bool get isSyncing => _syncing;
  String? get lastError => _lastError;

  Future<void> applyLocal(HotUiConfig next) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cacheKey, jsonEncode(next.toJson()));
    _config = next;
    _lastError = null;
    notifyListeners();
  }

  Future<bool> publish(HotUiConfig next, String token) async {
    await applyLocal(next);
    final auth = <String, String>{'Authorization': 'Bearer $token', 'Accept': 'application/vnd.github+json'};
    try {
      final endpoint = 'https://api.github.com/repos/JEFFERSON99151/BUCKTJRA-APP/contents/live_config.json';
      final current = await _dio.get<Map<String, dynamic>>(endpoint, options: Options(headers: auth));
      final sha = current.data?['sha'] as String?;
      if (sha == null) throw const FormatException('SHA do live_config.json não retornado.');
      final body = <String, dynamic>{
        'message': 'chore(store): publish Overlord live configuration',
        'content': base64Encode(utf8.encode(const JsonEncoder.withIndent('  ').convert(next.toJson()))),
        'sha': sha,
      };
      await _dio.put<Object?>(endpoint, data: body, options: Options(headers: auth));
      return true;
    } catch (exception) {
      _lastError = 'Configuração salva localmente; publicação remota falhou: $exception';
      notifyListeners();
      return false;
    }
  }

  Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    final cached = preferences.getString(_cacheKey);
    if (cached != null) {
      try {
        _config = HotUiConfig.fromJson(jsonDecode(cached) as Map<String, dynamic>);
        notifyListeners();
      } catch (_) {
        await preferences.remove(_cacheKey);
      }
    }
    await synchronize();
  }

  Future<bool> synchronize() async {
    if (_syncing) return false;
    _syncing = true;
    _lastError = null;
    notifyListeners();
    try {
      final response = await _dio.get<Object?>(configUrl);
      final decoded = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (decoded is! Map) throw const FormatException('Configuração remota inválida.');
      final next = HotUiConfig.fromJson(Map<String, dynamic>.from(decoded));
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_cacheKey, jsonEncode(next.toJson()));
      _config = next;
      return true;
    } catch (exception) {
      _lastError = exception.toString();
      return false;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    // Shared singleton lives for the lifetime of the app.
  }
}