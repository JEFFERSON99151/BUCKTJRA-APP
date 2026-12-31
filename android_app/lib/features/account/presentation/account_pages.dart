import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';
import '../../seller/presentation/seller_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../ai_concierge/presentation/copilot_page.dart';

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
  @override Widget build(BuildContext context, WidgetRef ref) { final orders = ref.watch(storeProvider).orders; return Scaffold(appBar: AppBar(title: const Text('Acompanhe pedidos')),body: orders.isEmpty ? const Center(child: Text('Nenhum pedido local registrado.')) : ListView(padding: const EdgeInsets.all(12), children: orders.map((order) => Card(child: ExpansionTile(leading: const Icon(Icons.receipt_long), title: Text(order.id), subtitle: Text('${order.createdAt.toLocal()} • R\$ ${order.total.toStringAsFixed(2)}'), children: [ListTile(title: const Text('Endereço'), subtitle: Text(order.address)), ListTile(title: const Text('Pagamento'), subtitle: Text(order.paymentMethod)), ListTile(title: const Text('Status'), subtitle: Text(order.status)), ...order.items.map((item) => ListTile(title: Text(item.name), subtitle: Text('${item.quantity} × R\$ ${item.unitPrice.toStringAsFixed(2)} • ${item.variant}'))), if (order.pixPayload != null) Padding(padding: const EdgeInsets.all(12), child: SelectableText('PIX de demonstração: ${order.pixPayload}'))]))).toList())); }
}
