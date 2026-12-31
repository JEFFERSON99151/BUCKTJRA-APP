import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class TermuxBridgeService {
  static const baseUrl = 'http://127.0.0.1:8765';
  static const _channel = MethodChannel('com.bucktjra.app/termux_bridge');

  Future<bool> isOnline() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<void> autoStart() async {
    if (await isOnline()) return;
    try {
      await _channel.invokeMethod<bool>('startTermuxBridge');
    } catch (_) {}
  }

  Future<String> runTask(String task) async {
    const allowed = {'status', 'git_sync', 'arch_map', 'self_heal'};
    if (!allowed.contains(task)) {
      throw ArgumentError.value(task, 'task', 'Tarefa não permitida.');
    }
    final response = await http.post(
      Uri.parse('$baseUrl/run/$task'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(<String, dynamic>{}),
    ).timeout(const Duration(seconds: 45));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Ponte respondeu HTTP \${response.statusCode}: \${response.body}',
      );
    }
    return response.body;
  }
}
