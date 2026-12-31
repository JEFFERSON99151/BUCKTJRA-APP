import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/models/product.dart';
import 'features/storefront/data/catalog.dart';
import 'features/storefront/presentation/product_color_showcase.dart';
import 'features/storefront/presentation/product_image.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: BucktjraApp()));
}

final storeProvider = ChangeNotifierProvider<StoreController>((ref) => StoreController());

class CartLine {
  CartLine(this.product, this.quantity, {this.variant = ''});
  final Product product;
  int quantity;
  final String variant;
}

class StoreController extends ChangeNotifier {
  StoreController() { _load(); }
  final Map<String, CartLine> cart = {};
  final List<Product> sellerProducts = [];
  final List<String> orders = [];
  final AudioPlayer _audio = AudioPlayer();
  ThemeMode themeMode = ThemeMode.dark;
  String themeName = 'Escuro OLED';
  bool sound = true, haptics = true;
  double volume = .45;
  String coupon = '';
  String lastOrder = '';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    themeName = p.getString('theme') ?? 'Escuro OLED';
    for (final savedLine in p.getStringList('cart') ?? const <String>[]) {
      final separator = savedLine.lastIndexOf('|');
      if (separator <= 0) continue;
      final savedKey = savedLine.substring(0, separator);
      final quantity = int.tryParse(savedLine.substring(separator + 1)) ?? 0;
      if (quantity <= 0) continue;
      final idSeparator = savedKey.indexOf(':');
      final productId = idSeparator < 0 ? savedKey : savedKey.substring(0, idSeparator);
      final selectedVariant = idSeparator < 0 ? '' : savedKey.substring(idSeparator + 1);
      Product? product;
      for (final item in products) {
        if (item.id == productId) {
          product = item;
          break;
        }
      }
      if (product != null) {
        cart[savedKey] = CartLine(product, quantity, variant: selectedVariant);
      }
    }
    sound = p.getBool('sound') ?? true;
    haptics = p.getBool('haptics') ?? true;
    volume = p.getDouble('volume') ?? .45;
    themeMode = themeName == 'Claro' ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('theme', themeName);
    await p.setBool('sound', sound);
    await p.setBool('haptics', haptics);
    await p.setDouble('volume', volume);
  }
  Future<void> feedback([String file = 'tap.wav']) async {
    if (haptics) { HapticFeedback.selectionClick(); }
    if (sound) {
      try { await _audio.setVolume(volume); await _audio.play(AssetSource('sounds/$file')); } catch (_) {}
    }
  }
  void add(Product product, [String variant = '']) {
    final key = '${product.id}:$variant';
    if (cart.containsKey(key)) {
      cart[key]!.quantity++;
    } else {
      cart[key] = CartLine(product, 1, variant: variant);
    }
    if (haptics) HapticFeedback.mediumImpact();
    if (sound) {
      _audio.setVolume(volume).then((_) {
        return _audio.play(AssetSource('sounds/cart_add_chime.wav'));
      }).catchError((_) {});
    }
    notifyListeners();
    _persistCart();
  }
  void change(String key, int delta) {
    final line = cart[key];
    if (line == null) { return; }
    line.quantity += delta;
    if (line.quantity <= 0) { cart.remove(key); }
    notifyListeners(); _persistCart();
  }
  Future<void> _persistCart() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('cart', cart.entries.map((e) => '${e.key}|${e.value.quantity}').toList());
  }
  double get subtotal => cart.values.fold(0, (v, l) => v + l.product.price * l.quantity);
  double get discount => coupon == 'BUCKT10' ? subtotal * .10 : coupon == 'JRAVIP' ? (subtotal >= 200 ? 30 : 0) : 0;
  double get shipping => subtotal == 0 || subtotal >= 199 ? 0 : 19.90;
  double get total => (subtotal - discount + shipping).clamp(0, double.infinity).toDouble();
  bool applyCoupon(String value) {
    coupon = value.trim().toUpperCase();
    final ok = coupon == 'BUCKT10' || (coupon == 'JRAVIP' && subtotal >= 200);
    if (!ok) { coupon = ''; }
    notifyListeners(); return ok;
  }
  String checkout() {
    if (cart.isEmpty) { return ''; }
    lastOrder = 'BJR-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    orders.insert(0, lastOrder); cart.clear(); coupon = '';
    notifyListeners(); _persistCart(); feedback('success.wav'); return lastOrder;
  }
  Future<void> setTheme(String value) async {
    themeName = value; themeMode = value == 'Claro' ? ThemeMode.light : ThemeMode.dark;
    await _save(); notifyListeners();
  }
  Future<void> setSound(bool value) async { sound = value; await _save(); notifyListeners(); }
  Future<void> setHaptics(bool value) async { haptics = value; await _save(); notifyListeners(); }
  Future<void> setVolume(double value) async { volume = value; await _save(); notifyListeners(); }
  void addSellerProduct(String name, double price, String category) {
    sellerProducts.add(Product('seller-${DateTime.now().microsecondsSinceEpoch}',name,category,price,price,5,'Produto cadastrado localmente pelo vendedor.',Icons.inventory_2));
    notifyListeners();
  }
  @override
  void dispose() { _audio.dispose(); super.dispose(); }
}

class BucktjraApp extends ConsumerWidget {
  const BucktjraApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final cs = store.themeName == 'Ouro Executivo'
        ? const ColorScheme.dark(primary: Color(0xFFD6AD55), secondary: Color(0xFFE8C979), surface: Color(0xFF17130B))
        : store.themeName == 'Neon Cyber'
            ? const ColorScheme.dark(primary: Color(0xFF00E5FF), secondary: Color(0xFFFF2BD6), surface: Color(0xFF080D18))
            : ColorScheme.fromSeed(seedColor: const Color(0xFF8B5CF6), brightness: store.themeMode == ThemeMode.light ? Brightness.light : Brightness.dark);
    return MaterialApp(
      title: 'BUCKTJRA', debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: cs, scaffoldBackgroundColor: store.themeMode == ThemeMode.light ? null : const Color(0xFF090A10)),
      home: const StoreShell(),
    );
  }
}

class StoreShell extends ConsumerStatefulWidget {
  const StoreShell({super.key});
  @override ConsumerState<StoreShell> createState() => _StoreShellState();
}
class _StoreShellState extends ConsumerState<StoreShell> {
  int tab = 0;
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
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerPage()));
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
      appBar: AppBar(title: const Text('BUCKTJRA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)), actions: [
        IconButton(tooltip: 'Buscar produtos', onPressed: () { store.feedback(); showSearch(context: context, delegate: ProductSearch()); }, icon: const Icon(Icons.search)),
        IconButton(tooltip: 'Configurações', onPressed: () { store.feedback(); Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())); }, icon: const Icon(Icons.settings_outlined)),
      ]),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: go, destinations: const [
        NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Início'),
        NavigationDestination(icon: Icon(Icons.grid_view), label: 'Categorias'),
        NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), label: 'Carrinho'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Conta'),
      ]),
    );
  }
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.onCategory});
  final ValueChanged<String> onCategory;
  @override Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final cats = ['Eletrônicos','Casa','Moda','Esportes','Acessórios'];
    return ListView(padding: const EdgeInsets.all(16), children: [
      SizedBox(height: 220, child: PageView(children: [
        _HeroCard(title: 'Descubra sua próxima escolha', subtitle: 'Tecnologia, moda e estilo em um só lugar.', tag: 'BUCKTJRA • NOVA TEMPORADA', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogPage()))),
        _HeroCard(title: 'Ofertas para sua rotina', subtitle: 'Explore produtos selecionados.', tag: 'OFERTAS EM DESTAQUE', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogPage()))),
        _HeroCard(title: 'Seu próximo favorito', subtitle: 'Encontre algo que combina com você.', tag: 'EXPLORE A LOJA', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogPage()))),
      ])),
      const SizedBox(height: 24),
      const _SectionTitle('Departamentos'),
      Wrap(spacing: 8, runSpacing: 8, children: cats.map((c) => ActionChip(label: Text(c), onPressed: () { store.feedback(); onCategory(c); })).toList()),
      const SizedBox(height: 24),
      _SectionTitle('Destaques', action: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogPage())), child: const Text('Ver todos'))),
      ProductGrid(items: products.take(6).toList()),
      const SizedBox(height: 18),
      Card(child: ListTile(leading: const Icon(Icons.auto_awesome), title: const Text('BUCKTJRA Copilot'), subtitle: const Text('Tire dúvidas e encontre produtos.'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CopilotPage())))),
      Card(child: ListTile(leading: const Icon(Icons.local_shipping_outlined), title: const Text('Acompanhe pedidos'), subtitle: const Text('Consulte os pedidos gerados neste aparelho.'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersPage())))),
      const SizedBox(height: 24),
      const Center(child: Text('Desenvolvido por Jefferson Rhuan de Andrade', style: TextStyle(fontSize: 11, color: Colors.white54))),
    ]);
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

class ProductGrid extends ConsumerWidget {
  const ProductGrid({super.key, required this.items}); final List<Product> items;
  @override Widget build(BuildContext context, WidgetRef ref) => GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: items.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .72, crossAxisSpacing: 12, mainAxisSpacing: 12), itemBuilder: (context, i) {
    final p = items[i]; return Card(clipBehavior: Clip.antiAlias, child: InkWell(onTap: () { ref.read(storeProvider).feedback(); Navigator.push(context, MaterialPageRoute(builder: (_) => ProductPage(product: p))); }, child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: ProductImage(product: p, showDiscount: true)),
      Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      Text('★ ${p.rating.toStringAsFixed(1)}  •  ${p.category}', style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4), Text('R\$ ${p.price.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      Text('R\$ ${p.oldPrice.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 11, decoration: TextDecoration.lineThrough, color: Colors.grey)),
    ]))));
  });
}

class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key, this.category}); final String? category;
  @override ConsumerState<CatalogPage> createState() => _CatalogPageState();
}
class _CatalogPageState extends ConsumerState<CatalogPage> {
  String category = 'Todos', query = '';
  @override void initState() { super.initState(); category = widget.category ?? 'Todos'; }
  @override Widget build(BuildContext context) {
    final items = [...products, ...ref.watch(storeProvider).sellerProducts].where((p) => (category == 'Todos' || p.category == category) && ('${p.name} ${p.category} ${p.description}'.toLowerCase().contains(query.toLowerCase()))).toList();
    return Scaffold(appBar: AppBar(title: const Text('Catálogo')), body: Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar no catálogo', border: OutlineInputBorder()), onChanged: (v) => setState(() => query = v))),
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
      Expanded(child: items.isEmpty ? const Center(child: Text('Nenhum produto encontrado.')) : GridView.builder(padding: const EdgeInsets.all(12), itemCount: items.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .72, crossAxisSpacing: 12, mainAxisSpacing: 12), itemBuilder: (_, i) => ProductGrid(items: [items[i]]))),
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
        return ProductColorShowcase(product: widget.product, variant: next);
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
    final p = widget.product;
    final store = ref.watch(storeProvider);
    final selectedVariant = p.variantNamed(variant);
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do produto')),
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
          const Text('Frete calculado no checkout: grátis a partir de R\$ 199,00; caso contrário, R\$ 19,90.'),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              store.add(p, variant);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Adicionado ao carrinho')));
            },
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Adicionar ao Carrinho'),
          ),
          OutlinedButton(
            onPressed: () {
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

class CartPage extends ConsumerWidget {
  const CartPage({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(storeProvider);
    return Scaffold(appBar: AppBar(title: const Text('Carrinho')), body: s.cart.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.shopping_cart_outlined,size:60), const Text('Seu carrinho está vazio.'), FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CatalogPage())), child: const Text('Explorar catálogo'))])) : ListView(padding: const EdgeInsets.all(16), children: [
      ...s.cart.entries.map((e) => Card(child: ListTile(
        leading: SizedBox(
          width: 58,
          height: 58,
          child: ProductImage(
            product: e.value.product,
            tint: e.value.product.variantNamed(e.value.variant)?.color,
            showDiscount: false,
            borderRadius: 10,
          ),
        ),
        title: Text(e.value.product.name),
        subtitle: Text('R\$ ${e.value.product.price.toStringAsFixed(2)} • ${e.value.variant.isEmpty ? 'Padrão' : e.value.variant}'),
        trailing: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          IconButton(onPressed: () => s.change(e.key,-1), icon: const Icon(Icons.remove_circle_outline)),
          Text('${e.value.quantity}'),
          IconButton(onPressed: () => s.change(e.key,1), icon: const Icon(Icons.add_circle_outline)),
        ]),
      ))),
      const SizedBox(height: 16), _MoneyRow('Subtotal',s.subtotal), _MoneyRow('Frete',s.shipping), _MoneyRow('Desconto',s.discount),
      Text('Cupom',style: Theme.of(context).textTheme.titleMedium), Row(children: [Expanded(child: TextField(decoration: const InputDecoration(hintText: 'BUCKT10 ou JRAVIP'), onChanged: (v) => s.coupon = v.toUpperCase())), TextButton(onPressed: () { final ok = s.applyCoupon(s.coupon); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Cupom aplicado' : 'Cupom inválido ou não elegível'))); }, child: const Text('Aplicar'))]),
      const Divider(), _MoneyRow('Total',s.total,bold:true),
      FilledButton(onPressed: () { final id = s.checkout(); if (id.isNotEmpty) { showDialog(context: context,builder: (_) => AlertDialog(title: const Text('Pedido registrado'),content: Text('Código local: $id\nEste registro não é um código de transportadora nem confirma pagamento.'),actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersPage())); },child: const Text('Acompanhar'))])); } }, child: const Text('Finalizar pedido (simulação local)')),
    ]));
  }
}
class _MoneyRow extends StatelessWidget { const _MoneyRow(this.label,this.value,{this.bold=false}); final String label; final double value; final bool bold; @override Widget build(BuildContext context)=>Padding(padding: const EdgeInsets.symmetric(vertical:5),child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children:[Text(label,style: TextStyle(fontWeight:bold?FontWeight.bold:null)),Text('R\$ ${value.toStringAsFixed(2).replaceAll('.',',')}',style:TextStyle(fontWeight:bold?FontWeight.w900:null))])); }

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) => ListView(padding: const EdgeInsets.all(16), children: [
    const ListTile(leading: CircleAvatar(child: Icon(Icons.person)),title: Text('Minha conta'),subtitle: Text('Área local do aplicativo')),
    Card(child: ListTile(leading: const Icon(Icons.store_mall_directory),title: const Text('Seller Hub'),subtitle: const Text('Cadastrar produtos e consultar catálogo local'),onTap: () => Navigator.push(context,MaterialPageRoute(builder: (_) => const SellerPage())))),
    Card(child: ListTile(leading: const Icon(Icons.local_shipping),title: const Text('Acompanhe pedidos'),onTap: () => Navigator.push(context,MaterialPageRoute(builder: (_) => const OrdersPage())))),
    Card(child: ListTile(leading: const Icon(Icons.settings),title: const Text('Configurações'),onTap: () => Navigator.push(context,MaterialPageRoute(builder: (_) => const SettingsPage())))),
    Card(child: ListTile(leading: const Icon(Icons.support_agent),title: const Text('BUCKTJRA Copilot'),onTap: () => Navigator.push(context,MaterialPageRoute(builder: (_) => const CopilotPage())))),
  ]);
}

class OrdersPage extends ConsumerWidget {
  const OrdersPage({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) { final orders = ref.watch(storeProvider).orders; return Scaffold(appBar: AppBar(title: const Text('Acompanhe pedidos')),body: orders.isEmpty ? const Center(child: Text('Nenhum pedido local registrado.')) : ListView(children: orders.map((id)=>ListTile(leading: const Icon(Icons.local_shipping),title: Text(id),subtitle: const Text('Pedido de demonstração local — sem integração de transportadora.'))).toList())); }
}

class SellerPage extends ConsumerStatefulWidget { const SellerPage({super.key}); @override ConsumerState<SellerPage> createState()=>_SellerPageState(); }
class _SellerPageState extends ConsumerState<SellerPage> {
  final name=TextEditingController(), price=TextEditingController(); String category='Eletrônicos';
  @override void dispose(){name.dispose();price.dispose();super.dispose();}
  @override Widget build(BuildContext context) { final s=ref.watch(storeProvider); return Scaffold(appBar:AppBar(title:const Text('Seller Hub')),body:ListView(padding:const EdgeInsets.all(18),children:[
    TextField(controller:name,decoration:const InputDecoration(labelText:'Nome do produto')),
    TextField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Preço em reais')),
    DropdownButtonFormField<String>(value:category,decoration:const InputDecoration(labelText:'Departamento'),items:['Eletrônicos','Casa','Moda','Esportes','Acessórios'].map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(),onChanged:(v)=>setState(()=>category=v??category)),
    const SizedBox(height:14),FilledButton(onPressed:(){final n=name.text.trim(),p=double.tryParse(price.text.replaceAll(',','.'));if(n.isEmpty||p==null||p<=0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Informe nome e preço válido.')));return;} s.addSellerProduct(n,p,category);name.clear();price.clear();ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Produto adicionado ao catálogo local.')));},child:const Text('Cadastrar produto')),
    const SizedBox(height:22),const Text('Produtos cadastrados nesta sessão',style:TextStyle(fontWeight:FontWeight.bold)),
    ...s.sellerProducts.map((p)=>ListTile(leading:Icon(p.icon),title:Text(p.name),subtitle:Text('R\$ ${p.price.toStringAsFixed(2)} • ${p.category}'))),
    const SizedBox(height:12),const Text('Cadastro e vendas são locais. Publicação, câmera/galeria, gráficos e exportação PDF dependem de backend e módulos adicionais.',style:TextStyle(color:Colors.grey)),
  ]));}
}

class CopilotPage extends StatefulWidget { const CopilotPage({super.key}); @override State<CopilotPage> createState()=>_CopilotPageState(); }
class _CopilotPageState extends State<CopilotPage> {
  final input=TextEditingController(); final messages=<String>['Olá! Sou o BUCKTJRA Copilot local. Pergunte sobre produtos, preços ou cupons.'];
  String answer(String q) {
    final x=q.toLowerCase();
    if(x.contains('cupom')) { return 'Você pode testar BUCKT10 (10% de desconto) ou JRAVIP (R\$ 30 em compras a partir de R\$ 200).'; }
    final found=products.where((p)=>('${p.name} ${p.category} ${p.description}').toLowerCase().contains(x)).toList();
    if(found.isNotEmpty) { return found.take(3).map((p)=>'${p.name}: R\$ ${p.price.toStringAsFixed(2)} — ${p.description}').join('\n'); }
    if(x.contains('fone')||x.contains('áudio')) { return 'Temos Fone Bluetooth Wave por R\$ 129,90 e Caixa de Som Pulse por R\$ 159,90.'; }
    if(x.contains('frete')) { return 'O frete demonstrativo é grátis a partir de R\$ 199; abaixo disso, R\$ 19,90.'; }
    return 'Posso ajudar a encontrar produtos por nome ou departamento e explicar os cupons BUCKT10 e JRAVIP. Esta versão responde localmente, sem IA online.';
  }
  @override void dispose(){input.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('BUCKTJRA Copilot')),body:Column(children:[
    Expanded(child:ListView(padding:const EdgeInsets.all(16),children:messages.map((m)=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Text(m)))).toList())),
    SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:TextField(controller:input,decoration:const InputDecoration(hintText:'Digite sua dúvida...',border:OutlineInputBorder()),onSubmitted:(_) => send())),IconButton(onPressed:send,icon:const Icon(Icons.send))])))
  ]));
  void send(){final q=input.text.trim();if(q.isEmpty) { return; } setState((){messages.add('Você: $q');messages.add('Copilot: ${answer(q)}');input.clear();});}
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override Widget build(BuildContext context,WidgetRef ref){final s=ref.watch(storeProvider);return Scaffold(appBar:AppBar(title:const Text('Configurações')),body:ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Aparência',style:TextStyle(fontWeight:FontWeight.bold)),DropdownButtonFormField<String>(value:s.themeName,items:['Escuro OLED','Claro','Ouro Executivo','Neon Cyber'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v){if(v!=null) { s.setTheme(v); }}),
    SwitchListTile(title:const Text('Efeitos sonoros'),value:s.sound,onChanged:s.setSound),
    ListTile(title:const Text('Volume dos efeitos'),subtitle:Slider(value:s.volume,min:0,max:1,onChanged:s.setVolume)),
    SwitchListTile(title:const Text('Vibração tátil'),value:s.haptics,onChanged:s.setHaptics),
    const Divider(),const Text('Sistema',style:TextStyle(fontWeight:FontWeight.bold)),
    ListTile(leading:const Icon(Icons.cleaning_services),title:const Text('Limpar cache temporário'),subtitle:const Text('Preferências e carrinho não serão apagados.'),onTap:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Não há cache de mídia gerenciado nesta versão.')))),
    ListTile(leading:const Icon(Icons.cloud_done_outlined),title:const Text('Diagnóstico da API'),subtitle:const Text('Backend não configurado nesta compilação.'),onTap:()=>showDialog(context:context,builder:(_)=>const AlertDialog(title:Text('Diagnóstico'),content:Text('Modo local ativo. Nenhum endpoint de API foi configurado.')))),
  ]));}
}

class ProductSearch extends SearchDelegate<Product?> {
  @override String get searchFieldLabel=>'Buscar produtos';
  @override List<Widget>? buildActions(BuildContext context)=>[IconButton(onPressed:()=>query='',icon:const Icon(Icons.clear))];
  @override Widget? buildLeading(BuildContext context)=>IconButton(onPressed:()=>close(context,null),icon:const Icon(Icons.arrow_back));
  List<Product> get results=>products.where((p)=>('${p.name} ${p.category} ${p.description}').toLowerCase().contains(query.toLowerCase())).toList();
  @override Widget buildResults(BuildContext context)=>_results(context);
  @override Widget buildSuggestions(BuildContext context)=>_results(context);
  Widget _results(BuildContext context)=>ListView(children:results.map((p)=>ListTile(leading:Icon(p.icon),title:Text(p.name),subtitle:Text('R\$ ${p.price.toStringAsFixed(2)}'),onTap:()=>close(context,p))).toList());
}
