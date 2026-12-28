import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: BucktjraApp()));
}

class BucktjraApp extends StatelessWidget {
  const BucktjraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BUCKTJRA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF090A10),
      ),
      home: const StoreHomePage(),
    );
  }
}

class StoreHomePage extends StatefulWidget {
  const StoreHomePage({super.key});

  @override
  State<StoreHomePage> createState() => _StoreHomePageState();
}

class _StoreHomePageState extends State<StoreHomePage> {
  int _selectedIndex = 0;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<String> _categories = const [
    'Eletrônicos',
    'Casa',
    'Moda',
    'Esportes',
    'Acessórios',
  ];

  Future<void> _playSfx(String file) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/$file'));
    } catch (_) {
      // Audio is an enhancement; navigation must work if audio is unavailable.
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _homeContent(),
      const _InfoPage(
        title: 'Categorias',
        message: 'Explore departamentos e coleções.',
      ),
      const _InfoPage(
        title: 'Carrinho',
        message: 'Seu carrinho aparecerá aqui.',
      ),
      const _InfoPage(
        title: 'Conta',
        message: 'Entre para acompanhar seus pedidos.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BUCKTJRA',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
        actions: [
          IconButton(
            tooltip: 'Pesquisar',
            onPressed: () {
              _playSfx('tap.wav');
              showSearch(
                context: context,
                delegate: _StoreSearchDelegate(),
              );
            },
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (value) {
          _playSfx('menu.wav');
          setState(() => _selectedIndex = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view),
            label: 'Categorias',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            label: 'Carrinho',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Conta',
          ),
        ],
      ),
    );
  }

  Widget _homeContent() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Container(
          height: 210,
          decoration: BoxDecoration(
            color: const Color(0xFF17132B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white12),
            image: DecorationImage(
              image: ResizeImage(
                const AssetImage('assets/images/bucktjra_hero_4k.webp'),
                width: 1440,
              ),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Color(0x99090A10),
                BlendMode.darken,
              ),
            ),
          ),
          padding: const EdgeInsets.all(22),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'TECNOLOGIA • MODA • ESTILO',
                style: TextStyle(
                  letterSpacing: 1.5,
                  color: Color(0xFFD1C4FF),
                ),
              ),
              SizedBox(height: 14),
              Text(
                'Descubra sua próxima escolha.',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Uma nova experiência de compras começa aqui.',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Departamentos',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _categories
              .map(
                (name) => ActionChip(
                  label: Text(name),
                  onPressed: () {
                    _playSfx('tap.wav');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Departamento: $name')),
                    );
                  },
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 24),
        const Text(
          'Vitrine em preparação',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        const _FeatureTile(
          icon: Icons.bolt,
          title: 'Ofertas em destaque',
          subtitle: 'Espaço preparado para ofertas reais do catálogo.',
        ),
        const _FeatureTile(
          icon: Icons.local_shipping_outlined,
          title: 'Acompanhe pedidos',
          subtitle: 'Rastreamento será conectado à API comercial.',
        ),
        const _FeatureTile(
          icon: Icons.support_agent,
          title: 'BUCKTJRA Copilot',
          subtitle: 'Assistente comercial conectado ao backend.',
        ),
        const SizedBox(height: 30),
        const Center(
          child: Text(
            'Desenvolvido por Jefferson Rhuan de Andrade',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white54,
              letterSpacing: .3,
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xFF141622),
        child: ListTile(
          leading: Icon(icon, color: const Color(0xFFB69CFF)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title: módulo em integração.')),
          ),
        ),
      );
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.layers_outlined, size: 48),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _StoreSearchDelegate extends SearchDelegate<String> {
  @override
  String get searchFieldLabel => 'Buscar produtos';

  @override
  List<Widget>? buildActions(BuildContext context) => [
        IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear)),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        onPressed: () => close(context, ''),
        icon: const Icon(Icons.arrow_back),
      );

  @override
  Widget buildResults(BuildContext context) => Center(
        child: Text(
          query.isEmpty ? 'Digite um produto.' : 'Busca preparada para API: $query',
        ),
      );

  @override
  Widget buildSuggestions(BuildContext context) => const ListTile(
        leading: Icon(Icons.search),
        title: Text('Pesquise no catálogo'),
      );
}
