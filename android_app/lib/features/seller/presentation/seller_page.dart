import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';
import '../../../services/local_orders_service.dart';

class SellerPage extends ConsumerStatefulWidget {
  const SellerPage({super.key});

  @override
  ConsumerState<SellerPage> createState() => _SellerPageState();
}

class _SellerPageState extends ConsumerState<SellerPage> {
  final name = TextEditingController();
  final price = TextEditingController();
  String category = 'Eletrônicos';

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    super.dispose();
  }

  String _currency(double value) =>
      'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    final completedOrders = store.orders.toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Seller Hub')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Resultados locais',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _MetricRow('Pedidos finalizados localmente',
                      '${completedOrders.length}'),
                  _MetricRow(
                    'Valor dos pedidos registrados',
                    _currency(completedOrders.fold<double>(
                        0, (sum, order) => sum + order.total)),
                  ),
                  _MetricRow(
                    'Ticket médio',
                    _currency(completedOrders.isEmpty
                        ? 0
                        : completedOrders.fold<double>(
                                0, (sum, order) => sum + order.total) /
                            completedOrders.length),
                  ),
                  _MetricRow(
                    'Itens no carrinho',
                    '${store.cart.values.fold<int>(0, (sum, line) => sum + line.quantity)}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const Text('Histórico de pedidos locais',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 8),
          if (completedOrders.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Nenhum pedido finalizado localmente foi registrado neste aparelho.',
                ),
              ),
            )
          else
            ...completedOrders.map((order) => _OrderCard(
                  order: order,
                  currency: _currency,
                )),
          const Divider(height: 30),
          const Text('Cadastrar produto',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 10),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Nome do produto'),
          ),
          TextField(
            controller: price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Preço em reais'),
          ),
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'Departamento'),
            items: ['Eletrônicos', 'Casa', 'Moda', 'Esportes', 'Acessórios']
                .map((value) => DropdownMenuItem(
                      value: value,
                      child: Text(value),
                    ))
                .toList(),
            onChanged: (value) => setState(() => category = value ?? category),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final productName = name.text.trim();
              final productPrice =
                  double.tryParse(price.text.trim().replaceAll(',', '.'));
              if (productName.isEmpty ||
                  productPrice == null ||
                  !productPrice.isFinite ||
                  productPrice <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Informe nome e preço válido.')),
                );
                return;
              }
              store.addSellerProduct(productName, productPrice, category);
              name.clear();
              price.clear();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Produto adicionado ao catálogo local.')),
              );
            },
            child: const Text('Cadastrar produto'),
          ),
          const SizedBox(height: 18),
          const Text('Produtos cadastrados nesta sessão',
              style: TextStyle(fontWeight: FontWeight.bold)),
          ...store.sellerProducts.map((product) => ListTile(
                leading: Icon(product.icon),
                title: Text(product.name),
                subtitle: Text(
                    '${_currency(product.price)} • ${product.category}'),
              )),
          const SizedBox(height: 12),
          const Text(
            'Indicadores calculados somente com pedidos salvos neste aparelho. '
            'Pedidos locais não representam pagamentos confirmados.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text(
              'Desenvolvido por Jefferson Rhuan de Andrade',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.currency});

  final LocalOrder order;
  final String Function(double) currency;

  @override
  Widget build(BuildContext context) {
    final date = order.createdAt.toLocal();
    final dateText =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: const Icon(Icons.receipt_long_outlined),
        title: Text(order.id,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$dateText • ${currency(order.total)}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Status: ${order.status}'),
          ),
          Align(alignment: Alignment.centerLeft, child: Text('Pagamento: ${order.paymentMethod}')),
          const SizedBox(height: 6),
          Align(alignment: Alignment.centerLeft, child: Text('Endereço: ${order.address}')),
          Align(alignment: Alignment.centerLeft, child: Text('CEP: ${order.postalCode}')),
          Align(alignment: Alignment.centerLeft, child: Text('Rua: ${order.street}, ${order.houseNumber}')),
          Align(alignment: Alignment.centerLeft, child: Text('Bairro: ${order.district}')),
          Align(alignment: Alignment.centerLeft, child: Text('Cidade/UF: ${order.city} - ${order.state}')),
          if (order.latitude != null && order.longitude != null)
            Align(alignment: Alignment.centerLeft, child: Text('GPS: ${order.latitude!.toStringAsFixed(6)}, ${order.longitude!.toStringAsFixed(6)}')),
          if (order.complement.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Text('Complemento: ${order.complement}')),
          if (order.reference.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Text('Referência: ${order.reference}')),
          if (order.deliveryNote.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Text('Recado ao entregador: ${order.deliveryNote}')),
          const SizedBox(height: 8),
          ...order.items.map((item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(item.name),
                subtitle: Text(
                    '${item.quantity} × ${currency(item.unitPrice)}'
                    '${item.variant.isEmpty ? '' : ' • ${item.variant}'}'),
                trailing: Text(currency(item.unitPrice * item.quantity)),
              )),
          const Divider(),
          _OrderTotal(label: 'Subtotal', value: currency(order.subtotal)),
          _OrderTotal(label: 'Frete', value: currency(order.shipping)),
          _OrderTotal(label: 'Desconto', value: currency(order.discount)),
          _OrderTotal(
              label: 'Total', value: currency(order.total), emphasized: true),
        ],
      ),
    );
  }
}

class _OrderTotal extends StatelessWidget {
  const _OrderTotal({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontWeight:
                        emphasized ? FontWeight.bold : FontWeight.normal)),
            Text(value,
                style: TextStyle(
                    fontWeight:
                        emphasized ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      );
}

class _MetricRow extends StatelessWidget {
  const _MetricRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 12),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      );
}
