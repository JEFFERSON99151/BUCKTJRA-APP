import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';
import '../../seller/presentation/seller_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../ai_concierge/presentation/copilot_page.dart';
import '../../storefront/presentation/storefront_pages.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final displayName = store.profileName.isEmpty ? 'Cliente BUCKTJRA' : store.profileName;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(displayName),
            subtitle: Text(store.profileEmail.isEmpty ? 'Perfil salvo neste aparelho' : store.profileEmail),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfilePage())),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Meus favoritos'),
            subtitle: Text('${store.favoriteProducts.length} produtos salvos'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesPage())),
          ),
        ),
        Card(child: ListTile(leading: const Icon(Icons.store_mall_directory), title: const Text('Seller Hub'), subtitle: const Text('Cadastrar produtos e consultar catálogo local'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerPage())))),
        Card(child: ListTile(leading: const Icon(Icons.local_shipping), title: const Text('Acompanhe pedidos'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersPage())))),
        Card(child: ListTile(leading: const Icon(Icons.settings), title: const Text('Configurações'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())))),
        Card(child: ListTile(leading: const Icon(Icons.support_agent), title: const Text('BUCKTJRA Copilot'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CopilotPage())))),
        const Padding(
          padding: EdgeInsets.only(top: 24),
          child: Text('Desenvolvido por Jefferson Rhuan de Andrade', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white54)),
        ),
      ],
    );
  }
}

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    final store = ref.read(storeProvider);
    _name = TextEditingController(text: store.profileName);
    _email = TextEditingController(text: store.profileEmail);
    _phone = TextEditingController(text: store.profilePhone);
    _address = TextEditingController(text: store.profileAddress);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(storeProvider).updateProfile(
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
      address: _address.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil salvo neste aparelho.')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Meu perfil')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Seus dados ficam armazenados localmente neste dispositivo.'),
        const SizedBox(height: 18),
        TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nome', prefixIcon: Icon(Icons.person_outline))),
        const SizedBox(height: 12),
        TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-mail', prefixIcon: Icon(Icons.email_outlined))),
        const SizedBox(height: 12),
        TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefone', prefixIcon: Icon(Icons.phone_outlined))),
        const SizedBox(height: 12),
        TextField(controller: _address, maxLines: 2, decoration: const InputDecoration(labelText: 'Endereço', prefixIcon: Icon(Icons.home_outlined))),
        const SizedBox(height: 24),
        FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: const Text('Salvar perfil')),
      ],
    ),
  );
}

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(storeProvider).favoriteProducts;
    return Scaffold(
      appBar: AppBar(title: const Text('Meus favoritos')),
      body: favorites.isEmpty
          ? const Center(child: Text('Você ainda não salvou produtos.'))
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: favorites.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .72, crossAxisSpacing: 12, mainAxisSpacing: 12),
              itemBuilder: (context, index) => ProductCard(product: favorites[index]),
            ),
    );
  }
}

class OrdersPage extends ConsumerWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(storeProvider).orders;
    return Scaffold(
      appBar: AppBar(title: const Text('Acompanhe pedidos')),
      body: orders.isEmpty
          ? const Center(child: Text('Nenhum pedido local registrado.'))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: orders.map((order) => Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text(order.id),
                  subtitle: Text('${order.createdAt.toLocal()} • R\$ ${order.total.toStringAsFixed(2)}'),
                  children: [
                    ListTile(title: const Text('Endereço'), subtitle: Text(order.address)),
                    ListTile(title: const Text('CEP'), subtitle: Text(order.postalCode)),
                    ListTile(title: const Text('Logradouro e número'), subtitle: Text('${order.street}, ${order.houseNumber}')),
                    ListTile(title: const Text('Bairro / Cidade / UF'), subtitle: Text('${order.district} • ${order.city} / ${order.state}')),
                    if (order.complement.isNotEmpty) ListTile(title: const Text('Complemento'), subtitle: Text(order.complement)),
                    if (order.reference.isNotEmpty) ListTile(title: const Text('Ponto de referência'), subtitle: Text(order.reference)),
                    if (order.deliveryNote.isNotEmpty) ListTile(title: const Text('Recado para o entregador'), subtitle: Text(order.deliveryNote)),
                    ListTile(title: const Text('Pagamento'), subtitle: Text(order.paymentMethod)),
                    ListTile(title: const Text('Status'), subtitle: Text(order.status)),
                    ...order.items.map((item) => ListTile(title: Text(item.name), subtitle: Text('${item.quantity} × R\$ ${item.unitPrice.toStringAsFixed(2)} • ${item.variant}'))),
                    if (order.pixPayload != null) Padding(padding: const EdgeInsets.all(12), child: SelectableText('PIX de demonstração: ${order.pixPayload}')),
                  ],
                ),
              )).toList(),
            ),
    );
  }
}
