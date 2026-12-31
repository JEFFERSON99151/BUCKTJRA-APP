import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';
import '../../storefront/presentation/product_image.dart';
import 'checkout_page.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Carrinho')),
      body: store.cart.isEmpty
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.shopping_cart_outlined, size: 60),
                const SizedBox(height: 10),
                const Text('Seu carrinho está vazio.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Acesse a aba Categorias para explorar a vitrine.')),
                  ),
                  child: const Text('Explorar catálogo'),
                ),
              ]),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...store.cart.entries.map((entry) => Card(
                      child: ListTile(
                        leading: SizedBox(
                          width: 58,
                          height: 58,
                          child: ProductImage(
                            product: entry.value.product,
                            tint: entry.value.product.variantNamed(entry.value.variant)?.color,
                            showDiscount: false,
                            borderRadius: 10,
                          ),
                        ),
                        title: Text(entry.value.product.name),
                        subtitle: Text(
                          'R\$ \${entry.value.product.price.toStringAsFixed(2)} • \${entry.value.variant.isEmpty ? 'Padrão' : entry.value.variant}',
                        ),
                        trailing: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            IconButton(onPressed: () => store.change(entry.key, -1), icon: const Icon(Icons.remove_circle_outline)),
                            Text('\${entry.value.quantity}'),
                            IconButton(onPressed: () => store.change(entry.key, 1), icon: const Icon(Icons.add_circle_outline)),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 16),
                _MoneyRow('Subtotal', store.subtotal),
                _MoneyRow('Frete', store.shipping),
                _MoneyRow('Desconto', -store.discount),
                const Divider(height: 24),
                _MoneyRow('Total', store.total, bold: true),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CheckoutPage()),
                  ),
                  icon: const Icon(Icons.lock_outline_rounded),
                  label: const Text('Finalizar compra'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
              ],
            ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow(this.label, this.value, {this.bold = false});
  final String label;
  final double value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
            Text(
              '\${value < 0 ? '- ' : ''}R\$ \${value.abs().toStringAsFixed(2).replaceAll('.', ',')}',
              style: TextStyle(fontWeight: bold ? FontWeight.w900 : null),
            ),
          ],
        ),
      );
}
