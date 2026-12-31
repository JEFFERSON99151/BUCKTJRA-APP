import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/store_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override Widget build(BuildContext context,WidgetRef ref){final s=ref.watch(storeProvider);return Scaffold(appBar:AppBar(title:const Text('Configurações')),body:ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Aparência',style:TextStyle(fontWeight:FontWeight.bold)),DropdownButtonFormField<String>(value:s.themeName,items:['Escuro OLED','Claro','Ouro Executivo','Neon Cyber'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v){if(v!=null) { s.setTheme(v); }}),
    SwitchListTile(title:const Text('Efeitos sonoros'),value:s.sound,onChanged:s.setSound),
    ListTile(title:const Text('Volume dos efeitos'),subtitle:Slider(value:s.volume,min:0,max:1,onChanged:s.setVolume)),
    SwitchListTile(title:const Text('Vibração tátil'),value:s.haptics,onChanged:s.setHaptics),
    const Divider(),const Text('Sistema',style:TextStyle(fontWeight:FontWeight.bold)),
    ListTile(leading:const Icon(Icons.cleaning_services),title:const Text('Limpar cache temporário'),subtitle:const Text('Preferências e carrinho não serão apagados.'),onTap:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Não há cache de mídia gerenciado nesta versão.')))),
    ListTile(leading:const Icon(Icons.cloud_done_outlined),title:const Text('Diagnóstico da API'),subtitle:const Text('Backend não configurado nesta compilação.'),onTap:()=>showDialog(context:context,builder:(_)=>const AlertDialog(title:Text('Diagnóstico'),content:Text('Modo local ativo. Nenhum endpoint de API foi configurado.')))),
    const SizedBox(height: 28),
    const Center(child: Text('Desenvolvido por Jefferson Rhuan de Andrade', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.grey))),
    const SizedBox(height: 18),
  ]));}
}
