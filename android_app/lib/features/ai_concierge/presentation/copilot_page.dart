import 'package:flutter/material.dart';

import '../../../features/storefront/data/catalog.dart';

class CopilotPage extends StatefulWidget { const CopilotPage({super.key}); @override State<CopilotPage> createState()=>_CopilotPageState(); }
class _CopilotPageState extends State<CopilotPage> {
  final input=TextEditingController(); final messages=<String>['Olá! Sou o BUCKTJRA Copilot local. Pergunte sobre produtos, preços ou cupons.'];
  String answer(String q) {
    final x=q.toLowerCase();
    if(x.contains('cupom')) { return 'Você pode testar BUCKT10 (10% de desconto) ou JRAVIP (R\$ 30 em compras a partir de R\$ 200).'; }
    final found=products.where((p)=>('${p.name} ${p.category} ${p.description}').toLowerCase().contains(x)).toList();
    if(found.isNotEmpty) { return found.take(3).map((p)=>'${p.name}: R\$ ${p.price.toStringAsFixed(2)} — ${p.description}').join('\n'); }
    if(x.contains('fone')||x.contains('áudio')) { return products.where((p) => p.id == 'e01' || p.id == 'e03').map((p) => '${p.name}: R\$ ${p.price.toStringAsFixed(2)}').join('\\n'); }
    if(x.contains('frete')) { return 'O frete demonstrativo é grátis a partir de R\$ 199; abaixo disso, R\$ 19,90.'; }
    return 'Posso ajudar a encontrar produtos por nome ou departamento e explicar os cupons BUCKT10 e JRAVIP. Esta versão responde localmente, sem IA online.';
  }
  @override void dispose(){input.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('BUCKTJRA Copilot')),body:Column(children:[
    Expanded(child:ListView(padding:const EdgeInsets.all(16),children:messages.map((m)=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Text(m)))).toList())),
    SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:TextField(controller:input,decoration:const InputDecoration(hintText:'Digite sua dúvida...',border:OutlineInputBorder()),onSubmitted:(_) => send())),IconButton(onPressed:send,icon:const Icon(Icons.send))])))
  ]));
  void send(){final q=input.text.trim();if(q.isEmpty) { return; } setState((){messages.add('Você: $q');messages.add('Copilot: ${answer(q)}');input.clear();});}
}
