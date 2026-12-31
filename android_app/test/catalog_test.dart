import 'package:flutter_test/flutter_test.dart';

import 'package:bucktjra_app/core/models/product.dart';
import 'package:bucktjra_app/features/storefront/data/catalog.dart';

void main() {
  test('catalog contains exactly ten requested products', () {
    expect(products, hasLength(10));
    expect(
      products.map((product) => product.name).toSet(),
      containsAll([
        'Fone Bluetooth Wave Pro',
        'Smartwatch Active Ultra',
        'Caixa de Som Pulse 360',
        'Carregador GaN USB-C 65W',
        'Suporte Articulado Alumínio',
        'Luminária Minimalista Aura',
        'Tênis Running Velocity X',
        'Mochila Executiva TechShield',
        'Óculos de Sol Aviador Carbon',
        'Garrafa Térmica Smart Hydro',
      ]),
    );
  });

  test('every catalog product has five named color variants and local image', () {
    for (final product in products) {
      expect(product.variants, hasLength(5), reason: product.name);
      expect(product.variants.map((variant) => variant.name).toSet(), hasLength(5));
      expect(product.imageAsset, startsWith('assets/images/products/'));
      expect(product.discountPercent, greaterThan(0));
    }
  });

  test('catalog covers all five departments', () {
    expect(
      products.map((product) => product.category).toSet(),
      containsAll(['Eletrônicos', 'Casa', 'Moda', 'Esportes', 'Acessórios']),
    );
  });

  test('variant lookup preserves the exact selected color', () {
    final product = products.first;
    final selected = product.variants[2];
    expect(product.variantNamed(selected.name), isA<ProductVariant>());
    expect(product.variantNamed(selected.name)?.color, selected.color);
  });
}
