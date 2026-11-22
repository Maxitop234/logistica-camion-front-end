import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/eco_colors.dart';

/// Tarjeta estándar: esquinas redondeadas y sombra suave (viene del tema).
class EcoCard extends StatelessWidget {
  const EcoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Banner de cabecera de color sólido, con ícono, título y subtítulo.
class EcoHeroBanner extends StatelessWidget {
  const EcoHeroBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final textos = Theme.of(context).textTheme;
    return SizedBox(
      width: double.infinity,
      child: Card(
        // Color sólido y apenas translúcido, igual que las demás tarjetas.
        color: eco.hero.withValues(alpha: AppTheme.opacidadTarjeta),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.espacioM + AppTheme.espacioXs),
          child: Column(
            children: <Widget>[
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppTheme.espacioM,
                runSpacing: AppTheme.espacioS,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(AppTheme.espacioS),
                    decoration: BoxDecoration(
                      color: eco.onHero.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: eco.onHero, size: 28),
                  ),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textos.titleLarge?.copyWith(
                      color: eco.onHero,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.espacioS),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.anchoTexto,
                ),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: textos.bodyMedium?.copyWith(
                    color: eco.onHeroSuave,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Etiqueta pequeña con ícono y texto (datos resumidos dentro de tarjetas).
class EcoInfoChip extends StatelessWidget {
  const EcoInfoChip({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radioControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 20, color: scheme.onSecondaryContainer),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Insignia de estado (por ejemplo, nivel de llenado de una parada).
/// [ok] usa los colores de éxito; si no, los de "pendiente".
class EcoStatusBadge extends StatelessWidget {
  const EcoStatusBadge({super.key, required this.label, required this.ok});

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: ok ? eco.exitoContenedor : eco.pendienteContenedor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: ok ? eco.onExitoContenedor : eco.onPendienteContenedor,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}

/// Encabezado de sección: título centrado, descripción opcional (a la
/// izquierda dentro de un bloque de ancho legible) y acciones centradas.
class EcoEncabezadoSeccion extends StatelessWidget {
  const EcoEncabezadoSeccion({
    super.key,
    required this.titulo,
    this.descripcion,
    this.acciones = const <Widget>[],
  });

  final String titulo;
  final String? descripcion;
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: <Widget>[
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (descripcion != null) ...<Widget>[
          const SizedBox(height: AppTheme.espacioS),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppTheme.anchoTexto),
            child: Text(
              descripcion!,
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ),
        ],
        if (acciones.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppTheme.espacioM),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTheme.espacioS + AppTheme.espacioXs,
            runSpacing: AppTheme.espacioS + AppTheme.espacioXs,
            children: acciones,
          ),
        ],
      ],
    );
  }
}

/// Estado vacío: ícono y mensaje centrados, con una acción opcional.
class EcoEstadoVacio extends StatelessWidget {
  const EcoEstadoVacio({
    super.key,
    required this.mensaje,
    this.icono = Icons.inbox_outlined,
    this.accion,
  });

  final String mensaje;
  final IconData icono;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.espacioL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icono, size: 40, color: scheme.onSurfaceVariant),
            const SizedBox(height: AppTheme.espacioS),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
            ),
            if (accion != null) ...<Widget>[
              const SizedBox(height: AppTheme.espacioM),
              accion!,
            ],
          ],
        ),
      ),
    );
  }
}
