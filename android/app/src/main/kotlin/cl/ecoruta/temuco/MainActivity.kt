package cl.ecoruta.temuco

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var solicitudPendiente: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ecoruta/notificaciones")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "activas" -> resultado.success(notificacionesActivas())
                    "solicitar" -> solicitar(resultado)
                    else -> resultado.notImplemented()
                }
            }
    }

    private fun notificacionesActivas(): Boolean {
        val gestor = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return gestor.areNotificationsEnabled()
    }

    private fun solicitar(resultado: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            resultado.success(notificacionesActivas())
            return
        }
        if (solicitudPendiente != null) {
            resultado.success(false)
            return
        }
        solicitudPendiente = resultado
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), CODIGO_PERMISO)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode != CODIGO_PERMISO) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
            return
        }
        solicitudPendiente?.success(
            grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED,
        )
        solicitudPendiente = null
    }

    private companion object {
        const val CODIGO_PERMISO = 4101
    }
}
