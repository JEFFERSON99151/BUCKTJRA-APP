import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bucktjra_app/core/state/store_controller.dart';
import 'package:bucktjra_app/features/admin/presentation/admin_page.dart';
import 'package:bucktjra_app/features/storefront/data/catalog.dart';
import 'package:bucktjra_app/services/hot_ui_service.dart';
import 'package:bucktjra_app/services/store_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BUCKTJRA V4.1 global store', () {
    test('parses visual state, coupons and catalog stock overrides', () {
      final config = HotUiConfig.fromJson({
        'accent_hex': '#00F5D4',
        'announcement': 'Oferta ativa',
        'banner_title': 'Semana BUCKTJRA',
        'maintenance_mode': false,
        'flash_free_shipping': true,
        'coupons': {'BEMVINDO': 15},
        'catalog_overrides': {
          'e01': {'price': 299.90, 'stock': 7},
        },
      });

      expect(config.accentHex, '#00F5D4');
      expect(config.announcement, 'Oferta ativa');
      expect(config.freeShipping, isTrue);
      expect(config.coupons['BEMVINDO'], 15);
      expect(config.productOverrides['e01']?['stock'], 7);
    });

    test('controller applies coupon and keeps cart quantity within stock', () async {
      final store = StoreController(initializeRemote: false, useTransactionalApi: false, enableAudio: false)
        ..sound = false
        ..haptics = false;
      final product = products.first.copyWith(stock: 2);
      store.add(product);
      store.add(product);
      store.add(product);

      expect(store.cart.values.single.quantity, 2);
      expect(store.applyCoupon('BUCKT10'), isTrue);
      expect(store.discount, greaterThan(0));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      store.dispose();
    });

    test('controller completes local checkout when transactional API is not configured', () async {
      final store = StoreController(initializeRemote: false, useTransactionalApi: false, enableAudio: false)
        ..sound = false
        ..haptics = false
        ..profileName = 'Cliente de teste';
      store.add(products.first);
      final order = await store.checkout(
        address: 'Rua de Teste, 100',
        paymentMethod: 'Cartão na entrega',
      );

      expect(order, isNotNull);
      expect(order!.items, hasLength(1));
      expect(store.cart, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      store.dispose();
    });

    test('public state URL is readable without a client token', () {
      expect(StoreSyncService.publicStateUrl, contains('raw.githubusercontent.com'));
      expect(StoreSyncService.publicStateUrl, contains('/store_config/live_store_state.json'));
    });

    test('AdminPage remains a Riverpod stateful screen', () {
      const page = AdminPage();
      expect(page, isA<ConsumerStatefulWidget>());
      expect(page, isA<Widget>());
    });
  });
}
