import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';
import '../../../services/hot_ui_service.dart';

import '../../../services/ota_updater_service.dart';
import '../../../services/termux_bridge_service.dart';
import '../../../services/store_sync_service.dart';

class AdminPage extends ConsumerStatefulWidget {
  const AdminPage({super.key});

  @override
  ConsumerState<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends ConsumerState<AdminPage> with SingleTickerProviderStateMixin {
  static const Color _bg = Color(0xFF07090F);
  static const Color _panel = Color(0xFF101522);
  static const Color _cyan = Color(0xFF00F5D4);
  static const Color _purple = Color(0xFF8B5CF6);
  static const String _repo = 'JEFFERSON99151/BUCKTJRA-APP';

  late final TabController _tabs;
  final TermuxBridgeService _bridge = TermuxBridgeService();
  final OtaUpdaterService _ota = OtaUpdaterService();
  final HotUiService _hotUi = HotUiService();
  final TextEditingController _bannerTitle = TextEditingController();
  final TextEditingController _bannerSubtitle = TextEditingController();
  final TextEditingController _announcement = TextEditingController();
  final TextEditingController _couponCode = TextEditingController();
  final TextEditingController _couponPercent = TextEditingController(text: '10');
  final TextEditingController _productPrice = TextEditingController();
  final TextEditingController _productStock = TextEditingController();
  String _selectedAccent = '#00F5D4';
  String _selectedProductId = 'e01';
  List<Map<String, dynamic>> _issues = const [];
  bool _loadingIssues = false;
  final Dio _github = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 25),
    headers: const {
      'Accept': 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28',
      'User-Agent': 'BUCKTJRA-App',
    },
  ));
  final TextEditingController _terminalInput = TextEditingController();
  final TextEditingController _prompt = TextEditingController();
  final TextEditingController _token = TextEditingController();
  final TextEditingController _adminApiKey = TextEditingController();
  final ScrollController _terminalScroll = ScrollController();
  final PageController _commandPages = PageController(viewportFraction: 0.84);
  final List<String> _terminal = ['BUCKTJRA OVERLORD // ADMIN CONSOLE'];
  List<Map<String, dynamic>> _runs = const [];
  bool _checkingBridge = true;
  bool _termuxInstalled = false;
  bool _bridgeOnline = false;
  bool _sendingIssue = false;
  bool _menuVisible = false;
  int _commandPage = 0;

  bool get _ready => _termuxInstalled && _bridgeOnline;

  static const List<_QuickCommand> _quickCommands = [
    _QuickCommand('Atualizar Repositório', 'GIT PULL', 'cd ~/BUCKTJRA-APP && git pull origin main', Icons.sync),
    _QuickCommand('Iniciar Servidor Ponte', 'BRIDGE 8765', 'python3 ~/BUCKTJRA-APP/termux_bridge.py', Icons.router),
    _QuickCommand('Hot Reload UI', 'UI LIVE', 'curl -X POST http://127.0.0.1:8765/reload', Icons.bolt),
    _QuickCommand('Disparar Novo Build APK', 'ANDROID BUILD', 'gh workflow run android.yml --repo JEFFERSON99151/BUCKTJRA-APP', Icons.android),
    _QuickCommand('Diagnóstico & Status Git', 'DIAGNÓSTICO', 'cd ~/BUCKTJRA-APP && git status -s && git log -n 3 --oneline', Icons.monitor_heart),
    _QuickCommand('Limpar Cache & Recompilar', 'FLUTTER CLEAN', 'cd ~/BUCKTJRA-APP/android_app && flutter clean && flutter pub get', Icons.cleaning_services),
  ];

  static const List<_MenuCommand> _menuCommands = [
    _MenuCommand('01. [UI LIVE]', 'Tema, banner da home e layout', 'cd ~/BUCKTJRA-APP && nano live_config.json', Icons.palette_outlined),
    _MenuCommand('02. [CATÁLOGO]', 'Adicionar produto ou ativar cupom', 'cd ~/BUCKTJRA-APP/android_app && nano lib/features/storefront/data/catalog.dart', Icons.inventory_2_outlined),
    _MenuCommand('03. [GIT SYNC]', 'Puxar atualizações e conferir arquivos', 'cd ~/BUCKTJRA-APP && git pull --ff-only origin main && git status -s', Icons.account_tree_outlined),
    _MenuCommand('04. [OTA BUILD]', 'Verificar APK e iniciar compilação', 'gh workflow run android.yml --repo JEFFERSON99151/BUCKTJRA-APP', Icons.system_update_alt),
    _MenuCommand('05. [BRIDGE 8765]', 'Testar ponte local e consultar status', 'curl -i http://127.0.0.1:8765/health', Icons.cable),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _initialize();
  }

  Future<void> _initialize() async {
    await _hotUi.initialize();
    final preferences = await SharedPreferences.getInstance();
    _token.text = preferences.getString('bucktjra_github_token') ?? '';
    _bannerTitle.text = _hotUi.config.bannerTitle;
    _bannerSubtitle.text = _hotUi.config.bannerSubtitle;
    _announcement.text = _hotUi.config.announcement;
    _selectedAccent = _hotUi.config.accentHex;
    final firstProduct = ref.read(storeProvider).catalogProducts.first;
    _selectedProductId = firstProduct.id;
    _productPrice.text = firstProduct.price.toStringAsFixed(2);
    _productStock.text = firstProduct.stock.toString();
    await _verifyBridge();
    if (_ready) {
      await Future.wait([_loadRuns(), _ota.checkForUpdate(), _loadIssues()]);
    }
  }

  void _log(String message) {
    if (!mounted) return;
    setState(() {
      _terminal.add('[${DateTime.now().toLocal().toIso8601String().substring(11, 19)}] $message');
      if (_terminal.length > 120) _terminal.removeAt(0);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_terminalScroll.hasClients) {
        _terminalScroll.animateTo(
          _terminalScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _verifyBridge() async {
    if (mounted) setState(() => _checkingBridge = true);
    final status = await _bridge.checkStatus();
    if (!mounted) return;
    setState(() {
      _termuxInstalled = status.termuxInstalled;
      _bridgeOnline = status.bridgeOnline;
      _checkingBridge = false;
    });
    _log(status.ready
        ? 'TERMUX DETECTADO • PONTE 127.0.0.1:8765 CONECTADA • MODO OVERLORD ATIVO'
        : 'ACESSO BLOQUEADO • Termux=${status.termuxInstalled} • Bridge=${status.bridgeOnline}');
  }

  Future<void> _copySetupScript() async {
    await Clipboard.setData(const ClipboardData(text: TermuxBridgeService.setupScript));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Script completo copiado. Cole no Termux para configurar a ponte.'),
    ));
  }

  Future<void> _loadRuns() async {
    final runs = await _ota.fetchWorkflowRuns();
    if (mounted) setState(() => _runs = runs.take(8).toList());
  }

  Future<void> _loadIssues() async {
    if (mounted) setState(() => _loadingIssues = true);
    try {
      final response = await _github.get<List<dynamic>>(
        'https://api.github.com/repos/$_repo/issues?state=all&labels=ai-task&per_page=15&sort=created&direction=desc',
      );
      final items = (response.data ?? const <dynamic>[])
          .whereType<Map>()
          .where((item) => item['pull_request'] == null)
          .take(5)
          .map(Map<String, dynamic>.from)
          .toList();
      if (mounted) setState(() => _issues = items);
    } on DioException catch (exception) {
      _log('Falha ao consultar histórico de Issues: HTTP ' + (exception.response?.statusCode?.toString() ?? 'rede'));
    } finally {
      if (mounted) setState(() => _loadingIssues = false);
    }
  }

  Future<void> _saveLiveConfig() async {
    final store = ref.read(storeProvider);
    final current = _hotUi.config;
    final next = HotUiConfig(
      accentHex: _selectedAccent,
      announcement: _announcement.text.trim(),
      bannerTitle: _bannerTitle.text.trim(),
      bannerSubtitle: _bannerSubtitle.text.trim(),
      discountPercent: current.discountPercent,
      maintenanceMode: store.maintenanceMode,
      freeShipping: store.flashFreeShipping,
      coupons: Map<String, int>.from(store.coupons),
      productOverrides: current.productOverrides,
    );
    await _hotUi.applyLocal(next);
    final token = _token.text.trim();
    final published = token.isNotEmpty ? await _hotUi.publish(next, token) : false;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(token.isEmpty
        ? 'Alterações aplicadas neste aparelho. Informe o token para publicar para todos.'
        : published ? 'Configuração aplicada e publicada no GitHub.'
        : (_hotUi.lastError ?? 'Salvo localmente; falha na publicação remota.')),
    ));
  }

  Future<void> _publishBackendState() async {
    final key = _adminApiKey.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Informe a chave ADMIN_API_KEY configurada no serviço Render.'),
      ));
      return;
    }
    final store = ref.read(storeProvider);
    final config = _hotUi.config;
    try {
      await StoreSyncService.instance.publishAdminState(
        adminKey: key,
        state: {
          'products': config.productOverrides,
          'coupons': Map<String, int>.from(store.coupons),
          'accent_hex': _selectedAccent,
          'announcement': _announcement.text.trim(),
          'banner_title': _bannerTitle.text.trim(),
          'banner_subtitle': _bannerSubtitle.text.trim(),
          'maintenance_mode': store.maintenanceMode,
          'free_shipping': store.flashFreeShipping,
        },
      );
      await _hotUi.synchronize();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Estado global publicado no backend transacional.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Falha ao publicar no backend: $error'),
      ));
    }
  }

  Future<void> _saveCoupon() async {
    try {
      final store = ref.read(storeProvider);
      await store.saveCoupon(_couponCode.text, int.parse(_couponPercent.text));
      if (_token.text.trim().isNotEmpty) {
        await _hotUi.publish(_hotUi.config.copyWith(coupons: Map<String, int>.from(store.coupons)), _token.text.trim());
      }
      _couponCode.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cupom salvo e ativado; publicação remota feita quando há token.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _removeCoupon(String code) async {
    try {
      final store = ref.read(storeProvider);
      await store.removeCoupon(code);
      if (_token.text.trim().isNotEmpty) {
        await _hotUi.publish(_hotUi.config.copyWith(coupons: Map<String, int>.from(store.coupons)), _token.text.trim());
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _saveProduct() async {
    try {
      final store = ref.read(storeProvider);
      await store.updateCatalogProduct(
        _selectedProductId,
        price: double.parse(_productPrice.text.replaceAll(',', '.')),
        stock: int.parse(_productStock.text),
      );
      if (_token.text.trim().isNotEmpty) {
        await _hotUi.publish(_hotUi.config, _token.text.trim());
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preço e estoque atualizados. Carrinho e vitrine sincronizados.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _runTask(String task) async {
    _log('> POST /run/$task');
    try {
      _log(await _bridge.runTask(task));
    } catch (error) {
      _log('ERRO: $error');
    }
  }

  Future<void> _selectCommand(String command) async {
    await Clipboard.setData(ClipboardData(text: command));
    _terminalInput.text = command;
    _terminalInput.selection = TextSelection.collapsed(offset: command.length);
    _log('COMANDO PREPARADO: $command');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Comando copiado e inserido no terminal. Cole no Termux para executar.'),
    ));
  }

  Future<void> _pasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text == null || data!.text!.isEmpty) return;
    _terminalInput.text = data.text!;
    _terminalInput.selection = TextSelection.collapsed(offset: _terminalInput.text.length);
  }

  void _showCommandMenu() {
    if (mounted) setState(() => _menuVisible = true);
    _log('BUCKTJRA OVERLORD // MENU DE COMANDOS');
    for (final item in _menuCommands) {
      _log('${item.title} — ${item.description}');
      _log('  ${item.command}');
    }
  }

  Future<void> _submitTerminal() async {
    final command = _terminalInput.text.trim();
    if (command.isEmpty) return;
    if (command == '/menu') {
      _showCommandMenu();
      _terminalInput.clear();
      return;
    }
    await _selectCommand(command);
  }

  Future<void> _saveToken() async {
    final preferences = await SharedPreferences.getInstance();
    final value = _token.text.trim();
    if (value.isEmpty) {
      await preferences.remove('bucktjra_github_token');
    } else {
      await preferences.setString('bucktjra_github_token', value);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Token salvo localmente neste aparelho.'),
    ));
  }

  Future<void> _dispatchIssue() async {
    final prompt = _prompt.text.trim();
    final token = _token.text.trim();
    if (prompt.isEmpty || token.isEmpty) {
      _log('Informe a ordem e o GitHub Personal Access Token.');
      return;
    }
    setState(() => _sendingIssue = true);
    try {
      final authHeaders = <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };
      try {
        await _github.post<Object>(
          'https://api.github.com/repos/$_repo/labels',
          data: {
            'name': 'ai-task',
            'color': '00F5D4',
            'description': 'Ordem enviada pelo BUCKTJRA Overlord',
          },
          options: Options(headers: authHeaders),
        );
      } on DioException catch (exception) {
        if (exception.response?.statusCode != 422) rethrow;
      }
      final firstLine = prompt.split('\n').first;
      final title = firstLine.length > 120 ? '${firstLine.substring(0, 117)}...' : firstLine;
      final response = await _github.post<Map<String, dynamic>>(
        'https://api.github.com/repos/$_repo/issues',
        data: {
          'title': title,
          'body': '## Ordem enviada pelo BUCKTJRA Overlord\n\n$prompt',
          'labels': ['ai-task'],
        },
        options: Options(headers: authHeaders),
      );
      _log('ISSUE #${response.data?['number']} criada: ${response.data?['html_url']}');
      _prompt.clear();
      await _loadIssues();
    } on DioException catch (exception) {
      _log('Falha ao criar Issue: HTTP ${exception.response?.statusCode ?? 'rede'}');
    } catch (exception) {
      _log('Falha ao criar Issue: $exception');
    } finally {
      if (mounted) setState(() => _sendingIssue = false);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _terminalInput.dispose();
    _prompt.dispose();
    _token.dispose();
    _adminApiKey.dispose();
    _terminalScroll.dispose();
    _commandPages.dispose();
    _ota.dispose();
    _bannerTitle.dispose();
    _bannerSubtitle.dispose();
    _announcement.dispose();
    _couponCode.dispose();
    _couponPercent.dispose();
    _productPrice.dispose();
    _productStock.dispose();
    _github.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B101A),
        title: const Text('BUCKTJRA OVERLORD', style: TextStyle(
          color: _cyan, fontWeight: FontWeight.w900, letterSpacing: 1.2,
          fontFamily: 'monospace',
        )),
        bottom: TabBar(
          isScrollable: true,
          controller: _tabs,
          indicatorColor: _cyan,
          labelColor: _cyan,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(icon: Icon(Icons.terminal), text: 'Terminal'),
            Tab(icon: Icon(Icons.account_tree), text: 'GitHub'),
            Tab(icon: Icon(Icons.system_update_alt), text: 'OTA / IA'),
            Tab(icon: Icon(Icons.tune), text: 'Loja Live'),
          ],
        ),
      ),
      body: Column(
        children: [
          _telemetryHeader(),
          Expanded(
            child: _checkingBridge
                ? const Center(child: CircularProgressIndicator(color: _cyan))
                : !_ready
                    ? _blockedPanel()
                    : TabBarView(
                        controller: _tabs,
                        children: [_terminalPanel(), _githubPanel(), _otaIssuePanel(), _liveStorePanel()],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _telemetryHeader() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: const BoxDecoration(
      color: Color(0xFF0C111B),
      border: Border(bottom: BorderSide(color: Color(0x3326D9C0))),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 12,
      runSpacing: 7,
      children: [
        _led('TERMUX', _termuxInstalled),
        _led('PORTA 8765', _bridgeOnline),
        _led('REPO', true, suffix: 'SYNCED'),
      ],
    ),
  );

  Widget _led(String label, bool online, {String? suffix}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 7, height: 7, decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: online ? _cyan : const Color(0xFFFF5364),
        boxShadow: [BoxShadow(color: (online ? _cyan : const Color(0xFFFF5364)).withOpacity(.55), blurRadius: 7)],
      )),
      const SizedBox(width: 6),
      Text('$label: ${suffix ?? (online ? 'ONLINE' : 'OFFLINE')}',
        style: const TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: .6, fontFamily: 'monospace')),
    ],
  );

  Widget _blockedPanel() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFF5364).withOpacity(.65)),
          boxShadow: const [BoxShadow(color: Color(0x223F1020), blurRadius: 24)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, color: Color(0xFFFF6475), size: 42),
            const SizedBox(height: 14),
            const Text(
              'MODO DE ADMINISTRAÇÃO BLOQUEADO: Não é possível ativar o painel administrativo sem o terminal Termux instalado e as configurações da ponte local (127.0.0.1:8765) ativas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, height: 1.45),
            ),
            const SizedBox(height: 14),
            _statusLine('Termux instalado', _termuxInstalled),
            _statusLine('Ponte local conectada', _bridgeOnline),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _copySetupScript,
                icon: const Icon(Icons.copy),
                label: const Text('Copiar Script de Configuração Termux'),
                style: FilledButton.styleFrom(backgroundColor: _purple),
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _checkingBridge ? null : _verifyBridge,
                icon: const Icon(Icons.refresh, color: _cyan),
                label: const Text('Verificar Novamente', style: TextStyle(color: _cyan)),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _statusLine(String label, bool value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Icon(value ? Icons.check_circle : Icons.cancel, size: 16,
        color: value ? _cyan : const Color(0xFFFF6475)),
      const SizedBox(width: 8),
      Text('$label: ${value ? 'OK' : 'PENDENTE'}',
        style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ]),
  );

  Widget _panelCard(Widget child) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0x554D5C85)),
    ),
    child: child,
  );

  Widget _terminalPanel() => Column(
    children: [
      _panelCard(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('COMANDOS RÁPIDOS // LIVE', style: TextStyle(
            color: _cyan, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1,
          )),
          const SizedBox(height: 10),
          SizedBox(
            height: 116,
            child: PageView.builder(
              controller: _commandPages,
              itemCount: _quickCommands.length,
              onPageChanged: (index) => setState(() => _commandPage = index),
              itemBuilder: (context, index) {
                final item = _quickCommands[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _selectCommand(item.command),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF121C2B), Color(0xFF17142B)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: index.isEven ? _cyan.withOpacity(.45) : _purple.withOpacity(.55)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(item.icon, color: index.isEven ? _cyan : _purple, size: 19),
                          const Spacer(),
                          Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          Text(item.tag, style: const TextStyle(color: Colors.white54, fontSize: 9, letterSpacing: 1)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_quickCommands.length, (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _commandPage == index ? 17 : 5,
              height: 5,
              decoration: BoxDecoration(
                color: _commandPage == index ? _cyan : Colors.white24,
                borderRadius: BorderRadius.circular(5),
              ),
            )),
          ),
        ],
      )),
      Expanded(
        child: _panelCard(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(child: Text('TERMINAL OUTPUT', style: TextStyle(
                color: _cyan, fontWeight: FontWeight.bold, letterSpacing: 1,
              ))),
              IconButton(
                tooltip: 'Copiar saída',
                onPressed: () => Clipboard.setData(ClipboardData(text: _terminal.join('\n'))),
                icon: const Icon(Icons.copy, color: Colors.white60, size: 18),
              ),
              IconButton(
                tooltip: 'Limpar saída',
                onPressed: () => setState(() => _terminal
                  ..clear()
                  ..add('BUCKTJRA OVERLORD // TERMINAL RESET')),
                icon: const Icon(Icons.delete_outline, color: Colors.white60, size: 18),
              ),
            ]),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.black.withOpacity(.55), borderRadius: BorderRadius.circular(9)),
                child: Column(
                  children: [
                    if (_menuVisible)
                      SizedBox(
                        height: 176,
                        child: Column(
                          children: [
                            Row(children: [
                              const Expanded(child: Text('MENU INTERATIVO // SELECIONE UMA AÇÃO',
                                style: TextStyle(color: _purple, fontSize: 9, fontWeight: FontWeight.bold))),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() => _menuVisible = false),
                                icon: const Icon(Icons.close, size: 16, color: Colors.white54),
                              ),
                            ]),
                            Expanded(
                              child: ListView.builder(
                                itemCount: _menuCommands.length,
                                itemBuilder: (context, index) {
                                  final item = _menuCommands[index];
                                  return InkWell(
                                    onTap: () => _selectCommand(item.command),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                      child: Row(children: [
                                        Icon(item.icon, color: _cyan, size: 16),
                                        const SizedBox(width: 8),
                                        Expanded(child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(item.title, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                            Text(item.description, style: const TextStyle(color: Colors.white54, fontSize: 9)),
                                          ],
                                        )),
                                        const Icon(Icons.copy, color: _cyan, size: 14),
                                      ]),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: ListView.builder(
                        controller: _terminalScroll,
                        itemCount: _terminal.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: SelectableText(_terminal[index],
                            style: const TextStyle(color: Color(0xFF9CFCEB), fontFamily: 'monospace', fontSize: 11, height: 1.35)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        )),
      ),
      _panelCard(Row(children: [
        Expanded(
          child: TextField(
            controller: _terminalInput,
            style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              hintText: 'Digite um comando ou /menu',
              hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
              isDense: true,
              border: InputBorder.none,
            ),
            onSubmitted: (_) => _submitTerminal(),
          ),
        ),
        IconButton(tooltip: 'Colar', onPressed: _pasteClipboard,
          icon: const Icon(Icons.content_paste, color: _cyan)),
        IconButton(tooltip: 'Menu /menu', onPressed: () {
          Clipboard.setData(const ClipboardData(text: '/menu'));
          _showCommandMenu();
          _terminalInput.clear();
        }, icon: const Icon(Icons.grid_view, color: _purple)),
        IconButton(tooltip: 'Enviar', onPressed: _submitTerminal,
          icon: const Icon(Icons.send_rounded, color: _cyan)),
      ])),
    ],
  );

  Widget _githubPanel() => RefreshIndicator(
    onRefresh: _loadRuns,
    color: _cyan,
    child: ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 20),
      children: [
        _panelCard(Row(children: [
          const Expanded(child: Text('GITHUB ACTIONS // ÚLTIMAS 8 BUILDS',
            style: TextStyle(color: _cyan, fontWeight: FontWeight.bold, fontSize: 11))),
          IconButton(onPressed: _ota.loadingRuns ? null : _loadRuns,
            icon: const Icon(Icons.refresh, color: _cyan)),
        ])),
        if (_ota.loadingRuns && _runs.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: _cyan))),
        if (_runs.isEmpty && !_ota.loadingRuns)
          _panelCard(const Text('Nenhuma execução retornada pela API do GitHub.',
            style: TextStyle(color: Colors.white60))),
        for (final run in _runs) _workflowCard(run),
      ],
    ),
  );

  Widget _workflowCard(Map<String, dynamic> run) {
    final conclusion = run['conclusion'] as String?;
    final status = run['status'] as String? ?? 'unknown';
    final color = conclusion == 'success'
        ? _cyan
        : conclusion == 'failure' ? const Color(0xFFFF6475) : const Color(0xFFFFC857);
    final created = DateTime.tryParse(run['created_at'] as String? ?? '');
    final date = created == null ? 'Data indisponível' : created.toLocal().toString().substring(0, 16);
    return _panelCard(ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        conclusion == 'success' ? Icons.check_circle
            : conclusion == 'failure' ? Icons.error : Icons.sync,
        color: color,
      ),
      title: Text(run['name'] as String? ?? 'Workflow',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      subtitle: Text('$date • $status • ${conclusion ?? 'em andamento'}',
        style: const TextStyle(color: Colors.white60, fontSize: 10)),
      trailing: IconButton(
        tooltip: 'Abrir execução no GitHub',
        onPressed: () {
          final url = run['html_url'] as String?;
          if (url != null) _selectCommand('open "$url"');
        },
        icon: const Icon(Icons.open_in_new, color: _cyan),
      ),
    ));
  }

  String _buildCommitDate(Map<String, dynamic>? run) {
    final head = run?['head_commit'];
    final raw = head is Map ? head['timestamp'] as String? : null;
    final date = DateTime.tryParse(raw ?? '');
    return date == null ? 'Data do commit indisponível' : date.toLocal().toString();
  }

  Future<void> _downloadActionsBuild() async {
    if (_token.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe e salve um GitHub token com acesso a Actions e artefatos.')));
      return;
    }
    await _ota.downloadLatestActionsBuild(_token.text.trim());
  }

  Widget _otaIssuePanel() => ListView(
    padding: const EdgeInsets.only(top: 8, bottom: 20),
    children: [
      _panelCard(ListenableBuilder(
        listenable: _ota,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('OTA // GITHUB RELEASES', style: TextStyle(
              color: _cyan, fontWeight: FontWeight.bold, letterSpacing: .7,
            )),
            const SizedBox(height: 9),
            Text(_ota.status, style: const TextStyle(color: Colors.white70)),
            if (_ota.latestRelease != null) ...[
              const SizedBox(height: 6),
              Text(_ota.latestRelease!.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text('Tag: ${_ota.latestRelease!.tagName}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
              if (_ota.latestRelease!.publishedAt != null)
                Text('Publicado: ${_ota.latestRelease!.publishedAt!.toLocal()}',
                  style: const TextStyle(color: Colors.white54, fontSize: 10)),
            ],
            const Divider(height: 22, color: Color(0x334D5C85)),
            const Text('ÚLTIMO BUILD // GITHUB ACTIONS', style: TextStyle(color: _purple, fontWeight: FontWeight.bold, fontSize: 11)),
            const SizedBox(height: 5),
            if (_ota.latestActionsBuild == null)
              const Text('Nenhum build APK bem-sucedido disponível entre as execuções carregadas.', style: TextStyle(color: Colors.white54, fontSize: 11))
            else ...[
              Text('Run #' + (_ota.latestActionsBuild!['run_number']?.toString() ?? '-') + ' • ' + (_ota.latestActionsBuild!['status'] as String? ?? ''),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              Text('Commit: ' + _buildCommitDate(_ota.latestActionsBuild), style: const TextStyle(color: Colors.white60, fontSize: 10)),
              Text('SHA: ' + ((_ota.latestActionsBuild!['head_sha'] as String? ?? '').substring(0, ((_ota.latestActionsBuild!['head_sha'] as String? ?? '').length < 7 ? (_ota.latestActionsBuild!['head_sha'] as String? ?? '').length : 7))),
                style: const TextStyle(color: Colors.white38, fontSize: 10)),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _ota.downloading ? null : _downloadActionsBuild,
                icon: const Icon(Icons.downloading),
                label: const Text('Baixar / instalar APK do último Build'),
                style: FilledButton.styleFrom(backgroundColor: _purple),
              ),
            ],
            if (_ota.error != null)
              Padding(padding: const EdgeInsets.only(top: 6),
                child: Text(_ota.error!, style: const TextStyle(color: Color(0xFFFF6475), fontSize: 11))),
            if (_ota.downloading) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: _ota.progress == 0 ? null : _ota.progress, color: _cyan),
            ],
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(
                onPressed: _ota.checking ? null : _ota.checkForUpdate,
                child: const Text('Verificar release'),
              ),
              FilledButton.icon(
                onPressed: _ota.downloading ? null : _ota.downloadAndInstall,
                icon: const Icon(Icons.download),
                label: const Text('Baixar / instalar APK'),
                style: FilledButton.styleFrom(backgroundColor: _purple),
              ),
            ]),
          ],
        ),
      )),
      _panelCard(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DESPACHANTE DE IA // GITHUB ISSUES',
            style: TextStyle(color: _cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 10),
          TextField(
            controller: _token,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'GitHub Personal Access Token',
              helperText: 'Permissões: Issues, Contents e Actions (leitura/escrita conforme a operação).',
              helperStyle: TextStyle(color: Colors.white38, fontSize: 10),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: _saveToken, child: const Text('Salvar token localmente')),
          ),
          TextField(
            controller: _prompt,
            minLines: 3,
            maxLines: 7,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Ordem para a IA',
              hintText: 'Descreva a tarefa de desenvolvimento...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _sendingIssue ? null : _dispatchIssue,
              icon: const Icon(Icons.send),
              label: Text(_sendingIssue ? 'Enviando...' : 'Criar Issue ai-task'),
            ),
          ),
        ],
      )),
      _panelCard(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('HISTÓRICO // ÚLTIMAS 5 ORDENS', style: TextStyle(color: _cyan, fontWeight: FontWeight.bold, fontSize: 11))),
            IconButton(onPressed: _loadingIssues ? null : _loadIssues, icon: const Icon(Icons.refresh, color: _cyan)),
          ]),
          if (_loadingIssues) const LinearProgressIndicator(color: _cyan),
          if (_issues.isEmpty && !_loadingIssues)
            const Text('Nenhuma Issue ai-task encontrada.', style: TextStyle(color: Colors.white54, fontSize: 11)),
          for (final issue in _issues)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(issue['title'] as String? ?? 'Ordem sem título', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12)),
              subtitle: Text('#' + (issue['number']?.toString() ?? '') + ' • ' + (issue['created_at']?.toString() ?? ''), style: const TextStyle(color: Colors.white54, fontSize: 9)),
              trailing: Chip(
                visualDensity: VisualDensity.compact,
                label: Text(issue['state'] == 'closed' ? 'CONCLUÍDA' : 'ABERTA / EM EXECUÇÃO', style: const TextStyle(fontSize: 8, color: Colors.white)),
                backgroundColor: issue['state'] == 'closed' ? const Color(0xFF176B52) : const Color(0xFF493078),
                side: BorderSide.none,
              ),
              onTap: () => _selectCommand('gh issue view ' + issue['number'].toString() + ' --repo ' + _repo + ' --web'),
            ),
        ],
      )),
    ],
  );
  Widget _liveStorePanel() {
    final store = ref.watch(storeProvider);
    final selected = store.catalogProducts.firstWhere((item) => item.id == _selectedProductId, orElse: () => store.catalogProducts.first);
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        _panelCard(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('LIVE STORE EDITOR // CONFIGURAÇÃO VISUAL', style: TextStyle(color: _cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 10),
          TextField(controller: _bannerTitle, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Título do banner promocional')),
          TextField(controller: _bannerSubtitle, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Subtítulo do banner')),
          TextField(controller: _announcement, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Aviso da loja')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _selectedAccent,
            decoration: const InputDecoration(labelText: 'Cor de destaque'),
            items: const [
              DropdownMenuItem(value: '#00F5D4', child: Text('Ciano Neon')),
              DropdownMenuItem(value: '#8B5CF6', child: Text('Roxo Elétrico')),
              DropdownMenuItem(value: '#10B981', child: Text('Verde Esmeralda')),
              DropdownMenuItem(value: '#D6AD55', child: Text('Dourado')),
            ],
            onChanged: (value) { if (value != null) setState(() => _selectedAccent = value); },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Modo manutenção', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Substitui a vitrine por aviso de manutenção.', style: TextStyle(color: Colors.white54, fontSize: 10)),
            value: store.maintenanceMode, activeColor: _cyan,
            onChanged: (value) => store.setMaintenanceMode(value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Frete grátis relâmpago', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Zera o frete no cálculo do carrinho.', style: TextStyle(color: Colors.white54, fontSize: 10)),
            value: store.flashFreeShipping, activeColor: _cyan,
            onChanged: (value) => store.setFlashFreeShipping(value),
          ),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: _saveLiveConfig,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Aplicar / publicar configuração ao vivo'),
          )),
          const SizedBox(height: 10),
          TextField(
            controller: _adminApiKey,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Chave ADMIN_API_KEY do backend',
              helperText: 'Chave privada do serviço Render; nunca coloque essa chave no repositório.',
              helperStyle: TextStyle(color: Colors.white38, fontSize: 9),
            ),
          ),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: _publishBackendState,
            icon: const Icon(Icons.cloud_sync),
            label: const Text('Publicar estado global no backend'),
          )),
          const SizedBox(height: 4),
          Text(_hotUi.lastError ?? 'Clientes sincronizam sem token; somente a administração exige chave.', style: const TextStyle(color: Colors.white38, fontSize: 9)),
        ])),
        _panelCard(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('CUPONS // GERENCIAMENTO', style: TextStyle(color: _cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _couponCode, textCapitalization: TextCapitalization.characters, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Código'))),
            const SizedBox(width: 8),
            SizedBox(width: 86, child: TextField(controller: _couponPercent, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: '%'))),
          ]),
          Align(alignment: Alignment.centerRight, child: FilledButton.tonalIcon(onPressed: _saveCoupon, icon: const Icon(Icons.add), label: const Text('Criar / ativar'))),
          for (final entry in store.coupons.entries)
            ListTile(
              dense: true, contentPadding: EdgeInsets.zero,
              title: Text(entry.key, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: Text(entry.value > 0 ? entry.value.toString() + '% de desconto' : 'R\$ ' + (-entry.value).toString() + ',00 de desconto acima de R\$ 200', style: const TextStyle(color: Colors.white54, fontSize: 10)),
              trailing: IconButton(
                onPressed: entry.key == 'BUCKT10' || entry.key == 'JRAVIP' ? null : () => _removeCoupon(entry.key),
                icon: const Icon(Icons.delete_outline, color: Color(0xFFFF6475)),
              ),
            ),
        ])),
        _panelCard(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('CATÁLOGO // PREÇO E ESTOQUE', style: TextStyle(color: _cyan, fontWeight: FontWeight.bold, fontSize: 11)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedProductId,
            decoration: const InputDecoration(labelText: 'Produto'),
            items: store.catalogProducts.where((item) => !item.id.startsWith('seller-')).map((item) => DropdownMenuItem(value: item.id, child: Text(item.name, overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (id) {
              if (id == null) return;
              final product = store.catalogProducts.firstWhere((item) => item.id == id);
              setState(() { _selectedProductId = id; _productPrice.text = product.price.toStringAsFixed(2); _productStock.text = product.stock.toString(); });
            },
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _productPrice, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Preço (R\$)'))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _productStock, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Estoque'))),
          ]),
          Text('ID: ' + selected.id + ' • estoque atual: ' + selected.stock.toString(), style: const TextStyle(color: Colors.white38, fontSize: 9)),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _saveProduct, icon: const Icon(Icons.save), label: const Text('Salvar preço e estoque'))),
          const Text('Alterações persistem neste aparelho e atualizam os produtos usados na vitrine e no carrinho.', style: TextStyle(color: Colors.white38, fontSize: 9)),
        ])),
      ],
    );
  }
}

class _QuickCommand {
  const _QuickCommand(this.title, this.tag, this.command, this.icon);
  final String title;
  final String tag;
  final String command;
  final IconData icon;
}

class _MenuCommand {
  const _MenuCommand(this.title, this.description, this.command, this.icon);
  final String title;
  final String description;
  final String command;
  final IconData icon;
}