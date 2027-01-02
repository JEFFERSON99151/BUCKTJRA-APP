import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum BucktjraMapLayer { urban, satellite, terrain, tactical }
extension BucktjraMapLayerDetails on BucktjraMapLayer {
  String get label => switch(this) { BucktjraMapLayer.urban=>'Mapa urbano', BucktjraMapLayer.satellite=>'Satélite', BucktjraMapLayer.terrain=>'Terreno', BucktjraMapLayer.tactical=>'Tático noturno' };
  String get tileUrl => switch(this) { BucktjraMapLayer.urban=>'https://tile.openstreetmap.org/{z}/{x}/{y}.png', BucktjraMapLayer.satellite=>'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}', BucktjraMapLayer.terrain=>'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png', BucktjraMapLayer.tactical=>'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png' };
}
@immutable
class DeliveryRouteEstimate {
  const DeliveryRouteEstimate({required this.distanceKm,required this.eta,required this.averageSpeedKmh,required this.points});
  final double distanceKm; final Duration eta; final double averageSpeedKmh; final List<LatLng> points;
  static DeliveryRouteEstimate estimate(List<LatLng> points,{double averageSpeedKmh=28}) {
    if(points.length<2||averageSpeedKmh<=0) throw ArgumentError('Rota ou velocidade inválida.');
    const distance=Distance(); var meters=0.0;
    for(var i=1;i<points.length;i++){meters+=distance.as(LengthUnit.Meter,points[i-1],points[i]);}
    final km=meters/1000;
    return DeliveryRouteEstimate(distanceKm:km,eta:Duration(seconds:(km/averageSpeedKmh*3600).ceil()),averageSpeedKmh:averageSpeedKmh,points:List.unmodifiable(points));
  }
}
