import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/api/api_client.dart';
import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_notifier.dart';
import 'core/widgets/gradient_background.dart';
import 'core/zoom/eco_scale.dart';
import 'features/admin/presentation/admin_shell_screen.dart';
import 'features/auth/application/auth_notifier.dart';
import 'features/auth/data/almacen_sesion.dart';
import 'features/auth/domain/auth_session.dart';
import 'features/auth/presentation/cambiar_password_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/recuperacion_screens.dart';
import 'features/driver/presentation/driver_shell_screen.dart';
import 'features/reactivacion/presentation/cuenta_desactivada_screen.dart';
import 'features/privacidad/presentation/aviso_privacidad_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    // Un error al dibujar muestra un aviso, nunca la excepción ni la traza.
    ErrorWidget.builder = (FlutterErrorDetails _) => const Center(
      child: Text(mensajeErrorGeneral, textDirection: TextDirection.ltr),
    );
  }
  final prefs = await SharedPreferences.getInstance();
  // El token está en almacenamiento seguro (asíncrono): se lee y se migra
  // antes del primer cuadro para que no aparezca el login un instante.
  final sesion = await AlmacenSesion.cargar(
    almacen: const AlmacenSeguroPlataforma(),
    prefs: prefs,
  );
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        almacenSesionProvider.overrideWithValue(sesion),
      ],
      child: const EcoRutaApp(),
    ),
  );
}

/// Aplicación principal de EcoRuta Temuco (Somos Terranova).
///
/// El modo de tema (claro/oscuro/sistema) viene de [themeModeProvider], ya
/// leído de SharedPreferences, así que el primer cuadro sale con el tema
/// correcto. El degradado de fondo se pinta una sola vez detrás de todas las
/// pantallas.
class EcoRutaApp extends ConsumerWidget {
  const EcoRutaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'EcoRuta Temuco · Somos Terranova',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeModeProvider),
      // Cambio de tema inmediato: evita interpolar el tema en cada cuadro.
      themeAnimationDuration: Duration.zero,
      // El fondo no se escala; todo lo demás recibe la escala base.
      builder: (BuildContext context, Widget? child) =>
          GradientBackground(child: EcoRootScale(child: child!)),
      home: const AuthGate(),
    );
  }
}

/// Muestra el login o la vista que corresponde al rol de la sesión activa.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authProvider);
    ref.listen<String?>(authProvider.select((AuthSession? s) => s?.token), (
      String? antes,
      String? ahora,
    ) {
      // Al cerrar sesión (o si el token vence con la navegación abierta) se
      // vuelve a la raíz: ninguna pantalla de la sesión anterior queda encima.
      if (antes != null && ahora == null) {
        Navigator.of(context).popUntil((Route<void> r) => r.isFirst);
      }
    });
    if (session != null && session.debeCambiarPassword) {
      return const CambiarPasswordScreen();
    }
    if (session != null && session.avisoPrivacidadPendiente) {
      return const AvisoPrivacidadScreen();
    }
    final enlace = session == null ? enlaceDeRecuperacion(Uri.base) : null;
    if (enlace != null) {
      return RestablecerConEnlaceScreen(
        token: enlace.token,
        email: enlace.email,
      );
    }
    return switch (session?.role) {
      null => const LoginScreen(),
      UserRole.administrador => const AdminShellScreen(),
      UserRole.chofer =>
        session!.isActive
            ? const DriverShellScreen()
            : const CuentaDesactivadaScreen(),
    };
  }
}
