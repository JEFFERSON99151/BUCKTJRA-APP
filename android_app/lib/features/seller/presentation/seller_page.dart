import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/product.dart';
import '../../../core/state/store_controller.dart';

class SellerPage extends ConsumerStatefulWidget { const SellerPage({super.key}); @override ConsumerState<SellerPage> createState()=>_SellerPageState(); }
class _SellerPageState extends ConsumerState<SellerPage> {
  final name=TextEditingController(), price=TextEditingController(); String category='Eletrônicos';
  @override void dispose(){name.dispose();price.dispose();super.dispose();}
  @override Widget build(BuildContext context) { final s=ref.watch(storeProvider); return Scaffold(appBar:AppBar(title:const Text('Seller Hub')),body:ListView(padding:const EdgeInsets.all(18),children:[
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Resultados locais', style: TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 12), _MetricRow('Pedidos registrados', '${s.completedLocalOrders}'), _MetricRow('Valor total dos pedidos', 'R\$ ${s.localRevenue.toStringAsFixed(2).replaceAll('.', ',')}'), _MetricRow('Ticket médio', 'R\$ ${s.averageTicket.toStringAsFixed(2).replaceAll('.', ',')}'), _MetricRow('Itens no carrinho', '${s.cart.values.fold<int>(0, (sum, line) => sum + line.quantity)}')]))),
    const SizedBox(height: 12),
    TextField(controller:name,decoration:const InputDecoration(labelText:'Nome do produto')),
    TextField(controller:price,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Preço em reais')),
    DropdownButtonFormField<String>(value:category,decoration:const InputDecoration(labelText:'Departamento'),items:['Eletrônicos','Casa','Moda','Esportes','Acessórios'].map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(),onChanged:(v)=>setState(()=>category=v??category)),
    const SizedBox(height:14),FilledButton(onPressed:(){final n=name.text.trim(),p=double.tryParse(price.text.replaceAll(',','.'));if(n.isEmpty||p==null||p<=0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Informe nome e preço válido.')));return;} s.addSellerProduct(n,p,category);name.clear();price.clear();ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Produto adicionado ao catálogo local.')));},child:const Text('Cadastrar produto')),
    const SizedBox(height:22),const Text('Produtos cadastrados nesta sessão',style:TextStyle(fontWeight:FontWeight.bold)),
    ...s.sellerProducts.map((p)=>ListTile(leading:Icon(p.icon),title:Text(p.name),subtitle:Text('R\$ ${p.price.toStringAsFixed(2)} • ${p.category}'))),
    const SizedBox(height:12),const Text('Indicadores calculados somente com pedidos salvos neste aparelho. Pedidos locais não representam pagamentos confirmados.',style:TextStyle(color:Colors.grey)),
  ]));}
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
      children: [Text(label), Text(value, style: const TextStyle(fontWeight: FontWeight.bold))],
    ),
  );
}
