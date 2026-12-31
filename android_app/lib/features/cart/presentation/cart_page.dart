import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';
import '../../storefront/presentation/product_image.dart';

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
