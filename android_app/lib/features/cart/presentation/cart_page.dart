import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/state/store_controller.dart';
import '../../storefront/presentation/product_image.dart';
import '../../../services/order_receipt_service.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(storeProvider);
    return Scaffold(appBar: AppBar(title: const Text('Carrinho')), body: s.cart.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.shopping_cart_outlined,size:60), const Text('Seu carrinho está vazio.'), FilledButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Acesse a aba Categorias para explorar a vitrine.'))), child: const Text('Explorar catálogo'))])) : ListView(padding: const EdgeInsets.all(16), children: [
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
      FilledButton(
        onPressed: () async {
          final result = await showDialog<_CheckoutChoice>(
            context: context,
            builder: (_) => const _CheckoutDialog(),
          );
          if (result == null || !context.mounted) return;
          final order = await s.checkout(
            address: result.address,
            paymentMethod: result.paymentMethod,
          );
          if (order == null || !context.mounted) return;
          await showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Pedido salvo neste dispositivo'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SelectableText('Pedido: ${order.id}\nEndereço: ${order.address}\nPagamento: ${order.paymentMethod}\nTotal: R\$ ${order.total.toStringAsFixed(2)}\nStatus: ${order.status}'),
                    if (order.pixPayload != null) ...[
                      const SizedBox(height: 18),
                      const Text('QR CODE PIX — DEMONSTRAÇÃO', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Center(child: QrImageView(data: order.pixPayload!, version: QrVersions.auto, size: 190, backgroundColor: Colors.white)),
                      const SizedBox(height: 8),
                      SelectableText(order.pixPayload!, textAlign: TextAlign.center),
                      OutlinedButton.icon(onPressed: () async { await Clipboard.setData(ClipboardData(text: order.pixPayload!)); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código Pix de demonstração copiado.'))); }, icon: const Icon(Icons.copy), label: const Text('Copiar código Pix')),
                    ],
                    if (order.paymentMethod == 'Boleto') ...[
                      const SizedBox(height: 18),
                      const Text('BOLETO — LINHA DIGITÁVEL DE DEMONSTRAÇÃO', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      SelectableText(_demoBoletoLine(order.id)),
                      OutlinedButton.icon(onPressed: () async { await Clipboard.setData(ClipboardData(text: _demoBoletoLine(order.id))); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Linha de demonstração copiada.'))); }, icon: const Icon(Icons.copy), label: const Text('Copiar linha digitável')),
                    ],
                    const SizedBox(height: 12),
                    const Text('Checkout demonstrativo: não há cobrança, liquidação ou confirmação bancária. Os códigos exibidos não são válidos para pagamento.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Fechar'),
                ),
              ],
            ),
          );
          if (!context.mounted) return;
          await OrderReceiptService.preview(order);
        },
        child: const Text('Finalizar pedido'),
      ),
    ]));
  }
}
String _demoBoletoLine(String orderId) {
  final digits = orderId.replaceAll(RegExp(r'[^0-9]'), '').padRight(47, '0');
  final value = digits.substring(0, 44);
  return '${value.substring(0, 5)}.${value.substring(5, 10)} ${value.substring(10, 15)}.${value.substring(15, 21)} ${value.substring(21, 26)}.${value.substring(26, 32)} ${value.substring(32, 33)} ${value.substring(33, 47).padRight(14, '0')}';
}

class _MoneyRow extends StatelessWidget { const _MoneyRow(this.label,this.value,{this.bold=false}); final String label; final double value; final bool bold; @override Widget build(BuildContext context)=>Padding(padding: const EdgeInsets.symmetric(vertical:5),child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children:[Text(label,style: TextStyle(fontWeight:bold?FontWeight.bold:null)),Text('R\$ ${value.toStringAsFixed(2).replaceAll('.',',')}',style:TextStyle(fontWeight:bold?FontWeight.w900:null))])); }

class _CheckoutChoice {
  const _CheckoutChoice(this.address, this.paymentMethod);
  final String address;
  final String paymentMethod;
}

class _CheckoutDialog extends StatefulWidget {
  const _CheckoutDialog();

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog> {
  final _address = TextEditingController();
  String _payment = 'PIX';

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Dados do pedido'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _address,
            onChanged: (_) => setState(() {}),
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Endereço para registro do pedido',
              hintText: 'Rua, número, bairro, cidade e CEP',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _payment,
            decoration: const InputDecoration(labelText: 'Método de pagamento'),
            items: const [
              DropdownMenuItem(value: 'PIX', child: Text('PIX Copia e Cola (demonstração)')),
              DropdownMenuItem(value: 'Boleto', child: Text('Boleto (demonstração)')),
              DropdownMenuItem(value: 'Cartão', child: Text('Cartão (registro local)')),
            ],
            onChanged: (value) => setState(() => _payment = value ?? 'PIX'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Checkout demonstrativo: nenhuma cobrança é realizada. O pedido e o comprovante ficam salvos apenas neste aparelho.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _address.text.trim().isEmpty
            ? null
            : () => Navigator.pop(
                  context,
                  _CheckoutChoice(_address.text.trim(), _payment),
                ),
        child: const Text('Salvar pedido'),
      ),
    ],
  );
}
