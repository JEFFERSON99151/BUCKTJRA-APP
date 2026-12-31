import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/state/store_controller.dart';
import '../../../services/order_receipt_service.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});
  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  static const _initial = LatLng(-23.5505, -46.6333);
  static const _cyan = Color(0xFF38C6F4);
  static const _mint = Color(0xFF39D6A0);
  final _form = GlobalKey<FormState>();
  final _cep = TextEditingController();
  final _street = TextEditingController();
  final _number = TextEditingController();
  final _district = TextEditingController();
  final _city = TextEditingController();
  final _uf = TextEditingController();
  final _complement = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  final _numberFocus = FocusNode();
  final _map = MapController();
  Timer? _debounce;
  bool _loadingCep = false, _loadingGps = false, _saving = false;
  String? _cepMessage, _gpsMessage;
  String _payment = 'PIX';
  LatLng _center = _initial;
  LatLng? _point;
  double? _latitude, _longitude;

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_cep,_street,_number,_district,_city,_uf,_complement,_reference,_note]) { c.dispose(); }
    _numberFocus.dispose();
    _map.dispose();
    super.dispose();
  }

  double? _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  void _cepChanged(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    _debounce?.cancel();
    if (digits.length == 8) {
      _debounce = Timer(const Duration(milliseconds: 450), () => _lookupCep(digits));
    } else {
      setState(() { _cepMessage = null; _latitude = null; _longitude = null; });
    }
  }

  Future<LatLng?> _brasilApi(String cep) async {
    try {
      final response = await http.get(Uri.https('brasilapi.com.br', '/api/cep/v2/$cep')).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String,dynamic>;
      final location = data['location'];
      if (location is! Map<String,dynamic>) return null;
      final coords = location['coordinates'];
      if (coords is! Map<String,dynamic>) return null;
      final lat = _asDouble(coords['latitude']);
      final lon = _asDouble(coords['longitude']);
      if (lat == null || lon == null || lat < -34 || lat > 6 || lon < -74 || lon > -34) return null;
      return LatLng(lat,lon);
    } catch (_) { return null; }
  }

  Future<LatLng?> _geocode(String query) async {
    try {
      final response = await http.get(
        Uri.https('nominatim.openstreetmap.org','/search',{'q':query,'format':'jsonv2','limit':'1','countrycodes':'br'}),
        headers: const {'User-Agent':'BUCKTJRA-App/1.0 (address lookup)'},
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final results = jsonDecode(response.body) as List<dynamic>;
      if (results.isEmpty) return null;
      final item = results.first as Map<String,dynamic>;
      final lat = _asDouble(item['lat']);
      final lon = _asDouble(item['lon']);
      return lat == null || lon == null ? null : LatLng(lat,lon);
    } catch (_) { return null; }
  }

  Future<void> _lookupCep(String digits) async {
    if (!mounted || digits.length != 8) return;
    setState(() { _loadingCep = true; _cepMessage = null; });
    try {
      final response = await http.get(Uri.https('viacep.com.br','/ws/$digits/json/')).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) throw const FormatException('ViaCEP está indisponível.');
      final data = jsonDecode(response.body) as Map<String,dynamic>;
      if (data['erro'] == true) throw const FormatException('CEP não encontrado.');
      if (!mounted || _cep.text.replaceAll(RegExp(r'\D'),'') != digits) return;
      final street = (data['logradouro'] as String? ?? '').trim();
      final district = (data['bairro'] as String? ?? '').trim();
      final city = (data['localidade'] as String? ?? '').trim();
      final uf = (data['uf'] as String? ?? '').trim();
      final point = await _brasilApi(digits) ?? await _geocode('$street, $district, $city, $uf, Brasil');
      if (!mounted || _cep.text.replaceAll(RegExp(r'\D'),'') != digits) return;
      setState(() {
        _street.text = street;
        _district.text = district;
        _city.text = city;
        _uf.text = uf;
        if (point != null) {
          _point = point; _center = point;
          _latitude = point.latitude; _longitude = point.longitude;
        }
        _cepMessage = point == null ? 'Endereço encontrado. Ajuste o mapa manualmente.' : 'Endereço e localização aproximada encontrados.';
      });
      if (point != null) _map.move(point,15);
      _numberFocus.requestFocus();
    } on TimeoutException {
      if (mounted) setState(() => _cepMessage = 'Tempo esgotado. Preencha o endereço manualmente.');
    } on FormatException catch (e) {
      if (mounted) setState(() => _cepMessage = e.message);
    } catch (_) {
      if (mounted) setState(() => _cepMessage = 'Sem internet. Preencha o endereço manualmente.');
    } finally {
      if (mounted) setState(() => _loadingCep = false);
    }
  }

  String _stateCode(String state) {
    const codes = {'Acre':'AC','Alagoas':'AL','Amapá':'AP','Amazonas':'AM','Bahia':'BA','Ceará':'CE','Distrito Federal':'DF','Espírito Santo':'ES','Goiás':'GO','Maranhão':'MA','Mato Grosso':'MT','Mato Grosso do Sul':'MS','Minas Gerais':'MG','Pará':'PA','Paraíba':'PB','Paraná':'PR','Pernambuco':'PE','Piauí':'PI','Rio de Janeiro':'RJ','Rio Grande do Norte':'RN','Rio Grande do Sul':'RS','Rondônia':'RO','Roraima':'RR','Santa Catarina':'SC','São Paulo':'SP','Sergipe':'SE','Tocantins':'TO'};
    return codes[state] ?? '';
  }

  Future<void> _useGps() async {
    if (_loadingGps) return;
    setState(() { _loadingGps = true; _gpsMessage = null; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw const _GpsError('Ative a localização do aparelho.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw const _GpsError('Permissão GPS negada ou bloqueada nas configurações.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy:LocationAccuracy.high,timeLimit:Duration(seconds:20)),
      );
      final point = LatLng(position.latitude,position.longitude);
      if (!mounted) return;
      setState(() {
        _point = point; _center = point;
        _latitude = point.latitude; _longitude = point.longitude;
        _gpsMessage = 'GPS obtido. Consultando endereço aproximado...';
      });
      _map.move(point,17);
      final response = await http.get(
        Uri.https('nominatim.openstreetmap.org','/reverse',{
          'lat':position.latitude.toString(),'lon':position.longitude.toString(),
          'format':'jsonv2','addressdetails':'1','zoom':'18',
        }),
        headers: const {'User-Agent':'BUCKTJRA-App/1.0 (reverse geocoding)'},
      ).timeout(const Duration(seconds:15));
      if (response.statusCode != 200) throw const _GpsError('GPS obtido. Complete o endereço manualmente.');
      final data = jsonDecode(response.body) as Map<String,dynamic>;
      final a = data['address'] as Map<String,dynamic>? ?? {};
      final postcode = (a['postcode'] as String? ?? '').replaceAll(RegExp(r'\D'),'');
      if (!mounted) return;
      setState(() {
        _street.text = (a['road'] ?? a['pedestrian'] ?? a['residential'] ?? '').toString();
        _district.text = (a['suburb'] ?? a['neighbourhood'] ?? a['city_district'] ?? '').toString();
        _city.text = (a['city'] ?? a['town'] ?? a['municipality'] ?? a['village'] ?? '').toString();
        _uf.text = (a['state_code'] ?? '').toString().replaceAll('BR-','');
        if (_uf.text.isEmpty) _uf.text = _stateCode((a['state'] ?? '').toString());
        if (postcode.length == 8) {
          _cep.value = TextEditingValue(
            text: postcode.substring(0,5) + '-' + postcode.substring(5),
            selection: const TextSelection.collapsed(offset:9),
          );
        }
        _gpsMessage = 'Localização GPS aplicada. Confira e complete o endereço.';
      });
      _numberFocus.requestFocus();
    } on _GpsError catch (e) {
      if (mounted) setState(() => _gpsMessage = e.message);
    } on TimeoutException {
      if (mounted) setState(() => _gpsMessage = 'Consulta demorou. O ponto GPS foi salvo; complete o endereço.');
    } catch (_) {
      if (mounted) setState(() => _gpsMessage = 'Não foi possível obter o GPS. Verifique as permissões.');
    } finally {
      if (mounted) setState(() => _loadingGps = false);
    }
  }

  void _movePin(LatLng point) {
    setState(() {
      _point = point; _center = point;
      _latitude = point.latitude; _longitude = point.longitude;
      _gpsMessage = 'Pino ajustado manualmente no mapa.';
    });
  }

  String get _address =>
      _street.text.trim() + ', ' + _number.text.trim() +
      (_complement.text.trim().isEmpty ? '' : ', ' + _complement.text.trim()) +
      ', ' + _district.text.trim() + ', ' + _city.text.trim() +
      ' - ' + _uf.text.trim() + ', CEP ' + _cep.text.trim();

  Future<void> _confirm() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final order = await ref.read(storeProvider).checkout(
      address:_address,paymentMethod:_payment,postalCode:_cep.text,
      street:_street.text,houseNumber:_number.text,district:_district.text,
      city:_city.text,state:_uf.text,complement:_complement.text,
      reference:_reference.text,deliveryNote:_note.text,
      latitude:_latitude,longitude:_longitude,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Não foi possível registrar o pedido.')));
      return;
    }
    await showDialog<void>(context:context,builder:(dialogContext)=>AlertDialog(
      title:const Text('Pedido registrado neste aparelho'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        SelectableText('Pedido: ' + order.id + '\nEndereço: ' + order.address + '\nPagamento: ' + order.paymentMethod + '\nTotal: R\$ ' + order.total.toStringAsFixed(2) + '\nStatus: ' + order.status),
        if(order.pixPayload!=null)...[
          const SizedBox(height:12),const Text('PIX — DEMONSTRAÇÃO',textAlign:TextAlign.center),
          Center(child:QrImageView(data:order.pixPayload!,version:QrVersions.auto,size:170,backgroundColor:Colors.white)),
          SelectableText(order.pixPayload!,textAlign:TextAlign.center),
          OutlinedButton.icon(onPressed:()async{
            await Clipboard.setData(ClipboardData(text:order.pixPayload!));
            if(dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content:Text('Código demonstrativo copiado.')));
          },icon:const Icon(Icons.copy),label:const Text('Copiar código Pix')),
        ],
        const SizedBox(height:10),
        const Text('Nenhuma cobrança ou confirmação bancária é realizada. Os dados são demonstrativos.',style:TextStyle(fontSize:12,color:Colors.grey)),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(dialogContext),child:const Text('Fechar'))],
    ));
    if (!mounted) return;
    await OrderReceiptService.preview(order);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    return Scaffold(
      appBar:AppBar(title:const Text('Finalizar compra',style:TextStyle(fontWeight:FontWeight.w900))),
      body:Form(key:_form,child:ListView(padding:const EdgeInsets.all(16),children:[
        _heading(Icons.map_rounded,_cyan,'Mapa de entrega','Toque no mapa para ajustar o pino'),
        _mapCard(),
        const SizedBox(height:20),
        _heading(Icons.local_shipping_rounded,_cyan,'Endereço','Confira e complete os dados'),
        _card(Column(children:[
          TextFormField(
            controller:_cep,keyboardType:TextInputType.number,
            inputFormatters:[FilteringTextInputFormatter.digitsOnly,LengthLimitingTextInputFormatter(8),_CepFormatter()],
            decoration:InputDecoration(
              labelText:'CEP',hintText:'00000-000',prefixIcon:const Icon(Icons.markunread_mailbox_outlined),
              suffixIcon:_loadingCep
                ? const Padding(padding:EdgeInsets.all(14),child:SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)))
                : IconButton(tooltip:'Buscar CEP',onPressed:_cep.text.replaceAll(RegExp(r'\D'),'').length==8?()=>_lookupCep(_cep.text.replaceAll(RegExp(r'\D'),'')):null,icon:const Icon(Icons.search)),
            ),
            onChanged:_cepChanged,
            validator:(v)=>(v??'').replaceAll(RegExp(r'\D'),'').length==8?null:'Informe um CEP válido.',
          ),
          if(_cepMessage!=null)_hint(_cepMessage!,_mint),
          const SizedBox(height:10),
          _field(_street,'Rua / Logradouro',Icons.route_outlined,true),
          _field(_number,'Número da casa / apartamento',Icons.numbers_rounded,true,focus:_numberFocus),
          _field(_district,'Bairro',Icons.location_city_outlined,true),
          Row(children:[
            Expanded(child:_field(_city,'Cidade',Icons.apartment_rounded,true)),
            const SizedBox(width:8),
            SizedBox(width:76,child:_field(_uf,'UF',Icons.map_outlined,true,max:2)),
          ]),
          _field(_complement,'Complemento (opcional)',Icons.add_home_work_outlined,false),
          _field(_reference,'Ponto de referência',Icons.place_outlined,true,hint:'Ex.: portão preto, em frente à padaria'),
          _field(_note,'Recado para o entregador',Icons.edit_note_rounded,false,maxLines:3,hint:'Ex.: tocar a campainha ao chegar'),
        ])),
        const SizedBox(height:20),
        _heading(Icons.payments_rounded,const Color(0xFFB78CFF),'Pagamento','Selecione como deseja registrar'),
        _card(Column(children:[
          _paymentCard('PIX','QR Code e Copia e Cola demonstrativos',Icons.qr_code_2_rounded,_mint),
          _paymentCard('Cartão de Crédito','Registro local, sem captura de dados',Icons.credit_card_rounded,const Color(0xFF62A5FF)),
          _paymentCard('Boleto','Não há emissão bancária',Icons.receipt_long_rounded,const Color(0xFFFFB45E)),
          if(_payment=='PIX')const Padding(padding:EdgeInsets.only(top:10),child:Text('O QR Code demonstrativo será criado após registrar o pedido. Não é válido para pagamento.',style:TextStyle(fontSize:11,color:Colors.white60))),
        ])),
        const SizedBox(height:20),
        _heading(Icons.receipt_long_rounded,const Color(0xFFFFD36B),'Resumo do pedido','Confira os valores'),
        _card(Column(children:[
          ...store.cart.values.map((line)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
            Expanded(child:Text(line.quantity.toString()+'× '+line.product.name)),
            Text('R\$ '+(line.product.price*line.quantity).toStringAsFixed(2)),
          ]))),
          const Divider(),_money('Subtotal',store.subtotal),_money('Frete',store.shipping),
          _money('Desconto',-store.discount),const Divider(),_money('Total',store.total,true),
        ])),
        const SizedBox(height:18),
        FilledButton.icon(
          onPressed:_saving?null:_confirm,
          style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(54)),
          icon:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.lock_outline),
          label:Text(_saving?'Registrando...':'Confirmar pedido'),
        ),
        const Padding(padding:EdgeInsets.only(top:10),child:Text('Pedido salvo localmente. Nenhum pagamento real é processado.',textAlign:TextAlign.center,style:TextStyle(fontSize:11,color:Colors.white54))),
      ])),
    );
  }

  Widget _mapCard()=>Container(
    padding:const EdgeInsets.all(10),
    decoration:BoxDecoration(color:const Color(0xFF171827),borderRadius:BorderRadius.circular(20),border:Border.all(color:_cyan.withValues(alpha:.45)),boxShadow:const[BoxShadow(color:Color(0x221A7BD8),blurRadius:18)]),
    child:Column(children:[
      ClipRRect(
        borderRadius:BorderRadius.circular(14),
        child:SizedBox(height:245,child:Stack(children:[
          FlutterMap(
            mapController:_map,
            options:MapOptions(initialCenter:_center,initialZoom:12,onTap:(tap,point)=>_movePin(point)),
            children:[
              ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  -1, 0, 0, 0, 255,
                  0, -1, 0, 0, 255,
                  0, 0, -1, 0, 255,
                  0, 0, 0, 1, 0,
                ]),
                child: TileLayer(
                  urlTemplate:'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName:'com.bucktjra.app',
                  maxZoom:19,
                ),
              ),
              if(_point!=null)MarkerLayer(markers:[
                Marker(
                  point:_point!,width:56,height:62,
                  child:TweenAnimationBuilder<double>(
                    tween:Tween(begin:.4,end:1),duration:const Duration(milliseconds:550),curve:Curves.elasticOut,
                    builder:(context,scale,child)=>Transform.scale(scale:scale,child:child),
                    child:const Column(children:[
                      Icon(Icons.location_on,color:Color(0xFFFF5D8F),size:46),
                      Icon(Icons.circle,color:Colors.white,size:8),
                    ]),
                  ),
                ),
              ]),
              Positioned(right:9,top:9,child:Column(children:[
                _mapButton(Icons.add,()=>_map.move(_map.camera.center,_map.camera.zoom+1)),
                const SizedBox(height:7),
                _mapButton(Icons.remove,()=>_map.move(_map.camera.center,_map.camera.zoom-1)),
              ])),
              Positioned(left:8,bottom:7,child:Container(
                padding:const EdgeInsets.symmetric(horizontal:7,vertical:4),
                decoration:BoxDecoration(color:Colors.black.withValues(alpha:.72),borderRadius:BorderRadius.circular(7)),
                child:const Text('© OpenStreetMap contributors',style:TextStyle(fontSize:9,color:Colors.white70)),
              )),
            ],
          ),
          if(_point==null)const IgnorePointer(child:Center(child:DecoratedBox(
            decoration:BoxDecoration(color:Color(0xCC111522),borderRadius:BorderRadius.all(Radius.circular(12))),
            child:Padding(padding:EdgeInsets.all(10),child:Text('Busque o CEP ou use o GPS para posicionar o pino',textAlign:TextAlign.center,style:TextStyle(fontSize:11,color:Colors.white70))),
          ))),
        ])),
      ),
      const SizedBox(height:10),
      SizedBox(width:double.infinity,child:FilledButton.icon(
        onPressed:_loadingGps?null:_useGps,
        style:FilledButton.styleFrom(backgroundColor:_cyan,foregroundColor:const Color(0xFF07121B),minimumSize:const Size.fromHeight(48)),
        icon:_loadingGps?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Color(0xFF07121B))):const Icon(Icons.my_location_rounded),
        label:Text(_loadingGps?'Obtendo localização...':'Usar minha localização atual (GPS)'),
      )),
      if(_gpsMessage!=null)_hint(_gpsMessage!,_cyan),
      if(_point!=null)Padding(padding:const EdgeInsets.only(top:6),child:Text('GPS: '+_latitude!.toStringAsFixed(6)+', '+_longitude!.toStringAsFixed(6),style:const TextStyle(fontSize:10,color:Colors.white54))),
    ]),
  );

  Widget _mapButton(IconData icon,VoidCallback onTap)=>Material(
    color:const Color(0xE8191D2D),borderRadius:BorderRadius.circular(10),
    child:InkWell(borderRadius:BorderRadius.circular(10),onTap:onTap,child:SizedBox(width:37,height:37,child:Icon(icon,color:Colors.white,size:20))),
  );

  Widget _hint(String value,Color color)=>Align(alignment:Alignment.centerLeft,child:Padding(padding:const EdgeInsets.only(top:7),child:Text(value,style:TextStyle(fontSize:11,color:color))));

  Widget _heading(IconData icon,Color color,String title,String subtitle)=>Padding(
    padding:const EdgeInsets.only(bottom:10),
    child:Row(children:[
      Container(width:42,height:42,decoration:BoxDecoration(color:color.withValues(alpha:.14),borderRadius:BorderRadius.circular(13),border:Border.all(color:color.withValues(alpha:.7))),child:Icon(icon,color:color)),
      const SizedBox(width:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900)),
        Text(subtitle,style:const TextStyle(fontSize:11,color:Colors.white60)),
      ])),
    ]),
  );

  Widget _card(Widget child)=>Container(
    padding:const EdgeInsets.all(14),
    decoration:BoxDecoration(color:const Color(0xFF171827),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0x554F5C91)),boxShadow:const[BoxShadow(color:Color(0x221A7BD8),blurRadius:16)]),
    child:child,
  );

  Widget _field(TextEditingController c,String label,IconData icon,bool required,{FocusNode? focus,String? hint,int maxLines=1,int? max})=>Padding(
    padding:const EdgeInsets.only(top:9),
    child:TextFormField(
      controller:c,focusNode:focus,maxLines:maxLines,maxLength:max,textCapitalization:TextCapitalization.words,
      decoration:InputDecoration(labelText:label,hintText:hint,prefixIcon:Icon(icon,size:19),counterText:''),
      validator:required?(v)=>(v??'').trim().isEmpty?'Campo obrigatório.':null:null,
    ),
  );

  Widget _paymentCard(String value,String subtitle,IconData icon,Color color){
    final selected=_payment==value;
    return Padding(padding:const EdgeInsets.only(bottom:8),child:InkWell(
      borderRadius:BorderRadius.circular(13),onTap:()=>setState(()=>_payment=value),
      child:AnimatedContainer(
        duration:const Duration(milliseconds:180),padding:const EdgeInsets.all(12),
        decoration:BoxDecoration(color:selected?color.withValues(alpha:.12):const Color(0xFF10121E),borderRadius:BorderRadius.circular(13),border:Border.all(color:selected?color:const Color(0x334F5C91),width:selected?1.5:1)),
        child:Row(children:[
          Icon(icon,color:color,size:28),const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(value,style:const TextStyle(fontWeight:FontWeight.w800)),
            Text(subtitle,style:const TextStyle(fontSize:10,color:Colors.white60)),
          ])),
          Icon(selected?Icons.radio_button_checked:Icons.radio_button_off,color:selected?color:Colors.white38),
        ]),
      ),
    ));
  }

  Widget _money(String label,double value,[bool strong=false])=>Padding(
    padding:const EdgeInsets.symmetric(vertical:4),
    child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
      Text(label,style:TextStyle(fontWeight:strong?FontWeight.w900:FontWeight.normal)),
      Text((value<0?'- ':'')+'R\$ '+value.abs().toStringAsFixed(2).replaceAll('.',','),style:TextStyle(fontWeight:strong?FontWeight.w900:FontWeight.w600,color:strong?const Color(0xFFFFD36B):null,fontSize:strong?18:13)),
    ]),
  );
}

class _CepFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue,TextEditingValue newValue){
    final digits=newValue.text.replaceAll(RegExp(r'\D'),'');
    final formatted=digits.length>5?digits.substring(0,5)+'-'+digits.substring(5):digits;
    return TextEditingValue(text:formatted,selection:TextSelection.collapsed(offset:formatted.length));
  }
}

class _GpsError implements Exception {
  const _GpsError(this.message);
  final String message;
}
