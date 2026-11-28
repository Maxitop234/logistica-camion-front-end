import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/eco_card.dart';

/// Punto importado que aún no tiene coordenadas.
class PuntoSinUbicacion {
  const PuntoSinUbicacion({
    required this.id,
    required this.nombre,
    this.direccion,
    this.sector,
  });

  final int id;
  final String nombre;
  final String? direccion;
  final String? sector;
}

final puntosSinUbicacionProvider =
    FutureProvider.autoDispose<List<PuntoSinUbicacion>>((Ref ref) async {
      final json = await ref
          .watch(apiClientProvider)
          .send('GET', '/puntos-por-ubicar');
      final datos = json is Map<String, dynamic> ? json['data'] : null;
      return <PuntoSinUbicacion>[
        if (datos is List<dynamic>)
          for (final Object? p in datos)
            if (p case <String, dynamic>{
              'id': final int id,
              'nombre': final String nombre,
              'url': Object? _,
            })
              PuntoSinUbicacion(
                id: id,
                nombre: nombre,
                direccion: p['direccion'] as String?,
                sector: p['sector'] as String?,
              ),
      ];
    });

/// Lista plegable «Sin ubicación»; [onUbicar] pide elegir el lugar en el mapa.
class SinUbicacionCard extends ConsumerWidget {
  const SinUbicacionCard({super.key, required this.onUbicar});

  final ValueChanged<PuntoSinUbicacion> onUbicar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista =
        ref.watch(puntosSinUbicacionProvider).value ??
        const <PuntoSinUbicacion>[];
    if (lista.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: EcoCard(
        child: ExpansionTile(
          leading: const Icon(Icons.location_off_outlined),
          title: Text('Sin ubicación (${lista.length})'),
          children: <Widget>[
            for (final PuntoSinUbicacion p in lista.take(50))
              ListTile(
                title: Text(p.nombre),
                subtitle: Text(
                  <String?>[p.sector, p.direccion].nonNulls.join(' · '),
                ),
                trailing: TextButton(
                  onPressed: () => onUbicar(p),
                  child: const Text('Ubicar'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
