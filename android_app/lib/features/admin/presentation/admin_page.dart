import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/ota_updater_service.dart';
import '../../../services/termux_bridge_service.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _bridge = TermuxBridgeService();
  final _ota = OtaUpdaterService();
  final _prompt = TextEditingController();
  final _token = TextEditingController();
  final List<String> _terminal = ['BUCKTJRA OVERLORD // ADMIN CONSOLE'];
  bool _online = false;
  bool _sending = false;
  bool _loadingRuns = false;
  List<Map<String, dynamic>> _runs = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _loadToken();
    _refreshBridge();
    _loadRuns();
  }

  Future<void> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token.text = prefs.getString('bucktjra_github_token') ?? '';
  }

  void _log(String message) {
    if (!mounted) return;
    setState(() {
      _terminal.add('[${DateTime.now().toLocal().toIso8601String().substring(11, 19)}] $message');
      if (_terminal.length > 100) _terminal.removeAt(0);
    });
  }

  Future<void> _refreshBridge() async {
    final value = await _bridge.isOnline();
    if (mounted) setState(() => _online = value);
    _log(value ? 'NÓ TERMUX ONLINE' : 'NÓ TERMUX OFFLINE');
  }

  Future<void> _runTask(String task) async {
    _log('> POST /run/$task');
    try {
      _log(await _bridge.runTask(task));
    } catch (error) {
      _log('ERRO: $error');
    }
  }

  Future<void> _loadRuns() async {
    setState(() => _loadingRuns = true);
    try {
      final response = await http.get(Uri.parse(
        'https://api.github.com/repos/JEFFERSON99151/BUCKTJRA-APP/actions/runs?per_page=8'),
        headers: {'Accept': 'application/vnd.github+json'})
        .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw http.ClientException('HTTP ${response.statusCode}');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      _runs = (data['workflow_runs'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>().toList();
    } catch (error) {
      _log('GitHub Actions: $error');
    } finally {
      if (mounted) setState(() => _loadingRuns = false);
    }
  }

  Future<void> _saveToken() async {
    final prefs = await SharedPreferences.getInstance();
    final value = _token.text.trim();
    if (value.isEmpty) {
      await prefs.remove('bucktjra_github_token');
    } else {
      await prefs.setString('bucktjra_github_token', value);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Token salvo localmente neste aparelho.')));
    }
  }

  Future<void> _dispatchIssue() async {
    final prompt = _prompt.text.trim();
    final token = _token.text.trim();
    if (prompt.isEmpty || token.isEmpty) {
      _log('Informe a ordem e o GitHub Personal Access Token.');
      return;
    }
    setState(() => _sending = true);
    try {
      final labelResponse = await http.post(
        Uri.parse('https://api.github.com/repos/JEFFERSON99151/BUCKTJRA-APP/labels'),
        headers: {
          'Accept': 'application/vnd.github+json',
          'Authorization': 'Bearer $token',
          'X-GitHub-Api-Version': '2022-11-28',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'name': 'ai-task', 'color': '00F5D4', 'description': 'Ordem enviada pelo BUCKTJRA Overlord'}),
      ).timeout(const Duration(seconds: 15));
      if (labelResponse.statusCode != 201 && labelResponse.statusCode != 422) {
        throw http.ClientException('Não foi possível validar a label ai-task: HTTP ${labelResponse.statusCode}');
      }
      final firstLine = prompt.split('\\n').first;
      final response = await http.post(
        Uri.parse('https://api.github.com/repos/JEFFERSON99151/BUCKTJRA-APP/issues'),
        headers: {
          'Accept': 'application/vnd.github+json',
          'Authorization': 'Bearer $token',
          'X-GitHub-Api-Version': '2022-11-28',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'title': firstLine.length > 120 ? '${firstLine.substring(0, 117)}...' : firstLine,
          'body': '## Ordem enviada pelo BUCKTJRA Overlord\n\n$prompt',
          'labels': ['ai-task'],
        }),
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode != 201) {
        throw http.ClientException('GitHub HTTP ${response.statusCode}: ${response.body}');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      _log('ISSUE #${data['number']} criada: ${data['html_url']}');
      _prompt.clear();
    } catch (error) {
      _log('Falha ao criar Issue: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _prompt.dispose();
    _token.dispose();
    _ota.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const neon = Color(0xFF00F5D4);
    return Scaffold(
      backgroundColor: const Color(0xFF070B12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C1420),
        title: const Text('Menu de administrador',
          style: TextStyle(color: neon, fontWeight: FontWeight.w800)),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: neon,
          labelColor: neon,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.terminal), text: 'Termux'),
            Tab(icon: Icon(Icons.account_tree), text: 'GitHub'),
            Tab(icon: Icon(Icons.system_update), text: 'OTA / IA'),
          ],
        ),
      ),
      body: TabBarView(controller: _tabs, children: [
        _termuxPanel(neon), _githubPanel(neon), _otaIssuePanel(neon),
      ]),
    );
  }

  Widget _card(Widget child) => Container(
    margin: const EdgeInsets.all(12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFF101A27),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF164A4A))),
    child: child,
  );

  Widget _termuxPanel(Color neon) => ListView(children: [
    _card(Row(children: [
      Icon(Icons.circle, size: 11,
        color: _online ? Colors.greenAccent : Colors.redAccent),
      const SizedBox(width: 9),
      Expanded(child: Text(_online ? '127.0.0.1:8765 ONLINE' : '127.0.0.1:8765 OFFLINE')),
      IconButton(onPressed: _refreshBridge, icon: const Icon(Icons.refresh, color: neon)),
      IconButton(onPressed: () async {
        await _bridge.autoStart();
        await Future<void>.delayed(const Duration(seconds: 2));
        await _refreshBridge();
      }, icon: const Icon(Icons.play_arrow, color: neon)),
    ])),
    _card(Wrap(spacing: 8, runSpacing: 8, children: [
      for (final task in ['status', 'git_sync', 'arch_map', 'self_heal'])
        FilledButton.tonal(onPressed: () => _runTask(task), child: Text(task.toUpperCase())),
    ])),
    _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(child: Text('SAÍDA DO TERMINAL',
          style: TextStyle(color: neon, fontWeight: FontWeight.bold))),
        IconButton(onPressed: () => Clipboard.setData(
          ClipboardData(text: _terminal.join('\n'))),
          icon: const Icon(Icons.copy, color: Colors.white70)),
      ]),
      Container(
        constraints: const BoxConstraints(minHeight: 190, maxHeight: 330),
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8)),
        child: SingleChildScrollView(child: SelectableText(_terminal.join('\n'),
          style: const TextStyle(color: Color(0xFF8AFFC1),
            fontFamily: 'monospace', fontSize: 12))),
      ),
    ])),
  ]);

  Widget _githubPanel(Color neon) => ListView(children: [
    _card(Row(children: [
      const Expanded(child: Text('ÚLTIMAS EXECUÇÕES',
        style: TextStyle(color: neon, fontWeight: FontWeight.bold))),
      IconButton(onPressed: _loadingRuns ? null : _loadRuns,
        icon: const Icon(Icons.refresh, color: neon)),
    ])),
    if (_loadingRuns) const Center(child: Padding(
      padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
    for (final run in _runs)
      _card(ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          run['conclusion'] == 'success' ? Icons.check_circle :
          run['conclusion'] == 'failure' ? Icons.cancel : Icons.sync,
          color: run['conclusion'] == 'success' ? Colors.greenAccent :
            run['conclusion'] == 'failure' ? Colors.redAccent : Colors.amber),
        title: Text(run['name'] as String? ?? 'Workflow',
          style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          '${run['display_title'] ?? run['head_branch'] ?? 'Build'}\n${run['created_at'] ?? ''}',
          style: const TextStyle(color: Colors.white60, fontSize: 11)),
        isThreeLine: true,
        trailing: Text(run['status'] as String? ?? '',
          style: const TextStyle(color: neon, fontSize: 10)),
      )),
  ]);

  Widget _otaIssuePanel(Color neon) => ListView(children: [
    _card(ListenableBuilder(
      listenable: _ota,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ATUALIZADOR OTA',
            style: TextStyle(color: neon, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(_ota.status, style: const TextStyle(color: Colors.white70)),
          if (_ota.downloading) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(value: _ota.progress == 0 ? null : _ota.progress),
          ],
          if (_ota.error != null)
            Text(_ota.error!, style: const TextStyle(color: Colors.redAccent)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            OutlinedButton(onPressed: _ota.checking ? null : _ota.checkForUpdate,
              child: const Text('Verificar release')),
            FilledButton(onPressed: _ota.downloading ? null : _ota.downloadAndInstall,
              child: const Text('Baixar e instalar APK')),
          ]),
        ],
      ),
    )),
    _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('DESPACHANTE DE IA — GITHUB ISSUES',
        style: TextStyle(color: neon, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      TextField(controller: _token, obscureText: true,
        decoration: const InputDecoration(
          labelText: 'GitHub Personal Access Token',
          hintText: 'Token com permissão Issues: Read and write')),
      Align(alignment: Alignment.centerRight,
        child: TextButton(onPressed: _saveToken,
          child: const Text('Salvar token localmente'))),
      TextField(controller: _prompt, minLines: 3, maxLines: 7,
        decoration: const InputDecoration(
          labelText: 'Ordem para a IA',
          hintText: 'Descreva a tarefa que deve ser executada...',
          alignLabelWithHint: true)),
      const SizedBox(height: 10),
      SizedBox(width: double.infinity,
        child: FilledButton.icon(
          onPressed: _sending ? null : _dispatchIssue,
          icon: const Icon(Icons.send),
          label: Text(_sending ? 'Enviando...' : 'Criar Issue ai-task'))),
    ])),
  ]);
}
