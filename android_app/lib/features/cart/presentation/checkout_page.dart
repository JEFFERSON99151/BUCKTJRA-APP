import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/state/store_controller.dart';
import '../../../services/order_receipt_service.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});
  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  final _form = GlobalKey<FormState>();
  final _cep = TextEditingController(), _street = TextEditingController(),
      _number = TextEditingController(), _district = TextEditingController(),
      _city = TextEditingController(), _uf = TextEditingController(),
      _complement = TextEditingController(), _reference = TextEditingController(),
      _note = TextEditingController();
  final _numberFocus = FocusNode();
  Timer? _debounce;
  bool _loadingCep = false, _saving = false;
  String? _cepMessage;
  String _payment = 'PIX';

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_cep,_street,_number,_district,_city,_uf,_complement,_reference,_note]) { c.dispose(); }
    _numberFocus.dispose();
    super.dispose();
  }

  void _cepChanged(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    _debounce?.cancel();
    if (digits.length == 8) _debounce = Timer(const Duration(milliseconds: 350), () => _lookupCep(digits));
  }

  Future<void> _lookupCep(String digits) async {
    setState(() { _loadingCep = true; _cepMessage = null; });
    try {
      final response = await http.get(Uri.parse('https://viacep.com.br/ws/$digits/json/')).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw const FormatException('Serviço de CEP indisponível.');
      final data = jsonDecode(response.body) as Map<String,dynamic>;
      if (data['erro'] == true) throw const FormatException('CEP não encontrado.');
      if (!mounted || _cep.text.replaceAll(RegExp(r'\D'), '') != digits) return;
      setState(() {
        _street.text = (data['logradouro'] as String? ?? '').trim();
        _district.text = (data['bairro'] as String? ?? '').trim();
        _city.text = (data['localidade'] as String? ?? '').trim();
        _uf.text = (data['uf'] as String? ?? '').trim();
        _cepMessage = 'Endereço encontrado. Confira os dados.';
      });
      _numberFocus.requestFocus();
    } on TimeoutException {
      if (mounted) setState(() => _cepMessage = 'Tempo esgotado. Preencha manualmente.');
    } on FormatException catch (e) {
      if (mounted) setState(() => _cepMessage = e.message);
    } catch (_) {
      if (mounted) setState(() => _cepMessage = 'Sem conexão. Preencha o endereço manualmente.');
    } finally {
      if (mounted) setState(() => _loadingCep = false);
    }
  }

  String get _address => [
    '\${_street.text.trim()}, \${_number.text.trim()}',
    if (_complement.text.trim().isNotEmpty) _complement.text.trim(),
    _district.text.trim(), '\${_city.text.trim()} - \${_uf.text.trim()}',
    'CEP \${_cep.text.trim()}',
  ].where((v) => v.replaceAll(RegExp(r'[, -]'), '').isNotEmpty).join(', ');

  Future<void> _confirm() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final order = await ref.read(storeProvider).checkout(
      address: _address, paymentMethod: _payment,
      postalCode: _cep.text, street: _street.text, houseNumber: _number.text,
      district: _district.text, city: _city.text, state: _uf.text,
      complement: _complement.text, reference: _reference.text, deliveryNote: _note.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível registrar o pedido.')));
      return;
    }
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Pedido registrado neste aparelho'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SelectableText('Pedido: \${order.id}\\nEndereço: \${order.address}\\nPagamento: \${order.paymentMethod}\\nTotal: R\$ \${order.total.toStringAsFixed(2)}\\nStatus: \${order.status}'),
        if (order.pixPayload != null) ...[
          const SizedBox(height: 12),
          const Text('PIX — DEMONSTRAÇÃO', textAlign: TextAlign.center),
          Center(child: QrImageView(data: order.pixPayload!, version: QrVersions.auto, size: 170, backgroundColor: Colors.white)),
          SelectableText(order.pixPayload!, textAlign: TextAlign.center),
          OutlinedButton.icon(onPressed: () async {
            await Clipboard.setData(ClipboardData(text: order.pixPayload!));
            if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Código demonstrativo copiado.')));
          }, icon: const Icon(Icons.copy), label: const Text('Copiar código Pix')),
        ],
        const SizedBox(height: 10),
        const Text('Nenhuma cobrança ou confirmação bancária é realizada. Os dados são demonstrativos.', style: TextStyle(fontSize: 12,color: Colors.grey)),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Fechar'))],
    ));
    if (!mounted) return;
    await OrderReceiptService.preview(order);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Finalizar compra', style: TextStyle(fontWeight: FontWeight.w900))),
      body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(16), children: [
        _heading(Icons.local_shipping_rounded, const Color(0xFF38C6F4), 'Entrega', 'Endereço de destino'),
        _card(Column(children: [
          TextFormField(controller: _cep, keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly,LengthLimitingTextInputFormatter(8),_CepFormatter()],
            decoration: InputDecoration(labelText: 'CEP',hintText: '00000-000',prefixIcon: const Icon(Icons.markunread_mailbox_outlined),suffixIcon: _loadingCep ? const Padding(padding: EdgeInsets.all(14),child: SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2))) : IconButton(onPressed: _cep.text.replaceAll(RegExp(r'\D'),'').length == 8 ? () => _lookupCep(_cep.text.replaceAll(RegExp(r'\D'),'')) : null,icon: const Icon(Icons.search))),
            onChanged: _cepChanged, validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'),'').length == 8 ? null : 'Informe um CEP válido.'),
          if (_cepMessage != null) Align(alignment: Alignment.centerLeft,child: Padding(padding: const EdgeInsets.only(top:6),child: Text(_cepMessage!,style: const TextStyle(fontSize:12,color:Color(0xFF55D6A5))))),
          const SizedBox(height: 10),
          _field(_street,'Rua / Logradouro',Icons.route_outlined,true),
          _field(_number,'Número',Icons.numbers_rounded,true,focus: _numberFocus),
          _field(_district,'Bairro',Icons.location_city_outlined,true),
          Row(children:[Expanded(child:_field(_city,'Cidade',Icons.apartment_rounded,true)),const SizedBox(width:8),SizedBox(width:76,child:_field(_uf,'UF',Icons.map_outlined,true,max:2))]),
          _field(_complement,'Complemento (opcional)',Icons.add_home_work_outlined,false),
          _field(_reference,'Ponto de referência',Icons.place_outlined,false,hint:'Ex.: mercado, portão azul'),
          _field(_note,'Recado para o entregador',Icons.edit_note_rounded,false,maxLines:3,hint:'Instruções para a entrega'),
        ])),
        const SizedBox(height:20),
        _heading(Icons.payments_rounded,const Color(0xFFB78CFF),'Pagamento','Selecione como deseja registrar'),
        _card(Column(children:[
          _paymentCard('PIX','QR Code e Copia e Cola demonstrativos',Icons.qr_code_2_rounded,const Color(0xFF39D6A0)),
          _paymentCard('Cartão de Crédito','Registro local, sem captura de dados',Icons.credit_card_rounded,const Color(0xFF62A5FF)),
          _paymentCard('Boleto','Não há emissão bancária',Icons.receipt_long_rounded,const Color(0xFFFFB45E)),
          if (_payment == 'PIX') const Padding(padding: EdgeInsets.only(top:10),child:Text('O QR Code demonstrativo será criado após registrar o pedido. Não é válido para pagamento.',style:TextStyle(fontSize:11,color:Colors.white60))),
        ])),
        const SizedBox(height:20),
        _heading(Icons.receipt_long_rounded,const Color(0xFFFFD36B),'Resumo do pedido','Confira os valores'),
        _card(Column(children:[
          ...store.cart.values.map((line)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[Expanded(child:Text('\${line.quantity}× \${line.product.name}')),Text('R\$ \${(line.product.price*line.quantity).toStringAsFixed(2)}')]))),
          const Divider(),_money('Subtotal',store.subtotal),_money('Frete',store.shipping),_money('Desconto',-store.discount),const Divider(),_money('Total',store.total,true),
        ])),
        const SizedBox(height:18),
        FilledButton.icon(onPressed:_saving?null:_confirm,style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(54)),icon:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.lock_outline),label:Text(_saving?'Registrando...':'Confirmar pedido')),
        const Padding(padding:EdgeInsets.only(top:10),child:Text('Pedido salvo localmente. Nenhum pagamento real é processado.',textAlign:TextAlign.center,style:TextStyle(fontSize:11,color:Colors.white54))),
      ])),
    );
  }

  Widget _heading(IconData icon,Color color,String title,String subtitle)=>Padding(padding:const EdgeInsets.only(bottom:10),child:Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:color.withValues(alpha:.14),borderRadius:BorderRadius.circular(13),border:Border.all(color:color)),child:Icon(icon,color:color)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900)),Text(subtitle,style:const TextStyle(fontSize:11,color:Colors.white60))]))]));
  Widget _card(Widget child)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF171827),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0x554F5C91)),boxShadow:const[BoxShadow(color:Color(0x221A7BD8),blurRadius:16)]),child:child);
  Widget _field(TextEditingController c,String label,IconData icon,bool isRequired,{FocusNode? focus,String? hint,int maxLines=1,int? max})=>Padding(padding:const EdgeInsets.only(top:9),child:TextFormField(controller:c,focusNode:focus,maxLines:maxLines,maxLength:max,textCapitalization:TextCapitalization.words,decoration:InputDecoration(labelText:label,hintText:hint,prefixIcon:Icon(icon,size:19),counterText:''),validator:isRequired?(v)=>(v??'').trim().isEmpty?'Campo obrigatório.':null:null));
  Widget _paymentCard(String value,String subtitle,IconData icon,Color color){final selected=_payment==value;return Padding(padding:const EdgeInsets.only(bottom:8),child:InkWell(borderRadius:BorderRadius.circular(13),onTap:()=>setState(()=>_payment=value),child:AnimatedContainer(duration:const Duration(milliseconds:180),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:selected?color.withValues(alpha:.12):const Color(0xFF10121E),borderRadius:BorderRadius.circular(13),border:Border.all(color:selected?color:const Color(0x334F5C91),width:selected?1.5:1)),child:Row(children:[Icon(icon,color:color,size:28),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:const TextStyle(fontWeight:FontWeight.w800)),Text(subtitle,style:const TextStyle(fontSize:10,color:Colors.white60))])),Icon(selected?Icons.radio_button_checked:Icons.radio_button_off,color:selected?color:Colors.white38)]))));}
  Widget _money(String label,double value,[bool strong=false])=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(label,style:TextStyle(fontWeight:strong?FontWeight.w900:null)),Text('\${value<0?'- ':''}R\$ \${value.abs().toStringAsFixed(2).replaceAll('.',',')}',style:TextStyle(fontWeight:strong?FontWeight.w900:FontWeight.w600,color:strong?const Color(0xFFFFD36B):null,fontSize:strong?18:13))]));
}

class _CepFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue,TextEditingValue newValue){final d=newValue.text.replaceAll(RegExp(r'\D'),'');final s=d.length>5?'\${d.substring(0,5)}-\${d.substring(5)}':d;return TextEditingValue(text:s,selection:TextSelection.collapsed(offset:s.length));}
}
