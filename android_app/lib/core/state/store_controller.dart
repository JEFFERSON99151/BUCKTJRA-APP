import 'package:audioplayers/audioplayers.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';
import '../../features/storefront/data/catalog.dart';
import '../../services/local_orders_service.dart';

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
  final List<LocalOrder> orders = [];
  final AudioPlayer _audio = AudioPlayer();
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
    final id = 'BJR-${DateTime.now().millisecondsSinceEpoch}';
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
      subtotal: subtotal,
      shipping: shipping,
      discount: discount,
      total: total,
      status: paymentMethod == 'PIX'
          ? 'Aguardando pagamento PIX (demonstração)'
          : paymentMethod == 'Boleto'
              ? 'Aguardando pagamento Boleto (demonstração)'
              : 'Pedido local registrado',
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

  List<Product> get favoriteProducts => products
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
  void addSellerProduct(String name, double price, String category) {
    sellerProducts.add(Product('seller-${DateTime.now().microsecondsSinceEpoch}',name,category,price,price,5,'Produto cadastrado localmente pelo vendedor.',Icons.inventory_2));
    notifyListeners();
  }
  @override
  void dispose() { _audio.dispose(); super.dispose(); }
}
