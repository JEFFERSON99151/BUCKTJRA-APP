import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';
import '../../features/storefront/data/catalog.dart';
import '../../services/local_orders_service.dart';
import '../../services/hot_ui_service.dart';
import '../../services/store_sync_service.dart';

final storeProvider = ChangeNotifierProvider<StoreController>((ref) => StoreController());

class CartLine {
  CartLine(this.product, this.quantity, {this.variant = ''});
  Product product;
  int quantity;
  final String variant;
}

class StoreController extends ChangeNotifier {
  StoreController({bool initializeRemote = true, bool useTransactionalApi = true, bool enableAudio = true})
      : _useTransactionalApi = useTransactionalApi,
        _audio = enableAudio ? AudioPlayer() : null {
    _hotUi.addListener(_syncHotUiFlags);
    if (initializeRemote) {
      _load().then((_) async {
        await _hotUi.initialize();
        await _retryPendingOrders();
        _outboxTimer = Timer.periodic(
          const Duration(seconds: 30),
          (_) => _retryPendingOrders(),
        );
      });
    } else {
      _load();
    }
  }
  final HotUiService _hotUi = HotUiService();
  final bool _useTransactionalApi;

  void _syncHotUiFlags() {
    final config = _hotUi.config;
    var changed = false;
    if (maintenanceMode != config.maintenanceMode || flashFreeShipping != config.freeShipping) {
      maintenanceMode = config.maintenanceMode;
      flashFreeShipping = config.freeShipping;
      changed = true;
    }
    if (coupons.length != config.coupons.length || coupons.entries.any((entry) => config.coupons[entry.key] != entry.value)) {
      coupons..clear()..addAll(config.coupons);
      changed = true;
    }
    for (final entry in config.productOverrides.entries) {
      final index = _catalogProducts.indexWhere((item) => item.id == entry.key);
      if (index < 0) continue;
      final current = _catalogProducts[index];
      final override = entry.value;
      final price = (override['price'] as num?)?.toDouble() ?? current.price;
      final stock = (override['stock'] as num?)?.toInt() ?? current.stock;
      if (price == current.price && stock == current.stock) continue;
      final updated = current.copyWith(price: price, stock: stock);
      _catalogProducts[index] = updated;
      for (final line in cart.values.where((line) => line.product.id == entry.key)) { line.product = updated; }
      changed = true;
    }
    if (changed) notifyListeners();
  }
  final Map<String, CartLine> cart = {};
  final List<Product> sellerProducts = [];
  final List<Product> _catalogProducts = List<Product>.from(products);
  final Map<String, int> coupons = {'BUCKT10': 10, 'JRAVIP': -30};
  bool maintenanceMode = false;
  bool flashFreeShipping = false;
  List<Product> get catalogProducts => List.unmodifiable([..._catalogProducts, ...sellerProducts]);
  final List<LocalOrder> orders = [];
  final AudioPlayer? _audio;
  Timer? _outboxTimer;
  bool _retryingOutbox = false;
  bool _disposed = false;
  ThemeMode themeMode = ThemeMode.dark;
  String themeName = 'Escuro OLED';
  bool sound = true, haptics = true;
  double volume = .45;
  String coupon = '';
  String lastOrder = '';
  final Set<String> favoriteProductIds = <String>{};
  String profileName = '';
  String profileEmail = '';
  String profilePhone = '';
  String profileAddress = '';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    themeName = p.getString('theme') ?? 'Escuro OLED';
    maintenanceMode = p.getBool('store_maintenance_mode') ?? false;
    flashFreeShipping = p.getBool('store_flash_free_shipping') ?? false;
    final savedCoupons = p.getString('store_admin_coupons');
    if (savedCoupons != null) {
      try {
        final decoded = jsonDecode(savedCoupons);
        if (decoded is Map) {
          coupons..clear()..addAll(decoded.map((key, value) => MapEntry(key.toString(), (value as num).toInt())));
        }
      } catch (_) { /* Keep the built-in coupon set if saved data is invalid. */ }
    }
    final savedCatalog = p.getString('store_catalog_overrides');
    if (savedCatalog != null) {
      try {
        final decoded = jsonDecode(savedCatalog);
        if (decoded is List) {
          for (final entry in decoded.whereType<Map>()) {
            final id = entry['id'] as String?;
            final index = _catalogProducts.indexWhere((item) => item.id == id);
            if (index < 0) continue;
            final current = _catalogProducts[index];
            _catalogProducts[index] = current.copyWith(
              price: (entry['price'] as num?)?.toDouble(),
              stock: (entry['stock'] as num?)?.toInt(),
            );
          }
        }
      } catch (_) { /* Keep the bundled catalog if saved data is invalid. */ }
    }
    favoriteProductIds.addAll(p.getStringList('favorite_product_ids') ?? const <String>[]);
    profileName = p.getString('profile_name') ?? '';
    profileEmail = p.getString('profile_email') ?? '';
    profilePhone = p.getString('profile_phone') ?? '';
    profileAddress = p.getString('profile_address') ?? '';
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
      for (final item in _catalogProducts) {
        if (item.id == productId) {
          product = item;
          break;
        }
      }
      if (product != null) {
        cart[savedKey] = CartLine(product, quantity, variant: selectedVariant);
      }
    }
    for (final raw in p.getStringList('local_orders') ?? const <String>[]) {
      try { orders.add(LocalOrder.fromJson(jsonDecode(raw) as Map<String, dynamic>)); } catch (_) { /* Ignore only malformed legacy records. */ }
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
    await p.setStringList('favorite_product_ids', favoriteProductIds.toList()..sort());
    await p.setString('profile_name', profileName);
    await p.setString('profile_email', profileEmail);
    await p.setString('profile_phone', profilePhone);
    await p.setString('profile_address', profileAddress);
    await p.setBool('sound', sound);
    await p.setBool('haptics', haptics);
    await p.setDouble('volume', volume);
  }
  Future<void> feedback([String file = 'tap.wav']) async {
    if (haptics) { HapticFeedback.selectionClick(); }
    if (sound && _audio != null) {
      try { await _audio!.setVolume(volume); await _audio!.play(AssetSource('sounds/$file')); } catch (_) {}
    }
  }
  void add(Product product, [String variant = '']) {
    if (product.stock <= 0) return;
    final key = '${product.id}:$variant';
    if (cart.containsKey(key)) {
      if (cart[key]!.quantity >= product.stock) return;
      cart[key]!.quantity++;
    } else {
      cart[key] = CartLine(product, 1, variant: variant);
    }
    if (haptics) HapticFeedback.mediumImpact();
    if (sound && _audio != null) {
      _audio!.setVolume(volume).then((_) {
        return _audio!.play(AssetSource('sounds/cart_add_chime.wav'));
      }).catchError((_) {});
    }
    notifyListeners();
    _persistCart();
  }
  void change(String key, int delta) {
    final line = cart[key];
    if (line == null) { return; }
    if (delta > 0 && line.quantity >= line.product.stock) return;
    line.quantity += delta;
    if (line.quantity <= 0) { cart.remove(key); }
    notifyListeners(); _persistCart();
  }
  Future<void> _persistCart() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('cart', cart.entries.map((e) => '${e.key}|${e.value.quantity}').toList());
  }
  double get subtotal => cart.values.fold(0, (v, l) => v + l.product.price * l.quantity);
  double get discount {
    final value = coupons[coupon];
    if (value == null) return 0;
    if (value > 0) return subtotal * value / 100;
    return subtotal >= 200 ? -value.toDouble() : 0;
  }
  double get shipping => subtotal == 0 || subtotal >= 199 || flashFreeShipping ? 0 : 19.90;
  double get total => (subtotal - discount + shipping).clamp(0, double.infinity).toDouble();
  bool applyCoupon(String value) {
    coupon = value.trim().toUpperCase();
    final couponValue = coupons[coupon];
    final ok = couponValue != null && (couponValue > 0 || subtotal >= 200);
    if (!ok) { coupon = ''; }
    notifyListeners(); return ok;
  }
  Future<void> _retryPendingOrders() async {
    if (_retryingOutbox || _disposed || !_useTransactionalApi) return;
    _retryingOutbox = true;
    try {
      final outcomes = await StoreSyncService.instance.flushPendingCheckouts();
      if (outcomes.isEmpty || _disposed) return;
      var changed = false;
      for (final entry in outcomes.entries) {
        final index = orders.indexWhere((order) => order.id == entry.key);
        if (index < 0) continue;
        final result = entry.value;
        final status = result['error'] is String
            ? result['error'] as String
            : 'Pedido recebido • rastreio ${result['tracking_code'] ?? 'pendente'}';
        final updated = Map<String, dynamic>.from(orders[index].toJson())
          ..['status'] = status;
        orders[index] = LocalOrder.fromJson(updated);
        changed = true;
      }
      if (changed) {
        await LocalOrdersService.saveOrders(orders);
        if (!_disposed) notifyListeners();
      }
    } finally {
      _retryingOutbox = false;
    }
  }

  Future<LocalOrder?> checkout({
    required String address,
    required String paymentMethod,
    String postalCode = '',
    String street = '',
    String houseNumber = '',
    String district = '',
    String city = '',
    String state = '',
    String complement = '',
    String reference = '',
    String deliveryNote = '',
    double? latitude,
    double? longitude,
  }) async {
    if (cart.isEmpty || address.trim().isEmpty) return null;
    final clientOrderId = 'BJR-${DateTime.now().microsecondsSinceEpoch}';
    final remoteOrder = _useTransactionalApi && StoreSyncService.instance.hasTransactionalApi
        ? await StoreSyncService.instance.checkout(
            clientOrderId: clientOrderId,
            customerName: profileName.trim().isEmpty ? 'Cliente BUCKTJRA' : profileName.trim(),
            address: address.trim(),
            paymentMethod: paymentMethod,
            items: cart.values.map((line) => {
              'product_id': line.product.id,
              'quantity': line.quantity,
              'variant': line.variant,
            }).toList(),
            coupon: coupon,
            shipping: shipping,
            deliveryNote: deliveryNote,
          )
        : null;
    if (remoteOrder != null && remoteOrder['queued'] != true) {
      await _hotUi.synchronize();
    }
    final id = remoteOrder?['order_id'] as String? ?? 'BJR-${DateTime.now().millisecondsSinceEpoch}';
    final lines = cart.values.map((line) => LocalOrderItem(
      productId: line.product.id,
      name: line.product.name,
      unitPrice: line.product.price,
      quantity: line.quantity,
      variant: line.variant,
    )).toList();
    final order = LocalOrder(
      id: id,
      createdAt: DateTime.now(),
      address: address.trim(),
      paymentMethod: paymentMethod,
      postalCode: postalCode.trim(),
      street: street.trim(),
      houseNumber: houseNumber.trim(),
      district: district.trim(),
      city: city.trim(),
      state: state.trim().toUpperCase(),
      complement: complement.trim(),
      reference: reference.trim(),
      deliveryNote: deliveryNote.trim(),
      latitude: latitude,
      longitude: longitude,
      items: lines,
      subtotal: (remoteOrder?['subtotal'] as num?)?.toDouble() ?? subtotal,
      shipping: (remoteOrder?['shipping'] as num?)?.toDouble() ?? shipping,
      discount: (remoteOrder?['discount'] as num?)?.toDouble() ?? discount,
      total: (remoteOrder?['total'] as num?)?.toDouble() ?? total,
      status: remoteOrder == null
          ? paymentMethod == 'PIX'
              ? 'Aguardando pagamento PIX (demonstração)'
              : paymentMethod == 'Boleto'
                  ? 'Aguardando pagamento Boleto (demonstração)'
                  : 'Pedido local registrado'
          : remoteOrder['queued'] == true
              ? 'Aguardando sincronização • pedido ainda não confirmado'
              : 'Pedido recebido • rastreio ${remoteOrder['tracking_code'] ?? 'pendente'}',
      pixPayload: paymentMethod == 'PIX' ? LocalOrdersService.buildPixPayload(
        amount: total,
        txid: id.replaceAll('-', ''),
      ) : null,
    );
    orders.insert(0, order);
    lastOrder = id;
    await LocalOrdersService.saveOrders(orders);
    cart.clear();
    coupon = '';
    notifyListeners();
    await _persistCart();
    await feedback('success.wav');
    return order;
  }

  List<LocalOrder> get completedOrders => orders
      .where((order) => order.status == 'Pedido local registrado')
      .toList(growable: false);
  int get completedLocalOrders => completedOrders.length;
  double get localRevenue =>
      completedOrders.fold(0, (sum, order) => sum + order.total);
  double get averageTicket =>
      completedOrders.isEmpty ? 0 : localRevenue / completedOrders.length;
  bool isFavorite(Product product) => favoriteProductIds.contains(product.id);

  Future<void> toggleFavorite(Product product) async {
    if (!favoriteProductIds.add(product.id)) {
      favoriteProductIds.remove(product.id);
    }
    await _save();
    notifyListeners();
  }

  List<Product> get favoriteProducts => catalogProducts
      .where((product) => favoriteProductIds.contains(product.id))
      .toList(growable: false);

  Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
    required String address,
  }) async {
    profileName = name.trim();
    profileEmail = email.trim();
    profilePhone = phone.trim();
    profileAddress = address.trim();
    await _save();
    notifyListeners();
  }

  Future<void> setTheme(String value) async {
    themeName = value; themeMode = value == 'Claro' ? ThemeMode.light : ThemeMode.dark;
    await _save(); notifyListeners();
  }
  Future<void> setSound(bool value) async { sound = value; await _save(); notifyListeners(); }
  Future<void> setHaptics(bool value) async { haptics = value; await _save(); notifyListeners(); }
  Future<void> setVolume(double value) async { volume = value; await _save(); notifyListeners(); }
  Future<void> setMaintenanceMode(bool value) async {
    maintenanceMode = value;
    final p = await SharedPreferences.getInstance();
    await p.setBool('store_maintenance_mode', value);
    await _hotUi.applyLocal(_hotUi.config.copyWith(maintenanceMode: value));
    notifyListeners();
  }

  Future<void> setFlashFreeShipping(bool value) async {
    flashFreeShipping = value;
    final p = await SharedPreferences.getInstance();
    await p.setBool('store_flash_free_shipping', value);
    await _hotUi.applyLocal(_hotUi.config.copyWith(freeShipping: value));
    notifyListeners();
  }

  Future<void> saveCoupon(String code, int percent) async {
    final normalized = code.trim().toUpperCase();
    final validCharacters = !normalized.contains(RegExp(r'[^A-Z0-9_-]'));
    if (normalized.length < 3 || normalized.length > 20 || !validCharacters || percent < 1 || percent > 90) {
      throw ArgumentError('Informe um código válido e desconto entre 1% e 90%.');
    }
    coupons[normalized] = percent;
    final p = await SharedPreferences.getInstance();
    await p.setString('store_admin_coupons', jsonEncode(coupons));
    await _hotUi.applyLocal(_hotUi.config.copyWith(coupons: Map<String, int>.from(coupons)));
    notifyListeners();
  }

  Future<void> removeCoupon(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized == 'BUCKT10' || normalized == 'JRAVIP') {
      throw ArgumentError('Os cupons padrão não podem ser removidos.');
    }
    coupons.remove(normalized);
    final p = await SharedPreferences.getInstance();
    await p.setString('store_admin_coupons', jsonEncode(coupons));
    await _hotUi.applyLocal(_hotUi.config.copyWith(coupons: Map<String, int>.from(coupons)));
    notifyListeners();
  }

  Future<void> updateCatalogProduct(String id, {required double price, required int stock}) async {
    if (price <= 0 || stock < 0) throw ArgumentError('Preço deve ser positivo e estoque não pode ser negativo.');
    final index = _catalogProducts.indexWhere((item) => item.id == id);
    if (index < 0) throw ArgumentError('Produto não encontrado.');
    final updated = _catalogProducts[index].copyWith(price: price, stock: stock);
    _catalogProducts[index] = updated;
    final keys = cart.keys.where((key) => cart[key]?.product.id == id).toList();
    for (final key in keys) {
      final line = cart[key]!;
      if (stock == 0) {
        cart.remove(key);
      } else {
        line.product = updated;
        if (line.quantity > stock) line.quantity = stock;
      }
    }
    final p = await SharedPreferences.getInstance();
    await p.setString('store_catalog_overrides', jsonEncode(
      _catalogProducts.map((item) => {'id': item.id, 'price': item.price, 'stock': item.stock}).toList(),
    ));
    final overrides = Map<String, Map<String, num>>.from(_hotUi.config.productOverrides);
    overrides[id] = {'price': price, 'stock': stock};
    await _hotUi.applyLocal(_hotUi.config.copyWith(productOverrides: overrides));
    await _persistCart();
    notifyListeners();
  }
  void addSellerProduct(String name, double price, String category) {
    sellerProducts.add(Product('seller-${DateTime.now().microsecondsSinceEpoch}',name,category,price,price,5,'Produto cadastrado localmente pelo vendedor.',Icons.inventory_2));
    notifyListeners();
  }
  @override
  void dispose() {
    _disposed = true;
    _outboxTimer?.cancel();
    _hotUi.removeListener(_syncHotUiFlags);
    _audio?.dispose();
    super.dispose();
  }
}
