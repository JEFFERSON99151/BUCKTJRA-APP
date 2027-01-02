import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/hot_ui_service.dart';
import '../../../services/termux_bridge_service.dart';
import '../../admin/presentation/admin_page.dart';

import '../../../core/models/product.dart';
import '../../../core/state/store_controller.dart';
import 'product_color_showcase.dart';
import 'product_image.dart';
import '../../cart/presentation/cart_page.dart';
import '../../account/presentation/account_pages.dart';
import '../../seller/presentation/seller_page.dart';
import '../../ai_concierge/presentation/copilot_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../../prime_feature_pages.dart';

class StoreShell extends ConsumerStatefulWidget {
  const StoreShell({super.key});
  @override ConsumerState<StoreShell> createState() => _StoreShellState();
}
class _StoreShellState extends ConsumerState<StoreShell> {
  int tab = 0;
  int _logoTaps = 0;
  DateTime? _lastLogoTap;
  final _bridge = TermuxBridgeService();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bridge.autoStart());
  }
  void _onLogoTap() {
    final now = DateTime.now();
    if (_lastLogoTap == null || now.difference(_lastLogoTap!) > const Duration(seconds: 2)) _logoTaps = 0;
    _lastLogoTap = now;
    _logoTaps++;
    if (_logoTaps >= 3) {
      _logoTaps = 0;
      _showAdminPassword();
    }
  }
  Future<void> _showAdminPassword() async {
    final controller = TextEditingController();
    var invalid = false;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Acesso restrito'),
          content: TextField(
            controller: controller,
            autofocus: true,
            obscureText: true,
            maxLength: 10,
            decoration: InputDecoration(labelText: 'Senha de administrador', errorText: invalid ? 'Senha incorreta' : null),
            onSubmitted: (value) {
              if (value == 'jeffx7@') { Navigator.pop(dialogContext, true); }
              else { setDialogState(() => invalid = true); }
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () {
              if (controller.text == 'jeffx7@') Navigator.pop(dialogContext, true);
              else setDialogState(() => invalid = true);
            }, child: const Text('Entrar')),
          ],
        ),
      ),
    );
    controller.dispose();
    if (accepted == true && mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPage()));
    }
  }
  void go(int index) { ref.read(storeProvider).feedback('menu.wav'); setState(() => tab = index); }
  Widget _menuItem(IconData icon, String label, VoidCallback onTap) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        dense: true,
        onTap: () {
          ref.read(storeProvider).feedback('menu.wav');
          onTap();
        },
      );

  @override Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    final pages = [HomePage(onCategory: (c) => Navigator.push(context, MaterialPageRoute(builder: (_) => CatalogPage(category: c)))), const CatalogPage(), const CartPage(), const AccountPage()];
        return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF17132B), Color(0xFF493078)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.blur_on, color: Color(0xFFD1C4FF), size: 34),
                    SizedBox(height: 12),
                    Text('BUCKTJRA', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    SizedBox(height: 4),
                    Text('MEGA MENU ORBITAL', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.5)),
                  ],
                ),
              ),
              _menuItem(Icons.home_outlined, 'Início', () { Navigator.pop(context); go(0); }),
              _menuItem(Icons.grid_view_rounded, 'Vitrine de produtos', () { Navigator.pop(context); go(1); }),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text('DEPARTAMENTOS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey)),
              ),
              ...['Eletrônicos', 'Casa', 'Moda', 'Esportes', 'Acessórios'].map((category) =>
                _menuItem(Icons.chevron_right, category, () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => CatalogPage(category: category)));
                })),
              const Divider(height: 24),
              _menuItem(Icons.shopping_bag_outlined, 'Carrinho / Checkout expresso', () { Navigator.pop(context); go(2); }),
              _menuItem(Icons.store_mall_directory_outlined, 'Seller Hub', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerPrimePage()));
              }),
              _menuItem(Icons.map_outlined, 'GPS Tático / Mapas HD', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const NavigationPrimePage()));
              }),
              _menuItem(Icons.auto_awesome, 'BUCKTJRA Copilot', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CopilotPage()));
              }),
              _menuItem(Icons.local_shipping_outlined, 'Meus pedidos', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersPage()));
              }),
              _menuItem(Icons.person_outline, 'Minha conta', () { Navigator.pop(context); go(3); }),
              _menuItem(Icons.settings_outlined, 'Configurações', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage()));
              }),
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text('Desenvolvido por Jefferson Rhuan de Andrade', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.grey)),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(title: GestureDetector(onTap: _onLogoTap, child: const Text('BUCKTJRA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2))), actions: [
        IconButton(tooltip: 'Buscar produtos', onPressed: () { store.feedback(); showSearch(context: context, delegate: ProductSearch(items: store.catalogProducts)); }, icon: const Icon(Icons.search)),
        IconButton(tooltip: 'Configurações', onPressed: () { store.feedback(); Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())); }, icon: const Icon(Icons.settings_outlined)),
      ]),
      body: store.maintenanceMode ? const _MaintenanceScreen() : IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: go, destinations: const [
        NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Início'),
        NavigationDestination(icon: Icon(Icons.grid_view), label: 'Categorias'),
        NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), label: 'Carrinho'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Conta'),
      ]),
    );
  }
}

class _MaintenanceScreen extends StatelessWidget {
  const _MaintenanceScreen();
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.construction_rounded, size: 54, color: Color(0xFF8B5CF6)),
        SizedBox(height: 16),
        Text('LOJA EM MANUTENÇÃO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
        SizedBox(height: 8),
        Text('Estamos preparando melhorias. Volte em instantes.', textAlign: TextAlign.center),
        SizedBox(height: 28),
        Text('Desenvolvido por Jefferson Rhuan de Andrade', style: TextStyle(fontSize: 10, color: Colors.grey)),
      ]),
    ),
  );
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, required this.onCategory});

  final ValueChanged<String> onCategory;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final HotUiService _hotUi = HotUiService();
  @override
  void initState() {
    super.initState();
    _hotUi.initialize();
  }
  @override
  void dispose() {
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    const categories = ['Eletrônicos', 'Casa', 'Moda', 'Esportes', 'Acessórios'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AnimatedBuilder(
          animation: _hotUi,
          builder: (context, _) {
            final config = _hotUi.config;
            if (config.bannerTitle.isEmpty && config.announcement.isEmpty && config.discountPercent == 0) return const SizedBox.shrink();
            return Card(
              color: config.accentColor.withOpacity(0.13),
              shape: RoundedRectangleBorder(side: BorderSide(color: config.accentColor.withOpacity(0.7)), borderRadius: BorderRadius.circular(16)),
              child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (config.bannerTitle.isNotEmpty) Text(config.bannerTitle, style: TextStyle(color: config.accentColor, fontWeight: FontWeight.w900)),
                if (config.bannerSubtitle.isNotEmpty) Text(config.bannerSubtitle),
                if (config.announcement.isNotEmpty) Text(config.announcement),
                if (config.discountPercent > 0) Text('DESCONTO RELÂMPAGO: ' + config.discountPercent.toString() + '%', style: TextStyle(color: config.accentColor, fontWeight: FontWeight.bold)),
                if (config.freeShipping) Text('FRETE GRÁTIS RELÂMPAGO ATIVO', style: TextStyle(color: config.accentColor, fontWeight: FontWeight.w900)),
                Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: _hotUi.isSyncing ? null : _hotUi.synchronize, icon: const Icon(Icons.sync), label: Text(_hotUi.isSyncing ? 'Sincronizando...' : 'Sincronizar agora'))),
                if (_hotUi.lastError != null) Text('Configuração em cache: ' + _hotUi.lastError!, style: const TextStyle(fontSize: 10, color: Colors.white54)),
              ])),
            );
          },
        ),
        _HeroCarousel(
          items: store.catalogProducts,
          onOpenProduct: (product) {
            store.feedback('menu.wav');
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProductPage(product: product)),
            );
          },
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Departamentos'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: categories
              .map(
                (category) => ActionChip(
                  label: Text(category),
                  onPressed: () {
                    store.feedback();
                    widget.onCategory(category);
                  },
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 24),
        _SectionTitle(
          'Destaques',
          action: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CatalogPage()),
            ),
            child: const Text('Ver todos'),
          ),
        ),
        ProductGrid(items: store.catalogProducts.take(6).toList()),
        const SizedBox(height: 18),
        Card(
          child: ListTile(
            leading: const Icon(Icons.auto_awesome),
            title: const Text('BUCKTJRA Copilot'),
            subtitle: const Text('Tire dúvidas e encontre produtos.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CopilotPage()),
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.local_shipping_outlined),
            title: const Text('Acompanhe pedidos'),
            subtitle: const Text('Consulte os pedidos gerados neste aparelho.'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrdersPage()),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Center(
          child: Text(
            'Desenvolvido por Jefferson Rhuan de Andrade',
            style: TextStyle(fontSize: 11, color: Colors.white54),
          ),
        ),
      ],
    );
  }
}

class _HeroCampaign {
  const _HeroCampaign({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.buttonLabel,
  });

  final String badge;
  final String title;
  final String subtitle;
  final String category;
  final String buttonLabel;
}

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.items, required this.onOpenProduct});

  final List<Product> items;
  final ValueChanged<Product> onOpenProduct;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  static const _campaigns = <_HeroCampaign>[
    _HeroCampaign(
      badge: 'COLEÇÃO 3D EXCLUSIVA',
      title: 'Tecnologia & estilo em destaque',
      subtitle: 'Descubra produtos que combinam inovação e personalidade.',
      category: 'Eletrônicos',
      buttonLabel: 'Explorar tecnologia',
    ),
    _HeroCampaign(
      badge: 'FRETE GRÁTIS BRASIL',
      title: 'Mais praticidade para sua rotina',
      subtitle: 'Encontre soluções inteligentes para casa e dia a dia.',
      category: 'Casa',
      buttonLabel: 'Ver novidades para casa',
    ),
    _HeroCampaign(
      badge: 'ESTILO QUE MARCA',
      title: 'Seu estilo, suas escolhas',
      subtitle: 'Peças e acessórios para acompanhar seu ritmo.',
      category: 'Moda',
      buttonLabel: 'Descobrir coleção',
    ),
    _HeroCampaign(
      badge: 'OFERTAS EM MOVIMENTO',
      title: 'Prepare-se para ir mais longe',
      subtitle: 'Confira itens selecionados para sua próxima atividade.',
      category: 'Esportes',
      buttonLabel: 'Explorar esportes',
    ),
    _HeroCampaign(
      badge: 'SELEÇÃO ESPECIAL',
      title: 'Detalhes que fazem diferença',
      subtitle: 'Conheça acessórios funcionais para todos os momentos.',
      category: 'Acessórios',
      buttonLabel: 'Ver acessórios',
    ),
  ];

  final PageController _pageController = PageController();
  Timer? _autoPlayTimer;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_activeIndex + 1) % _campaigns.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Product _featuredProduct(_HeroCampaign campaign) {
    return widget.items.firstWhere(
      (product) => product.category == campaign.category,
      orElse: () => widget.items.first,
    );
  }

  void _openCampaign(_HeroCampaign campaign) {
    widget.onOpenProduct(_featuredProduct(campaign));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 258,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _campaigns.length,
            onPageChanged: (index) => setState(() => _activeIndex = index),
            itemBuilder: (context, index) {
              final campaign = _campaigns[index];
              final product = _featuredProduct(campaign);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/banners/promo_0${index + 1}.webp',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return DecoratedBox(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF100D20),
                                  Color(0xFF35205F),
                                  Color(0xFF101B36),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: 12,
                                  top: 24,
                                  bottom: 24,
                                ),
                                child: SizedBox(
                                  width: 142,
                                  child: ProductImage(
                                    product: product,
                                    borderRadius: 18,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Color(0xE8100D20),
                              Color(0xB8100D20),
                              Color(0x55100D20),
                            ],
                            stops: [0, 0.62, 1],
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _openCampaign(campaign),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFD36B)
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(7),
                                      border: Border.all(
                                        color: const Color(0xFFFFD36B),
                                        width: 1,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x55FFD36B),
                                          blurRadius: 12,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      campaign.badge,
                                      style: const TextStyle(
                                        color: Color(0xFFFFD36B),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.05,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 245),
                                    child: Text(
                                      campaign.title,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 25,
                                        height: 1.06,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.55,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black54,
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 245),
                                    child: Text(
                                      campaign.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFE1DDED),
                                        fontSize: 11,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFFD36B),
                                            Color(0xFFD6AD55),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(9),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x55D6AD55),
                                            blurRadius: 12,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 13,
                                          vertical: 9,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              campaign.buttonLabel,
                                              style: const TextStyle(
                                                color: Color(0xFF211707),
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(width: 7),
                                            const Icon(
                                              Icons.arrow_forward_rounded,
                                              color: Color(0xFF211707),
                                              size: 14,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List<Widget>.generate(_campaigns.length, (index) {
            final isActive = index == _activeIndex;
            return GestureDetector(
              onTap: () => _pageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeInOut,
                width: isActive ? 23 : 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFFD6AD55)
                      : Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isActive
                      ? const [
                          BoxShadow(
                            color: Color(0x66D6AD55),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.title, required this.subtitle, required this.tag, required this.onTap});
  final String title, subtitle, tag; final VoidCallback onTap;
  @override Widget build(BuildContext context) => Card(clipBehavior: Clip.antiAlias, child: InkWell(onTap: onTap, child: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF17132B),Color(0xFF35205F),Color(0xFF101B36)], begin: Alignment.topLeft, end: Alignment.bottomRight)), padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
    Text(tag, style: const TextStyle(color: Color(0xFFD1C4FF), letterSpacing: 1.4, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12), Text(title, style: const TextStyle(fontSize: 27, height: 1.1, fontWeight: FontWeight.w900, color: Colors.white)),
    const SizedBox(height: 8), Text(subtitle, style: const TextStyle(color: Colors.white70)), const SizedBox(height: 8), const Align(alignment: Alignment.centerRight, child: Icon(Icons.arrow_forward, color: Colors.white)),
  ]))));
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.action}); final String text; final Widget? action;
  @override Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), if (action != null) action!]);
}

class ProductCard extends ConsumerWidget {
  const ProductCard({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          ref.read(storeProvider).feedback();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProductPage(product: product)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ProductImage(product: product, showDiscount: true),
              ),
              const SizedBox(height: 7),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                '★ ${product.rating.toStringAsFixed(1)}  •  ${product.category}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 3),
              Text(
                'R\$ ${product.price.toStringAsFixed(2).replaceAll('.', ',')}',
                maxLines: 1,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              Text(
                product.stock > 0 ? 'Estoque: ${product.stock}' : 'ESGOTADO',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  color: product.stock > 0 ? Colors.white54 : Colors.redAccent,
                ),
              ),
              Text(
                'R\$ ${product.oldPrice.toStringAsFixed(2).replaceAll('.', ',')}',
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 11,
                  decoration: TextDecoration.lineThrough,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductGrid extends ConsumerWidget {
  const ProductGrid({super.key, required this.items});
  final List<Product> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: .64,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) => ProductCard(product: items[index]),
    );
  }
}

class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key, this.category}); final String? category;
  @override ConsumerState<CatalogPage> createState() => _CatalogPageState();
}
class _CatalogPageState extends ConsumerState<CatalogPage> {
  String category = 'Todos', query = '';
  final TextEditingController _minPrice = TextEditingController();
  final TextEditingController _maxPrice = TextEditingController();
  double? minPrice;
  double? maxPrice;
  String quickRange = 'Qualquer preço';
  @override void initState() { super.initState(); category = widget.category ?? 'Todos'; }
  @override void dispose() { _minPrice.dispose(); _maxPrice.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    final items = store.catalogProducts.where((p) =>
      (category == 'Todos' || p.category == category) &&
      ('${p.name} ${p.category} ${p.description}'.toLowerCase().contains(query.toLowerCase())) &&
      (minPrice == null || p.price >= minPrice!) &&
      (maxPrice == null || p.price <= maxPrice!)
    ).toList();
    return Scaffold(appBar: AppBar(title: const Text('Catálogo')), body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar no catálogo', border: OutlineInputBorder()), onChanged: (v) => setState(() => query = v))),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Align(alignment: Alignment.centerLeft, child: Text('Faixa de preço', style: TextStyle(fontWeight: FontWeight.w700))),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final range in <String>['Qualquer preço', 'Até R\$ 100', 'R\$ 100–250', 'R\$ 250–500', 'Acima de R\$ 500'])
                ChoiceChip(label: Text(range), selected: quickRange == range, onSelected: (_) => setState(() {
                  quickRange = range;
                  switch (range) {
                    case 'Até R\$ 100': minPrice = null; maxPrice = 100; break;
                    case 'R\$ 100–250': minPrice = 100; maxPrice = 250; break;
                    case 'R\$ 250–500': minPrice = 250; maxPrice = 500; break;
                    case 'Acima de R\$ 500': minPrice = 500; maxPrice = null; break;
                    default: minPrice = null; maxPrice = null;
                  }
                  _minPrice.text = minPrice?.toStringAsFixed(2) ?? '';
                  _maxPrice.text = maxPrice?.toStringAsFixed(2) ?? '';
                })),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: _minPrice, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Mínimo (R\$)', isDense: true, border: OutlineInputBorder()), onChanged: (value) => setState(() { minPrice = double.tryParse(value.replaceAll(',', '.')); quickRange = 'Personalizado'; }))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _maxPrice, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Máximo (R\$)', isDense: true, border: OutlineInputBorder()), onChanged: (value) => setState(() { maxPrice = double.tryParse(value.replaceAll(',', '.')); quickRange = 'Personalizado'; }))),
            ]),
          ],
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: ['Todos', 'Eletrônicos', 'Casa', 'Moda', 'Esportes', 'Acessórios']
              .map((c) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: category == c,
                      onSelected: (_) => setState(() => category = c),
                    ),
                  ))
              .toList(),
        ),
      ),
      Expanded(
        child: items.isEmpty
            ? const Center(child: Text('Nenhum produto encontrado.'))
            : GridView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: .72,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (_, index) => ProductCard(product: items[index]),
              ),
      ),
    ]));
  }
}

class ProductPage extends ConsumerStatefulWidget {
  const ProductPage({super.key, required this.product}); final Product product;
  @override ConsumerState<ProductPage> createState() => _ProductPageState();
}
class _ProductPageState extends ConsumerState<ProductPage> {
  String variant = '';

  @override
  void initState() {
    super.initState();
    if (widget.product.variants.isNotEmpty) {
      variant = widget.product.variants.first.name;
    }
  }

  Future<void> _chooseVariant(ProductVariant next) async {
    if (variant == next.name) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Showcase de cor',
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) {
        return ProductColorShowcase(
          product: widget.product,
          variant: next,
          previousVariant: widget.product.variantNamed(variant),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
    if (!mounted) return;
    setState(() => variant = next.name);
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    final p = store.catalogProducts.firstWhere((item) => item.id == widget.product.id, orElse: () => widget.product);
    final selectedVariant = p.variantNamed(variant);
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do produto'), actions: [
        IconButton(
          tooltip: store.isFavorite(p) ? 'Remover dos favoritos' : 'Adicionar aos favoritos',
          onPressed: () async {
            await ref.read(storeProvider).toggleFavorite(p);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(store.isFavorite(p) ? 'Produto salvo nos favoritos.' : 'Produto removido dos favoritos.')));
          },
          icon: Icon(store.isFavorite(p) ? Icons.favorite : Icons.favorite_border, color: store.isFavorite(p) ? Colors.redAccent : null),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            height: 270,
            child: ProductImage(
              product: p,
              tint: selectedVariant?.color,
              showDiscount: true,
              borderRadius: 24,
            ),
          ),
          const SizedBox(height: 20),
          Text(p.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFFC857), size: 19),
              Text(' ${p.rating.toStringAsFixed(1)}'),
              if (p.reviewCount > 0) Text('  •  ${p.reviewCount} avaliações', style: Theme.of(context).textTheme.bodySmall),
              Text('  •  ${p.category}', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 10),
          Text('R\$ ${p.price.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          if (p.oldPrice > p.price)
            Text(
              'R\$ ${p.oldPrice.toStringAsFixed(2).replaceAll('.', ',')}',
              style: const TextStyle(color: Colors.grey, decoration: TextDecoration.lineThrough),
            ),
          const SizedBox(height: 4),
          Text(p.stock > 0 ? 'Estoque disponível: ${p.stock}' : 'Produto esgotado', style: TextStyle(color: p.stock > 0 ? Colors.green : Colors.redAccent, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('Simulação de parcelamento: até 10x sem juros', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 16),
          Text(p.description),
          if (p.variants.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text('Escolha a cor', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: p.variants.map((v) {
                final selected = variant == v.name;
                return Expanded(
                  child: Tooltip(
                    message: v.name,
                    child: GestureDetector(
                      onTap: () => _chooseVariant(v),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: v.color,
                            border: Border.all(
                              color: selected ? const Color(0xFFD6AD55) : Theme.of(context).dividerColor,
                              width: selected ? 3 : 1,
                            ),
                            boxShadow: selected ? const [
                              BoxShadow(color: Color(0x55D6AD55), blurRadius: 10, spreadRadius: 1),
                            ] : null,
                          ),
                          child: selected ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Text(selectedVariant?.name ?? 'Selecione uma das cinco cores', style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 22),
          Card(child: ListTile(
            leading: const Icon(Icons.science_outlined),
            title: const Text('Laboratório de Inovação'),
            subtitle: const Text('Raio-X técnico, negociação e cápsula do tempo.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InnovationPrimePage(product: p))),
          )),
          const SizedBox(height: 18),
          const Text('Especificações técnicas', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...p.specifications.map((item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.check, size: 17, color: Color(0xFFD6AD55)),
              const SizedBox(width: 8),
              Expanded(child: Text(item)),
            ]),
          )),
          const SizedBox(height: 22),
          const Text('Frete estimado', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(store.flashFreeShipping ? 'Frete grátis relâmpago ativo para este pedido.' : 'Frete calculado no checkout: grátis a partir de R\$ 199,00; caso contrário, R\$ 19,90.'),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: p.stock <= 0 ? null : () {
              store.add(p, variant);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Adicionado ao carrinho')));
            },
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Adicionar ao Carrinho'),
          ),
          OutlinedButton(
            onPressed: p.stock <= 0 ? null : () {
              store.add(p, variant);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CartPage()));
            },
            child: const Text('Comprar Agora'),
          ),
        ],
      ),
    );
  }
}

class ProductSearch extends SearchDelegate<Product?> {
  ProductSearch({required this.items});
  final List<Product> items;
  @override String get searchFieldLabel=>'Buscar produtos';
  @override List<Widget>? buildActions(BuildContext context)=>[IconButton(onPressed:()=>query='',icon:const Icon(Icons.clear))];
  @override Widget? buildLeading(BuildContext context)=>IconButton(onPressed:()=>close(context,null),icon:const Icon(Icons.arrow_back));
  List<Product> get results=>items.where((p)=>('${p.name} ${p.category} ${p.description}').toLowerCase().contains(query.toLowerCase())).toList();
  @override Widget buildResults(BuildContext context)=>_results(context);
  @override Widget buildSuggestions(BuildContext context)=>_results(context);
  Widget _results(BuildContext context)=>ListView(children:results.map((p)=>ListTile(leading:Icon(p.icon),title:Text(p.name),subtitle:Text('R\$ ${p.price.toStringAsFixed(2)}'),onTap:()=>close(context,p))).toList());
}
