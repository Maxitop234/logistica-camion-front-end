import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/eco_chofer_avatar.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../auth/application/auth_notifier.dart';
import '../../choferes/domain/avatar_config.dart';
import '../../privacidad/presentation/aviso_privacidad_widgets.dart';
import '../application/ruta_activa_notifier.dart';
import 'personalizar_avatar_dialog.dart';

/// Iniciales para el avatar: primera letra de las dos primeras palabras.
String iniciales(String nombre) {
  final partes = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((String p) => p.isNotEmpty)
      .take(2);
  final letras = partes.map((String p) => p.characters.first.toUpperCase());
  return letras.isEmpty ? '?' : letras.join();
}

/// Sección de perfil en la cabecera del chofer. En pantallas anchas muestra
/// su [EcoChoferAvatar], nombre y rol; en celular, solo el avatar (con el
/// nombre en el tooltip). En ambos casos al tocarla se abre "Mi perfil", desde
/// donde también puede personalizar su avatar.
class PerfilChoferHeader extends ConsumerWidget {
  const PerfilChoferHeader({super.key, required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authProvider);
    if (session == null) {
      return const SizedBox.shrink();
    }
    // Sesiones antiguas pueden no tener nombre guardado: se usa el correo.
    final nombre = (session.nombre?.trim().isNotEmpty ?? false)
        ? session.nombre!.trim()
        : session.email;
    final scheme = Theme.of(context).colorScheme;
    final avatar = EcoChoferAvatar(
      config: session.avatar,
      size: isWide ? 44 : 38,
      semanticLabel: 'Avatar de $nombre',
    );

    if (!isWide) {
      return Tooltip(
        message: 'Mi perfil: $nombre',
        child: Semantics(
          button: true,
          label: 'Mi perfil: $nombre',
          child: InkResponse(
            onTap: () => _mostrarPerfil(context, ref, nombre, session.email),
            radius: 26,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(child: ExcludeSemantics(child: avatar)),
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      label: 'Mi perfil: $nombre, chofer',
      child: Material(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () => _mostrarPerfil(context, ref, nombre, session.email),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300, minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 18, 6),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    avatar,
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            nombre,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                          Text(
                            'Chofer',
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _mostrarPerfil(
    BuildContext context,
    WidgetRef ref,
    String nombre,
    String email,
  ) {
    final patente = ref.read(rutaActivaProvider).value?.ruta?.camionPatente;
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return Consumer(
          builder: (BuildContext ctx, WidgetRef dialogRef, Widget? _) {
            final scheme = Theme.of(ctx).colorScheme;
            final avatarActual =
                dialogRef.watch(authProvider)?.avatar ??
                AvatarConfig.predeterminado;
            Widget fila(IconData icono, String etiqueta, String valor) =>
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(icono, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              etiqueta,
                              style: TextStyle(
                                fontSize: 14,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              valor,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
            return AlertDialog(
              actionsAlignment: MainAxisAlignment.center,
              actionsOverflowAlignment: OverflowBarAlignment.center,
              title: const Text('Mi perfil'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Center(
                        child: Column(
                          children: <Widget>[
                            EcoChoferAvatar(
                              config: avatarActual,
                              size: 88,
                              semanticLabel: 'Mi avatar actual',
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  showPersonalizarAvatarDialog(ctx),
                              icon: const Icon(
                                Icons.face_retouching_natural_rounded,
                              ),
                              label: const Text('Personalizar mi avatar'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      fila(Icons.badge_outlined, 'Nombre', nombre),
                      fila(Icons.alternate_email_rounded, 'Correo', email),
                      fila(Icons.work_outline_rounded, 'Rol', 'Chofer'),
                      fila(
                        Icons.local_shipping_outlined,
                        'Camión de la ruta de hoy',
                        patente ?? 'Sin ruta asignada',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          const BotonDescargarMisDatos(),
                          TextButton.icon(
                            onPressed: () => showAvisoPrivacidadDialog(ctx),
                            icon: const Icon(Icons.privacy_tip_outlined),
                            label: const Text('Aviso de privacidad'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
