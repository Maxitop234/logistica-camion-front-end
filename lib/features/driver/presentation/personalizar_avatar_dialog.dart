import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/eco_chofer_avatar.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../auth/application/auth_notifier.dart';
import '../../choferes/domain/avatar_config.dart';
import '../data/chofer_avatar_repository.dart';

/// Abre el diálogo para personalizar el avatar vectorial del chofer con vista
/// previa en vivo y persistencia en `/api/v1/chofer/avatar`.
Future<void> showPersonalizarAvatarDialog(BuildContext context) {
  return showEcoDialog<void>(
    context: context,
    builder: (BuildContext _) => const _PersonalizarAvatarDialog(),
  );
}

class _PersonalizarAvatarDialog extends ConsumerStatefulWidget {
  const _PersonalizarAvatarDialog();

  @override
  ConsumerState<_PersonalizarAvatarDialog> createState() =>
      _PersonalizarAvatarDialogState();
}

class _PersonalizarAvatarDialogState
    extends ConsumerState<_PersonalizarAvatarDialog> {
  late AvatarConfig _config;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _config = ref.read(authProvider)?.avatar ?? AvatarConfig.predeterminado;
  }

  Future<void> _guardar() async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final guardado = await ref
          .read(choferAvatarRepositoryProvider)
          .actualizar(_config);
      await ref.read(authProvider.notifier).actualizarAvatar(guardado);
      if (mounted) {
        Navigator.of(context).pop();
        showEcoSnackBar(messenger, 'Avatar actualizado.', zoom: zoom);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Personalizar mi avatar'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Column(
                  children: <Widget>[
                    EcoChoferAvatar(
                      config: _config,
                      size: 112,
                      semanticLabel: 'Vista previa de mi avatar',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Vista previa en vivo',
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const _SeccionTitulo('Peinado / estilo'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final AvatarOpcion op in avatarPeinados)
                    _OpcionBoton(
                      etiqueta: op.etiqueta,
                      seleccionado: _config.peinado == op.id,
                      onPressed: _guardando
                          ? null
                          : () => setState(
                              () => _config = _config.copyWith(peinado: op.id),
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const _SeccionTitulo('Color de pelo'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final AvatarOpcion op in avatarColoresPelo)
                    _OpcionBoton(
                      etiqueta: op.etiqueta,
                      muestraColor: op.colorHex != null
                          ? Color(op.colorHex!)
                          : null,
                      seleccionado: _config.colorPelo == op.id,
                      onPressed: _guardando
                          ? null
                          : () => setState(
                              () =>
                                  _config = _config.copyWith(colorPelo: op.id),
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const _SeccionTitulo('Tono de piel'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final AvatarOpcion op in avatarTonosPiel)
                    _OpcionBoton(
                      etiqueta: op.etiqueta,
                      muestraColor: op.colorHex != null
                          ? Color(op.colorHex!)
                          : null,
                      seleccionado: _config.tonoPiel == op.id,
                      onPressed: _guardando
                          ? null
                          : () => setState(
                              () => _config = _config.copyWith(tonoPiel: op.id),
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _guardando
                    ? null
                    : () => setState(
                        () =>
                            _config = _config.copyWith(lentes: !_config.lentes),
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Usar lentes',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              _config.lentes ? 'Con lentes' : 'Sin lentes',
                              style: TextStyle(
                                fontSize: 14,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _config.lentes,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onChanged: _guardando
                            ? null
                            : (bool valor) => setState(
                                () => _config = _config.copyWith(lentes: valor),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: _guardando
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar avatar'),
        ),
      ],
    );
  }
}

class _SeccionTitulo extends StatelessWidget {
  const _SeccionTitulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    );
  }
}

class _OpcionBoton extends StatelessWidget {
  const _OpcionBoton({
    required this.etiqueta,
    required this.seleccionado,
    required this.onPressed,
    this.muestraColor,
  });

  final String etiqueta;
  final bool seleccionado;
  final VoidCallback? onPressed;
  final Color? muestraColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final contenido = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (muestraColor != null) ...<Widget>[
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: muestraColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: seleccionado ? scheme.onPrimary : scheme.outline,
                width: 1.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          etiqueta,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );

    if (seleccionado) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: contenido,
      );
    }

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
      child: contenido,
    );
  }
}
