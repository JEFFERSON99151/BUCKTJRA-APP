import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

import 'core/models/product.dart';
import 'innovation_lab/decision_engines.dart';
import 'navigation_core/navigation_profile.dart';
import 'seller_ecosystem/data/seller_repository.dart';

class SellerPrimePage extends StatefulWidget {
  const SellerPrimePage({super.key});
  @override
  State<SellerPrimePage> createState() => _SellerPrimePageState();
}

class _SellerPrimePageState extends State<SellerPrimePage> {
  final repo = SellerRepository.instance;
  final id = TextEditingController();
  final name = TextEditingController();
  final post = TextEditingController();
  final coupon = TextEditingController();
  List<Map<String, Object?>> sellers = [];
  String? selected;
  String category = 'Eletrônicos';
  String status = 'Cadastro e vitrine armazenados localmente.';
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final data = await repo.sellers();
      if (!mounted) return;
      setState(() { sellers = data; selected ??= data.isEmpty ? null : data.first['id'] as String; loading = false; });
    } catch (e) {
      if (mounted) setState(() { status = 'Erro no banco local: $e'; loading = false; });
    }
  }
  Future<void> _register() async {
    if (id.text.trim().isEmpty || name.text.trim().isEmpty) { setState(() => status = 'Preencha o CNPJ/ID e o nome da loja.'); return; }
    try {
      await repo.saveSeller({'id': id.text.trim(), 'business_id': id.text.trim(), 'name': name.text.trim(), 'category': category, 'bio': '', 'logo_url': '', 'banner_url': '', 'verified': 0});
      id.clear(); name.clear(); setState(() => status = 'Empresa cadastrada no SQLite deste aparelho.'); await _load();
    } catch (e) { setState(() => status = 'Falha ao cadastrar: $e'); }
  }
  Future<void> _follow() async {
    if (selected == null) return;
    await repo.follow(selected!, 'local-device');
    final count = await repo.followerCount(selected!);
    if (mounted) setState(() => status = 'Seguindo • $count seguidores registrados localmente.');
  }
  Future<void> _publish() async {
    if (selected == null || post.text.trim().isEmpty) return;
    await repo.publishPost(DateTime.now().microsecondsSinceEpoch.toString(), selected!, post.text);
    post.clear(); if (mounted) setState(() => status = 'Publicação salva no banco local.');
  }
  Future<void> _createCoupon() async {
    if (selected == null || coupon.text.trim().isEmpty) return;
    try {
      await repo.createCoupon(code: coupon.text, sellerId: selected!, discountPercent: 10, usageLimit: 20);
      coupon.clear(); if (mounted) setState(() => status = 'Cupom de 10% criado para até 20 utilizações.');
    } catch (e) { if (mounted) setState(() => status = 'Cupom inválido ou já existente: $e'); }
  }
  Future<void> _export() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/bucktjra_sellers_export.json');
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert({'exported_at': DateTime.now().toUtc().toIso8601String(), 'sellers': await repo.sellers()}));
      if (mounted) setState(() => status = 'JSON exportado para ${file.path}');
    } catch (e) { if (mounted) setState(() => status = 'Erro na exportação: $e'); }
  }
  @override
  void dispose() { id.dispose(); name.dispose(); post.dispose(); coupon.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Seller Hub • Espaço Corporativo')),
    body: loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Cadastro de empresa', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      TextField(controller: id, decoration: const InputDecoration(labelText: 'CNPJ / ID corporativo')),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Nome da loja')),
      DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Categoria'), items: ['Eletrônicos','Casa','Moda','Esportes','Acessórios'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => category = v ?? category)),
      const SizedBox(height: 10),
      FilledButton.icon(onPressed: _register, icon: const Icon(Icons.business), label: const Text('Cadastrar empresa')),
      const Divider(height: 32),
      const Text('Vitrine e canal de seguidores', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      if (sellers.isEmpty) const Text('Cadastre uma empresa para abrir sua vitrine.') else ...[
        DropdownButtonFormField<String>(value: selected, decoration: const InputDecoration(labelText: 'Loja'), items: sellers.map((s) => DropdownMenuItem(value: s['id'] as String, child: Text(s['name'] as String))).toList(), onChanged: (v) => setState(() => selected = v)),
        FilledButton.icon(onPressed: _follow, icon: const Icon(Icons.person_add_alt_1), label: const Text('Seguir / Atualizar seguidores')),
        TextField(controller: post, decoration: const InputDecoration(labelText: 'Novidade da loja')),
        OutlinedButton.icon(onPressed: _publish, icon: const Icon(Icons.post_add), label: const Text('Publicar no feed')),
        TextField(controller: coupon, decoration: const InputDecoration(labelText: 'Código do cupom (10%)')),
        OutlinedButton.icon(onPressed: _createCoupon, icon: const Icon(Icons.confirmation_number_outlined), label: const Text('Criar cupom')),
        OutlinedButton.icon(onPressed: _export, icon: const Icon(Icons.file_upload_outlined), label: const Text('Exportar lojas para JSON')),
      ],
      Padding(padding: const EdgeInsets.only(top: 14), child: Text(status)),
      const Text('O banco e o JSON são locais. A exportação não ativa sincronização entre aparelhos nem autenticação corporativa.', style: TextStyle(fontSize: 11, color: Colors.grey)),
    ]),
  );
}

class NavigationPrimePage extends StatefulWidget {
  const NavigationPrimePage({super.key});
  @override
  State<NavigationPrimePage> createState() => _NavigationPrimePageState();
}
class _NavigationPrimePageState extends State<NavigationPrimePage> {
  final map = MapController();
  final search = TextEditingController();
  BucktjraMapLayer layer = BucktjraMapLayer.urban;
  LatLng current = const LatLng(-23.5505, -46.6333);
  LatLng? destination;
  String status = 'Pesquise um endereço ou use sua localização.';
  bool locating = false;
  Future<void> _locate() async {
    setState(() => locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) throw Exception('Permissão de localização não concedida.');
      final p = await Geolocator.getCurrentPosition();
      setState(() { current = LatLng(p.latitude, p.longitude); destination = null; status = 'Localização atualizada.'; });
      map.move(current, 15);
    } catch (e) { setState(() => status = 'Localização indisponível: $e'); }
    finally { if (mounted) setState(() => locating = false); }
  }
  Future<void> _searchAddress() async {
    if (search.text.trim().isEmpty) return;
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {'q': search.text.trim(), 'format': 'jsonv2', 'limit': '1'});
      final response = await http.get(uri, headers: {'User-Agent': 'BUCKTJRA-APP/1.0'});
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
      final list = jsonDecode(response.body) as List<dynamic>;
      if (list.isEmpty) throw Exception('Endereço não encontrado.');
      final item = list.first as Map<String, dynamic>;
      final point = LatLng(double.parse(item['lat'] as String), double.parse(item['lon'] as String));
      setState(() { destination = point; status = item['display_name'] as String? ?? 'Destino encontrado'; });
      map.move(point, 15);
    } catch (e) { setState(() => status = 'Busca não concluída: $e'); }
  }
  @override
  void dispose() { search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final points = destination == null ? <LatLng>[] : [current, destination!];
    final route = destination == null ? null : DeliveryRouteEstimate.estimate(points);
    return Scaffold(
      appBar: AppBar(title: const Text('GPS Tático • Mapas HD'), actions: [IconButton(onPressed: locating ? null : _locate, icon: const Icon(Icons.my_location))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(10), child: Row(children: [
          Expanded(child: TextField(controller: search, textInputAction: TextInputAction.search, onSubmitted: (_) => _searchAddress(), decoration: const InputDecoration(hintText: 'Buscar rua ou endereço', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()))),
          IconButton(onPressed: _searchAddress, icon: const Icon(Icons.arrow_forward)),
        ])),
        SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: BucktjraMapLayer.values.map((v) => Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: ChoiceChip(label: Text(v.label), selected: layer == v, onSelected: (_) => setState(() => layer = v)))).toList())),
        Expanded(child: FlutterMap(mapController: map, options: MapOptions(initialCenter: current, initialZoom: 12, onTap: (_, point) => setState(() { destination = point; status = 'Destino marcado no mapa.'; })), children: [
          TileLayer(urlTemplate: layer.tileUrl, userAgentPackageName: 'com.bucktjra.bucktjra_app'),
          if (destination != null) PolylineLayer(polylines: [Polyline(points: points, color: Colors.cyanAccent, strokeWidth: 4)]),
          MarkerLayer(markers: [Marker(point: current, width: 42, height: 42, child: const Icon(Icons.my_location, color: Colors.blueAccent, size: 30)), if (destination != null) Marker(point: destination!, width: 42, height: 42, child: const Icon(Icons.location_on, color: Colors.redAccent, size: 38))]),
        ])),
        Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(status, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (route != null) Text('Distância linear: ${route.distanceKm.toStringAsFixed(2)} km • ETA estimado: ${route.eta.inMinutes} min', style: const TextStyle(fontWeight: FontWeight.bold)),
          const Text('Estimativa em linha reta, não navegação viária nem trânsito em tempo real.', style: TextStyle(fontSize: 11, color: Colors.grey)),
        ])),
      ]),
    );
  }
}

class InnovationPrimePage extends StatefulWidget {
  const InnovationPrimePage({super.key, required this.product});
  final Product product;
  @override
  State<InnovationPrimePage> createState() => _InnovationPrimePageState();
}
class _InnovationPrimePageState extends State<InnovationPrimePage> {
  final offer = TextEditingController();
  DateTime? capsuleDate;
  String result = '';
  @override
  void dispose() { offer.dispose(); super.dispose(); }
  void _negotiate() {
    final value = double.tryParse(offer.text.replaceAll(',', '.'));
    if (value == null || value <= 0) { setState(() => result = 'Informe uma proposta válida.'); return; }
    final decision = SmartNegotiationEngine.evaluate(listPrice: widget.product.price, costBasis: widget.product.price * .75, offer: value);
    setState(() => result = decision.status == 'accepted' ? 'Proposta aceita na simulação: R\$ ${decision.amount.toStringAsFixed(2)}.' : 'Contraproposta simulada: R\$ ${decision.amount.toStringAsFixed(2)}. ${decision.reason}');
  }
  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Scaffold(appBar: AppBar(title: const Text('Laboratório de Inovação')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(p.name, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      const Text('Raio-X técnico', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ...p.specifications.map((s) => ListTile(dense: true, leading: const Icon(Icons.biotech), title: Text(s))),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Comparador de valor', style: TextStyle(fontWeight: FontWeight.bold)),
        Text('Preço atual: R\$ ${p.price.toStringAsFixed(2)}'),
        Text('Avaliação: ${p.rating.toStringAsFixed(1)} / 5 • ${p.reviewCount} avaliações'),
        Text('Estoque informado: ${p.stock}'),
      ]))),
      const Divider(height: 30),
      const Text('Negociação inteligente (simulação local)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      TextField(controller: offer, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Sua proposta (R\$)')),
      FilledButton(onPressed: _negotiate, child: const Text('Analisar proposta')),
      if (result.isNotEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(result)),
      const Divider(height: 30),
      const Text('Cápsula do Tempo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const Text('Agende um lembrete local para rever o preço.'),
      OutlinedButton.icon(onPressed: () async {
        final selected = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)), initialDate: DateTime.now().add(const Duration(days: 7)));
        if (selected != null) setState(() => capsuleDate = selected);
      }, icon: const Icon(Icons.schedule), label: Text(capsuleDate == null ? 'Agendar lembrete' : 'Rever em ${capsuleDate!.day}/${capsuleDate!.month}/${capsuleDate!.year}')),
    ]));
  }
}
