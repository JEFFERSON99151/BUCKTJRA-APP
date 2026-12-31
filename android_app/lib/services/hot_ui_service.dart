import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class HotUiConfig {
  const HotUiConfig({
    this.accentHex = '#8B5CF6',
    this.announcement = '',
    this.bannerTitle = '',
    this.bannerSubtitle = '',
    this.discountPercent = 0,
  });
  final String accentHex;
  final String announcement;
  final String bannerTitle;
  final String bannerSubtitle;
  final int discountPercent;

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
    );
  }

  Map<String, dynamic> toJson() => {
    'accent_hex': accentHex,
    'secret_announcement': announcement,
    'promo_banner_title': bannerTitle,
    'promo_banner_subtitle': bannerSubtitle,
    'flash_discount_percent': discountPercent,
  };
}

class HotUiService extends ChangeNotifier {
  static const configUrl =
      'https://raw.githubusercontent.com/JEFFERSON99151/BUCKTJRA-APP/main/live_config.json';
  static const _cacheKey = 'bucktjra_hot_ui_config_v1';
  HotUiConfig _config = const HotUiConfig();
  bool _syncing = false;
  String? _lastError;

  HotUiConfig get config => _config;
  bool get isSyncing => _syncing;
  String? get lastError => _lastError;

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
      final response = await http.get(Uri.parse(configUrl),
        headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw http.ClientException('HTTP ${response.statusCode}');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Configuração remota inválida.');
      }
      final next = HotUiConfig.fromJson(decoded);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_cacheKey, jsonEncode(next.toJson()));
      _config = next;
      return true;
    } catch (error) {
      _lastError = error.toString();
      return false;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }
}
