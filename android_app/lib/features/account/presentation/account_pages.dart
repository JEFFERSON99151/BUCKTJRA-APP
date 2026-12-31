import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';
import '../seller/presentation/seller_page.dart';
import '../settings/presentation/settings_page.dart';
import '../ai_concierge/presentation/copilot_page.dart';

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
