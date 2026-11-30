# Manual de Vistas — EcoRuta Temuco

Qué puede hacer cada usuario en cada vista. EcoRuta tiene dos perfiles: **Administrador** y **Chofer**.

**Mensajes generales de conexión** (pueden aparecer en cualquier vista):

- "Sin conexión con el servidor."
- "El servidor no responde. Revisa tu conexión." (tras 30 segundos sin respuesta).
- "La sesión expiró." La aplicación vuelve al inicio de sesión.
- Cuando una vista no puede cargar sus datos, muestra el error y el botón "Reintentar".

---

## 1. Inicio de sesión

### Propósito
Identificar al usuario y llevarlo al portal que corresponde a su rol.

### Cómo se accede
Es la primera pantalla cuando no hay una sesión iniciada. La sesión queda guardada en el dispositivo: al volver a abrir la aplicación no se pide de nuevo mientras no venza ni se cierre.

### Elementos de la pantalla
- Logo, título "EcoRuta Temuco" y texto "Somos Terranova · Inicia sesión".
- Campo "Correo electrónico".
- Campo "Contraseña", con botón para "Mostrar contraseña" u "Ocultar contraseña".
- Botón "Ingresar".
- Enlace "¿Olvidaste tu contraseña?" (solo si el servidor tiene habilitada la recuperación por correo).
- Aviso, cuando la sesión anterior venció: "Tu sesión venció. Inicia sesión de nuevo; lo que tenías pendiente de enviar se conserva."

### Acciones

**Iniciar sesión**
1. Escribir el correo en "Correo electrónico". Si no contiene "@": "Ingresa un correo válido".
2. Escribir la contraseña en "Contraseña". Si está vacía: "Ingresa tu contraseña".
3. Pulsar "Ingresar" (o confirmar con el teclado).
4. Según el rol:
   - Administrador: se abre el portal en la vista "Mapa".
   - Chofer activo: se abre el portal en la vista "Mi ruta".
   - Chofer desactivado: se abre la pantalla "Cuenta desactivada".

**Verificación en dos pasos** (administradores que la tienen activa)
1. Después de "Ingresar" aparece el texto "Ingresa el código de 6 dígitos de tu app autenticadora."
2. Escribir el código en "Código" y pulsar "Verificar".
3. Si no se tiene la aplicación autenticadora: pulsar "Usar un código de recuperación", escribirlo en "Código de recuperación" y pulsar "Verificar". Cada código de recuperación sirve una sola vez. "Usar el código de la app" vuelve al modo anterior.
4. "Volver" regresa al formulario de correo y contraseña.

**Cambio obligatorio de contraseña** (primer ingreso o contraseña restablecida)
1. Se muestra la pantalla "Elige una contraseña nueva" con el texto "Por seguridad debes cambiar la contraseña que te entregaron antes de usar la app."
2. Completar "Contraseña actual", "Contraseña nueva (mínimo 10)" y "Repite la contraseña nueva".
3. Pulsar "Cambiar contraseña". Se accede al portal.
4. Alternativa: "Cerrar sesión".

**Recuperar la contraseña por correo** (solo administradores, si está habilitado)
1. Pulsar "¿Olvidaste tu contraseña?". Se abre "Recuperar contraseña".
2. Escribir el correo y pulsar "Enviar enlace".
3. La respuesta es siempre neutra: si el correo corresponde a un administrador, se envía un enlace de un solo uso que vence en 60 minutos.
4. Al abrir el enlace aparece "Nueva contraseña" con la cuenta indicada. Completar "Contraseña nueva (mínimo 10)" y "Repite la contraseña nueva" y pulsar "Cambiar contraseña".
5. Mensaje final: "Contraseña restablecida. Ya puedes iniciar sesión." Pulsar "Ir al inicio de sesión".

### Restricciones y reglas
- **Contraseña nueva:** mínimo 10 y máximo 128 caracteres; no puede ser una contraseña común, una repetición o secuencia simple. Debe ser distinta de la actual. Mensajes del formulario: "Campo obligatorio", "Mínimo 10 caracteres", "Las contraseñas no coinciden".
- Tras 5 intentos fallidos el acceso se bloquea temporalmente: "Demasiados intentos. Espera un minuto e intenta de nuevo."
- La verificación en dos pasos vence a los 5 minutos y admite hasta 5 intentos; si vence o se agotan, hay que iniciar sesión otra vez.
- Una cuenta de administrador desactivada no puede ingresar.
- Duración de la sesión: 12 horas para el administrador y 30 días para el chofer (valores configurables en el servidor).
- No existe registro público de cuentas.

### Estados especiales
- **Cargando:** el botón "Ingresar" muestra un indicador y queda bloqueado.
- **Errores:** "Correo o contraseña incorrectos.", "La cuenta está desactivada.", "Revisa el correo y la contraseña.", "El código no es correcto.", "Error del servidor (código).", "Tu rol no tiene una vista disponible en esta aplicación.", "El enlace no es válido o venció.", "No se pudo enviar la solicitud."
- **Sin conexión:** "Sin conexión con el servidor." No es posible iniciar sesión sin conexión.

---

## 2. Perfil Administrador

**Elementos comunes a todas las vistas**
- Cabecera "Portal Administrador · EcoRuta Temuco" (en celular, "Admin · EcoRuta"), con los botones "Notificaciones", "Configuración" y "Cerrar sesión".
- Menú con las vistas "Mapa", "Rutas", "Analítica", "Camiones", "Choferes", "Sensores" y "Admins". Es lateral en pantallas anchas e inferior en celular.
- En pantallas anchas hay controles de zoom independientes para el menú y la vista: "Reducir", "Agrandar" y "Restablecer" (pulsando el porcentaje), entre 80 % y 160 %.
- **Mapas:** botones "Acercar mapa", "Alejar mapa", "Centrar mapa" y "Pantalla completa" / "Salir de pantalla completa". El área del mapa está limitada a Temuco y Padre Las Casas.

## 2.1 Mapa

### Propósito
Monitorear los camiones en tiempo real y administrar los puntos de reciclaje. Título de la vista: "Mapa GPS de Flota en Vivo".

### Cómo se accede
Menú "Mapa". Es la vista inicial del administrador.

### Elementos de la pantalla
- Indicadores: "En ruta: X / Y", "Listos para recolectar: X / Y" (puntos activos en estado Alto o Lleno) y "Actualizado (hora) · cada 12 s".
- Botones "Actualizar" y "Nuevo punto".
- Selector "Puntos en el mapa": "Recolección de hoy (día, N sectores)", cada sector, "Sin sector" (si hay puntos sin sector) y "Todos los sectores". La elección se recuerda en el equipo.
- Mapa con puntos de reciclaje y camiones.
- Leyenda de llenado:

| Estado | Nivel | Color |
|---|---|---|
| Vacío | 0–10 % | Verde |
| Bajo | 11–40 % | Tono secundario del tema |
| Medio | 41–70 % | Tono terciario del tema |
| Alto | 71–89 % | Ámbar |
| Lleno | 90–100 % | Rojo |

- Los puntos inactivos se ven en gris. Los condominios usan ícono de edificio y los puntos en calle, ícono de contenedor.
- "Camión en ruta" en la leyenda; los camiones que no están en ruta se ven en gris.
- Selector de lista "Camiones (N)" / "Contenedores (N)".
- **Tarjetas de camión:** avatar, patente, chofer, velocidad, kilómetros reales y antigüedad de la señal (o "En planta"), estado de señal ("En línea", "Señal atrasada", "Sin señal"), "Paradas X de Y" y barra de avance.
- **Tarjetas de contenedor:** nombre, tipo, dirección, barra y estado de llenado, origen del dato (sensor, "Manual" o "Chofer"), "Inactivo" si corresponde, altura, batería y hora de actualización. Se ordenan primero los activos y de mayor a menor llenado.

### Acciones

**Actualizar la información**
1. Pulsar "Actualizar". (La posición de los camiones además se actualiza sola.)

**Ver el detalle de un camión**
1. Tocar el camión en el mapa o su tarjeta.
2. Se abre "Camión (patente)" con marca y modelo, "En ruta" o "En planta", estado de señal, "Chofer asignado", velocidad, antigüedad, coordenadas, kilómetros reales y estimados, y "Avance de paradas".
3. Si tiene ruta activa, pulsar "Ver traza real": el mapa muestra el recorrido real y el planificado.
4. Para quitarlo, pulsar "Ocultar traza".
5. "Cerrar" cierra el detalle.

**Crear un punto de reciclaje**
1. Pulsar "Nuevo punto" ("Cancelar" sale del modo).
2. Tocar el lugar en el mapa o pulsar "Elegir centro".
3. En el diálogo "Nuevo punto de reciclaje":
   - Ajustar la ubicación tocando el mapa del diálogo o editando latitud y "Longitud".
   - "Nombre automático": activado, completa nombre y dirección según OpenStreetMap al mover el marcador; si se escribe el nombre a mano, se desactiva.
   - "Nombre del punto" (mínimo 3 caracteres).
   - "Tipo de punto": "Condominio" o "Punto en calle".
   - "Sector": un sector o "Automático (el más cercano, queda por revisar)".
   - "Dirección o referencia" (mínimo 3 caracteres).
   - "Nivel (%)": 0 a 100; vacío deja el punto "sin medición".
   - "Altura (cm)": 30 a 500 (por omisión 120).
   - "Código ESP32 (opcional)": no puede repetirse.
4. Pulsar "Crear punto". Mensaje: "Punto «nombre» creado en el mapa."

**Ver el detalle de un punto**
1. Tocar el punto en el mapa o su tarjeta.
2. Se muestra nombre, tipo, "Activo"/"Inactivo", sensor o "Modo manual", dirección, coordenadas, "Nivel de llenado", origen y fecha, "Altura calibrada", batería, último reporte del sensor y "Últimas mediciones".

**Editar un punto**
1. En el detalle, pulsar "Editar punto".
2. Cambiar los campos del diálogo "Editar punto de reciclaje".
3. Pulsar "Guardar cambios". Mensaje: "Punto «nombre» actualizado."

**Ajustar el nivel manualmente**
1. En el detalle, pulsar "Ajustar nivel".
2. En "Ajustar nivel manual", mover el control (0–100 %).
3. Pulsar "Guardar nivel". Mensaje: "Nivel actualizado manualmente a N %."

**Desactivar o reactivar un punto**
1. En el detalle, pulsar "Desactivar" o "Reactivar".
2. Confirmar en "Desactivar punto" o "Reactivar punto".
3. Mensaje: "Punto «nombre» desactivado." o "Punto «nombre» reactivado."

### Restricciones y reglas
- Las coordenadas de un punto deben estar dentro de la zona Temuco–Padre Las Casas.
- No se puede desactivar un punto incluido en una ruta en curso: "No se puede desactivar el punto: está en una ruta en curso. Espera a que el chofer la finalice."
- Un punto desactivado no se considera en rutas nuevas ni acepta lecturas de sensor.
- Al editar, el nivel solo se registra si se cambió.
- Validaciones del formulario: "Campo obligatorio", "Escribe al menos 3 caracteres", "Latitud inválida", "Longitud inválida", "Entre 0 y 100", "Entre 30 y 500".

### Estados especiales
- **Cargando:** barra de progreso; "Cargando sectores..."; "Consultando ubicación en OpenStreetMap...".
- **Vacío:** "No hay camiones activos transmitiendo ubicación por el momento."; "Aún no hay puntos de reciclaje registrados. Usa «Nuevo punto» para ubicar uno en el mapa."; "Hoy (día) no hay sectores con recolección programada. Elige un sector o «Todos los sectores»."; "Este filtro no tiene puntos de reciclaje."; "Aún no hay mediciones registradas para este punto."
- **Error:** "No se pudo cargar la posición en vivo de la flota.", "No se pudieron cargar los puntos de reciclaje.", con "Reintentar". Si no se cargan los sectores, el formulario avisa que el sector no cambiará o se asignará el más cercano. Si no se obtiene el nombre de la ubicación, se puede escribir a mano.
- **Sin conexión:** se conserva la última información de la flota ya cargada; no se pueden guardar cambios.

## 2.2 Rutas

### Propósito
Generar y supervisar las rutas de recolección y revisar las calles donde los camiones se desvían. Título de la vista: "Generador de Rutas Dinámicas".

### Cómo se accede
Menú "Rutas".

### Elementos de la pantalla
- **"Generador de rutas dinámicas":** botón "Fecha de la ruta nueva: (fecha)", selector "Elegir por chofer" / "Elegir por camión", campos "Chofer" y "Camión", y botón "Generar ruta".
- **"Rutas":** filtros "Todas", "Planificada", "En curso", "Completada" y "Cancelada".
- Tarjetas de rutas en curso y planificadas: número, estado, fecha, camión, chofer, barra de avance y datos (paradas atendidas, km, minutos estimados, puntos excluidos).
- "Completadas y canceladas": una línea por ruta, con el motivo si fue cancelada, y "Ver más".
- **"Calles problemáticas":** tramos con desvíos repetidos.

La fecha solo se usa para generar; el listado muestra las rutas de todas las fechas.

### Acciones

**Generar una ruta**
1. Pulsar "Fecha de la ruta nueva" y elegir la fecha.
2. Elegir "Elegir por chofer" o "Elegir por camión".
3. Seleccionar el primer campo. Si ya tiene pareja asignada, el otro campo se completa y queda bloqueado ("asignado automáticamente"); si no, elegir un recurso libre.
4. Pulsar "Generar ruta".
5. Mensaje: "Ruta #N generada con X paradas · Y km. Está en la lista de abajo; usa "Ver detalle" para ver el mapa." La ruta nueva aparece resaltada.

**Ver el detalle de una ruta**
1. Pulsar "Ver detalle" (o tocar una ruta cerrada).
2. Se muestra el resumen, el mapa (planta, paradas numeradas) y "Paradas en orden" con distancia, duración, llegada estimada u hora de recolección.
3. En rutas en curso o completadas con recorrido registrado: línea azul para el recorrido real, rojo tenue para lo planificado que no se siguió, posición actual del camión (si está en curso) y la lista "Desvíos detectados" con hora, distancia y motivo.
4. Pulsar "Cerrar" (ícono) para salir.

**Cancelar una ruta**
1. En una ruta planificada o en curso, pulsar "Cancelar ruta".
2. En "Cancelar la ruta #N", escribir el "Motivo" (obligatorio, mínimo 5 y máximo 255 caracteres).
3. Pulsar "Cancelar ruta" (o "Cancelar" para no hacerlo).
4. Mensaje: "Ruta #N cancelada." Las paradas recolectadas se conservan, las pendientes quedan libres, el camión vuelve a estar disponible y el chofer ve el aviso con el motivo.

**Filtrar y ver más**
1. Pulsar un filtro de estado.
2. En rutas cerradas, pulsar "Ver más" para mostrar 10 adicionales.

**Revisar calles problemáticas**
1. Elegir "Mínimo de desvíos por tramo": 2, 3, 5 o 10.
2. Cada tramo muestra cantidad de desvíos, rutas y choferes, fecha del último, motivos informados, "Sin motivo", comentarios y un mini mapa con "Calle planificada" y "Calle que tomaste".

### Restricciones y reglas
- La ruta incluye solo puntos activos en estado Alto o Lleno. Sin ellos: "No hay puntos en estado alto o lleno para generar la ruta."
- El recorrido parte de la última posición GPS reciente del chofer o, si no hay, de la planta, y vuelve a la planta.
- Solo se ofrecen camiones en estado "Disponible" y choferes activos y disponibles.
- Un chofer o camión con una ruta planificada o en curso, de cualquier fecha, aparece deshabilitado con el motivo y no se le puede generar otra.
- "Generar ruta" está bloqueado hasta completar la pareja chofer-camión.
- El servidor rechaza parejas cruzadas: "El camión seleccionado ya tiene otro chofer asignado.", "El chofer seleccionado ya tiene otro camión asignado.", "El camión seleccionado no está disponible.", "El chofer seleccionado no está disponible."
- Solo se cancelan rutas planificadas o en curso.

### Estados especiales
- **Cargando:** indicador circular al cargar camiones, choferes, rutas y al generar.
- **Vacío:** "No hay rutas."; "No hay choferes disponibles"; "No hay camiones disponibles"; "La ruta no tiene paradas: no hay puntos listos."; "Ningún tramo alcanza N desvíos."
- **Error:** "No se pudieron cargar camiones y choferes.", "No se pudo cargar.", "No se pudo cargar el reporte.", y el mensaje del servidor al generar o cancelar.
- **Sin conexión:** no se pueden generar ni cancelar rutas.

## 2.3 Analítica

### Propósito
Revisar 11 indicadores de costos, nivel de servicio, operación y choferes, con alertas y reportes. Título de la vista: "Analítica y Reportes".

### Cómo se accede
Menú "Analítica".

### Elementos de la pantalla
- Panel plegable "Alertas y recomendaciones (N)", cerrado al entrar.
- **"Período y exportación":** "Desde", "Hasta", "Agrupar por" ("Por día", "Por semana", "Por mes"), "Parámetros generales", "Exportar PDF" y "Exportar CSV". El período inicial son los últimos 30 días.
- Aviso si algún cálculo usa valores de referencia.
- "Estado general (N indicadores)": conteo de "Cumple" (verde), "Cerca" (ámbar), "No cumple" (rojo) y "Sin datos" (gris).
- Pestañas "Todos", "Costos", "Nivel de servicio", "Operación" y "Choferes", y botón "Desplegar todos" / "Contraer todos".
- Tarjetas de indicador: código, "Proyección" (si aplica), semáforo, título, valor y "Meta".

### Acciones

**Elegir el período**
1. Pulsar "Desde" o "Hasta" y elegir la fecha (no se permiten fechas futuras).
2. Elegir "Agrupar por". Los indicadores se recalculan.

**Revisar un indicador**
1. Pulsar "Ver detalle".
2. Se muestra la variación frente al período anterior, la interpretación, las vistas "Tendencia", "Comparación" o "Detalle" disponibles, "Cómo se calcula" y "Métricas usadas".
3. Pulsar "Ocultar detalle".

**Gestionar alertas**
1. Abrir el panel con "Mostrar alertas" (o tocando el título).
2. Las alertas se agrupan por categoría e indican "Prioridad alta", "Prioridad media" o "Informativa", detalle y "Recomendación".
3. Pulsar "Marcar como revisada" para ocultarla.
4. "Ver revisadas" / "Ocultar revisadas" las muestra; "Restaurar" las devuelve todas a pendientes.

**Editar parámetros generales**
1. Pulsar "Parámetros generales".
2. En "Parámetros generales de KPI", cada campo indica "Valor de referencia" o "Personalizado":

| Parámetro | Unidad | Rango |
|---|---|---|
| Precio del combustible | $/L | 100 a 10000 |
| Horas de jornada | h/día | 1 a 24 |
| Umbral de visita útil | % | 20 a 95 |
| Límite de velocidad urbano | km/h | 20 a 120 |
| Rendimiento de referencia | km/L | 1 a 30 |
| Arriendo diario de referencia | $/día | 1000 a 5000000 |

3. Pulsar "Guardar parámetros". Mensaje: "Parámetros operativos actualizados. KPI recalculados."

**Exportar el reporte**
1. Definir el período y la agrupación.
2. Pulsar "Exportar PDF" o "Exportar CSV".
3. Mensaje: "Reporte guardado en (ubicación)" o, en navegador, "Descarga iniciada: (nombre)".

### Restricciones y reglas
- "Parámetros generales" y la exportación se habilitan cuando los indicadores terminaron de cargar; durante una exportación no se puede iniciar otra.
- Un valor fuera de rango muestra "Debe estar entre X y Y".
- Las alertas marcadas como revisadas se recuerdan solo en ese equipo.
- Las alertas son sugerencias: no ejecutan acciones.

### Estados especiales
- **Cargando:** indicador circular.
- **Vacío:** "Aún no hay datos suficientes para este período"; "Sin datos" en la tarjeta; "No hay alertas pendientes en el periodo."
- **Error:** "No se pudieron cargar los indicadores." y "No se pudieron cargar las alertas.", con "Reintentar".
- **Sin conexión:** no se cargan datos ni se exporta.

## 2.4 Camiones

### Propósito
Mantener la flota de camiones recolectores.

### Cómo se accede
Menú "Camiones".

### Elementos de la pantalla
- Botón "Nuevo camión".
- Tarjetas con patente, marca, modelo, año, estado, "Capacidad", "Chofer" ("Sin asignar"), "Costos" (km/L y arriendo diario), interruptor de disponibilidad, botón "Editar" y menú "Más acciones".
- Estados: "Disponible" (verde), "En ruta" (azul), "Mantenimiento" (ámbar), "Inactivo" (rojo).
- En camiones inactivos: "Motivo de baja", "Fecha" y botón "Reactivar".

### Acciones

**Crear un camión**
1. Pulsar "Nuevo camión".
2. Completar "Patente" (máximo 10 caracteres, única), "Marca", "Modelo", año (entre 1980 y el año siguiente al actual) y "Capacidad (kg)" (mayor que 0).
3. Opcional: "Rendimiento (km/L)" (0,1 a 50) y "Arriendo diario ($/día)" (entero desde 0).
4. Pulsar "Guardar".

**Editar y asignar chofer**
1. Pulsar "Editar".
2. Modificar los datos; en "Asignación", elegir "Chofer asignado" o "Sin asignar".
3. Pulsar "Guardar".

**Cambiar la disponibilidad**
1. Usar el interruptor de la tarjeta. Activado: "Disponible". Desactivado: "Mantenimiento".

**Dar de baja**
1. Menú "Más acciones" → "Dar de baja".
2. Elegir "Motivo de baja": "Venta", "Fin de arriendo", "Falla mecánica grave / siniestro", "Documentación vencida" u "Otro".
3. Con "Otro", completar "Especifica el motivo" (mínimo 5, máximo 255).
4. Pulsar "Dar de baja". El camión pasa a inactivo y se libera su chofer.

**Reactivar**
1. Pulsar "Reactivar" y confirmar en "Reactivar camión".
2. Mensaje: "Camión (patente) reactivado como disponible."

### Restricciones y reglas
- La asignación de chofer solo está al editar y lista únicamente choferes sin camión.
- Un camión en ruta no permite cambiar la disponibilidad ("Bloqueado en ruta") ni darlo de baja: "No se puede desactivar un camión en ruta."
- Un camión inactivo no tiene menú de baja y su interruptor está bloqueado ("Camión dado de baja").
- Validaciones: "Campo obligatorio", "Ingresa un año válido", "Ingresa una capacidad mayor a 0", "Ingresa un rendimiento entre 0,1 y 50 km/L", "Ingresa un monto entero mayor o igual a 0".

### Estados especiales
- **Cargando:** indicador circular; "Actualizando..." en el interruptor.
- **Vacío:** "No hay camiones registrados."
- **Error:** "No se pudo cargar." con "Reintentar"; los rechazos del servidor aparecen como mensaje.
- **Sin conexión:** no se pueden guardar cambios.

## 2.5 Choferes

### Propósito
Mantener los choferes, sus cuentas de acceso y revisar sus licencias.

### Cómo se accede
Menú "Choferes".

### Elementos de la pantalla
- Botón "Nuevo chofer".
- Tarjetas con avatar, nombre, correo y estado: "Disponible", "No disponible", "En ruta #N", "Ruta #N planificada" o "Cuenta inactiva".
- Etiqueta "Licencia (clase)" y estado del documento: "Sin PDF" (gris), "En revisión" (ámbar), "Verificada" (verde), "Rechazada" (rojo). "Borrado habilitado" si corresponde.
- "Camión", interruptor de disponibilidad, botones "Licencia" y "Editar", y menú "Más acciones".
- En cuentas inactivas: "Motivo desactivación" y "Reactivar".

### Acciones

**Crear un chofer**
1. Pulsar "Nuevo chofer".
2. Completar "Nombre completo", "RUT" (válido y no repetido) y teléfono (opcional, máximo 20 caracteres).
3. Elegir "Clase de licencia" (A1, A2, A3, A4, A5, B, C, D, E o F; por omisión A4).
4. Completar "Correo de acceso" (único) y "Contraseña" (mínimo 10), o pulsar "Generar contraseña segura".
5. Dejar marcada o no "Pedir que la cambie al primer ingreso" (marcada por omisión).
6. Pulsar "Guardar". La contraseña debe entregarse al chofer.

**Editar un chofer**
1. Pulsar "Editar".
2. Modificar nombre, teléfono, clase de licencia o correo.
3. Pulsar "Guardar". Cambiar el correo cierra las sesiones abiertas del chofer.

**Restablecer la contraseña**
1. En "Editar chofer", pulsar "Restablecer contraseña".
2. Confirmar con "Restablecer".
3. Se muestra "Nueva contraseña" una sola vez. Pulsar "Copiar" y luego "Listo". El chofer deberá cambiarla al ingresar y se cierran sus sesiones.

**Cambiar la disponibilidad**
1. Usar el interruptor de la tarjeta.

**Dar de baja**
1. Menú "Más acciones" → "Dar de baja".
2. En "Desactivar chofer", elegir "Motivo de desactivación": "Licencia médica", "Vacaciones o permiso", "Licencia de conducir vencida o suspendida", "Suspensión disciplinaria", "Término de contrato / despido" u "Otro" (con "Especifica el motivo", mínimo 5 caracteres).
3. Pulsar "Desactivar".

**Reactivar**
1. Pulsar "Reactivar" y confirmar en "Reactivar chofer".
2. Mensaje: "Cuenta de (nombre) reactivada."

**Revisar la licencia**
1. Pulsar "Licencia". Se abre "Licencia · (nombre)" con el estado, fechas, responsable y vista del PDF con zoom.
2. Según el estado:
   - **"Marcar como verificada"** (en revisión): confirmar con "Marcar verificada".
   - **"Rechazar"** (en revisión): escribir "Motivo del rechazo" (mínimo 5, máximo 255) y pulsar "Confirmar rechazo". Se elimina el PDF y el chofer puede subir otro.
   - **"Quitar verificación"** (verificada): confirmar. Vuelve a "En revisión" conservando el archivo.
   - **"Descargar PDF":** guarda el archivo e informa la ubicación o el inicio de la descarga.
   - **"Destrabar licencia":** confirmar con "Destrabar y eliminar PDF". Vuelve a "Sin PDF".

### Restricciones y reglas
- El RUT se pide solo al crear.
- No se puede desactivar a un chofer con una ruta en curso: "No se puede desactivar al chofer: tiene una ruta en curso."
- Al desactivarlo pierde acceso a las funciones operativas.
- Un chofer con ruta activa muestra "Tiene la ruta #N …: no se le pueden generar rutas".
- No se puede verificar sin PDF ni rechazar una licencia verificada sin quitar antes la verificación.
- Verificar, rechazar, quitar verificación y destrabar quedan registrados.

### Estados especiales
- **Cargando:** indicador circular; "Actualizando..." en el interruptor.
- **Vacío:** "No hay choferes registrados."; "Este chofer aún no ha subido su Hoja de Vida del Conductor en PDF."
- **Error:** "No se pudo cargar." o mensaje del servidor; en el visor, "Reintentar" o "No se pudo renderizar la vista previa del PDF."
- **Sin conexión:** no se pueden guardar cambios ni ver documentos.

## 2.6 Sensores

### Propósito
Ver el estado de los sensores de llenado, vincularlos, calibrarlos y diagnosticarlos.

### Cómo se accede
Menú "Sensores".

### Elementos de la pantalla
- Botón "Vincular sensor".
- "Sensores nuevos por vincular (N)": código, modelo, conectividad, versión y botón "Vincular".
- "Sensores vinculados (N)": código, estado, punto, "Llenado", "Último reporte" y "Batería".
- Estados: "En línea" (verde), "Sin reportar" (rojo), "Esperando lectura" (azul), "Batería baja" (ámbar), "Pendiente" (azul), "Desactivado" (gris).

### Acciones

**Vincular un sensor nuevo**
1. Encender el sensor con red para que se anuncie.
2. Pulsar "Vincular sensor" o "Vincular" en su tarjeta.
3. En "Escanear o pegar el QR" usar un lector de QR o pegar el texto; o escribir "Código del sensor" y "Código de vinculación".
4. Elegir "Punto existente" y seleccionar "Punto", o "Crear punto" y completar "Nombre del punto", dirección, "Tipo de punto" ("Calle" o "Condominio"), "Latitud" y "Longitud".
5. Pulsar "Aprobar y vincular".
6. Mensaje: "Sensor (código) vinculado a (punto). Retirará su token solo."

**Ver el detalle**
1. Tocar la tarjeta del sensor.
2. Se muestra punto, "Lectura en vivo" (porcentaje, distancia, batería y señal), "Calibración" y "Últimas lecturas" (válidas o "Descartada" con su motivo: "Sin eco", "Zona ciega", "Fuera de rango", "Inválida").
3. Con 3 o más lecturas inválidas seguidas aparece un aviso para revisar orientación, obstáculos o humedad.

**Calibrar vacío**
1. Con el contenedor vacío, pulsar "Calibrar vacío".
2. Confirmar con "Calibrar". La última distancia pasa a ser 0 %.
3. Mensaje: "Calibración guardada: la altura del contenedor se ajustó."

**Editar calibración**
1. Pulsar "Editar calibración".
2. Completar "Modelo de sensor" (JSN-SR04T o HC-SR04), "Altura del contenedor (cm)" (30 a 500), "Distancia con el contenedor lleno (cm)" (0 a 200) e "Intervalo de lectura (min)" (1 a 1440).
3. Pulsar "Guardar". Mensaje: "Calibración actualizada."

**Mover**
1. Pulsar "Mover" y elegir un punto en "Mover a otro punto".
2. Confirmar con "Mover". Mensaje: "Sensor movido a (punto)."

**Desvincular**
1. Pulsar "Desvincular" y confirmar. Mensaje: "Sensor desvinculado." Sus lecturas se rechazan hasta asignarlo a otro punto.

**Rotar token**
1. Pulsar "Rotar token" y confirmar. Mensaje: "Token rotado. El sensor retirará el nuevo."

**Desactivar o reactivar**
1. Pulsar "Desactivar" o "Reactivar" y confirmar.
2. Mensaje: "Sensor desactivado." o "Sensor reactivado."

### Restricciones y reglas
- Solo se puede vincular o mover a puntos activos sin sensor.
- "Calibrar vacío" requiere un sensor activo con al menos una distancia leída.
- "Mover", "Desvincular" y "Rotar token" solo están en sensores activos; "Desvincular" requiere un punto asignado.
- Un punto creado al vincular toma el sector más cercano y queda para revisión; debe estar dentro de la zona Temuco–Padre Las Casas.
- La lista se actualiza cada 20 segundos y el detalle cada 5.
- Validaciones: "Ingresa el código del sensor.", "Ingresa el código de vinculación.", "Elige el punto donde se instalará el sensor.", y los rangos de calibración.

### Estados especiales
- **Cargando:** indicador circular.
- **Vacío:** "Aún no hay sensores. Cuando uno se anuncie aparecerá aquí."; "No hay puntos sin sensor"; "No hay puntos activos sin sensor."; "Sin lecturas aún"; "Todavía no hay lecturas."
- **Error:** "No se pudo cargar.", "No se pudo cargar el sensor." o mensaje del servidor.
- **Sin conexión:** no se pueden realizar acciones.

## 2.7 Admins

### Propósito
Gestionar las cuentas de administrador.

### Cómo se accede
Menú "Admins" (sección de administradores).

### Elementos de la pantalla
- Botón "Nuevo administrador".
- Una tarjeta por cuenta: nombre ("(tú)" en la propia), "Activo" o "Desactivado", correo, cargo, "2FA activo/inactivo" y "Debe cambiar su contraseña".

### Acciones

**Crear un administrador**
1. Pulsar "Nuevo administrador".
2. Completar "Nombre completo", "Correo de acceso", "Cargo (opcional)" y "Tu contraseña (para confirmar)".
3. Pulsar "Crear".
4. Se muestra una contraseña temporal una sola vez; entregarla por un canal seguro.

**Restablecer la contraseña de otro administrador**
1. Pulsar "Restablecer contraseña".
2. Escribir "Tu contraseña" y pulsar "Confirmar".
3. Se muestra "Nueva contraseña temporal" una sola vez y se cierran las sesiones de esa cuenta.

**Desactivar o reactivar**
1. Pulsar "Desactivar" o "Reactivar".
2. Escribir "Tu contraseña" y pulsar "Confirmar".

**Quitar la verificación en dos pasos de otra cuenta**
1. Pulsar "Quitar 2FA" (visible si la tiene activa).
2. Confirmar con la contraseña propia. Se cierran sus sesiones.

### Restricciones y reglas
- La cuenta propia no muestra acciones; se gestiona desde "Configuración".
- No se puede desactivar al último administrador activo.
- Todas las acciones exigen la contraseña propia: "Tu contraseña no es correcta."
- El número de acciones sensibles por minuto está limitado.

### Estados especiales
- **Cargando:** indicador circular.
- **Error:** "No se pudo cargar." con "Reintentar"; los rechazos aparecen como mensaje.
- **Sin conexión:** no se pueden realizar acciones.

## 2.8 Notificaciones

### Propósito
Resolver las solicitudes de los choferes en un solo panel.

### Cómo se accede
Botón de campana "Notificaciones" de la cabecera. El contador indica los pendientes.

### Elementos de la pantalla
Panel "Notificaciones · Solicitudes", con "Actualizar notificaciones" y "Cerrar", y las secciones:
- "Propuestas de puntos": nombre, tipo, chofer, fecha, dirección, coordenadas y observación.
- "Licencias PDF por revisar": chofer, correo, clase, fecha y archivo.
- "Reactivación de cuentas": motivo de desactivación y motivo del chofer.
- "Borrado de licencia PDF": motivo de la solicitud.

Las solicitudes muestran su estado (pendiente, aprobada o rechazada) y quién las resolvió.

### Acciones

**Propuesta de punto**
1. "Aceptar": mensaje "Punto «nombre» aprobado y agregado al mapa."
2. "Rechazar": escribir "Motivo del rechazo" (mínimo 5, máximo 500) y pulsar "Rechazar propuesta".

**Licencia por revisar**
1. Pulsar "Revisar PDF": abre el mismo diálogo de licencia de la vista "Choferes".

**Reactivación de cuenta**
1. "Aceptar": mensaje "Cuenta de (nombre) reactivada."
2. "Rechazar": escribir "Motivo del rechazo" (mínimo 5, máximo 500) y pulsar "Rechazar solicitud". El chofer no podrá enviar otra en ese ciclo.

**Borrado de licencia**
1. "Aceptar": mensaje "Borrado habilitado para (chofer)."
2. "Rechazar": opcionalmente escribir "Observación (opcional)" y pulsar "Rechazar solicitud". Mensaje: "Solicitud rechazada. El documento sigue bloqueado."

### Restricciones y reglas
- Solo las solicitudes pendientes tienen botones.
- Una solicitud ya resuelta no puede resolverse de nuevo.

### Estados especiales
- **Cargando:** indicador circular.
- **Vacío:** "No hay notificaciones pendientes ni históricas."
- **Error:** "No se pudieron cargar las notificaciones." con "Reintentar".
- **Sin conexión:** no se cargan ni se resuelven solicitudes.

## 2.9 Configuración

### Propósito
Ajustar la apariencia y la seguridad de la cuenta propia.

### Cómo se accede
Botón "Configuración" de la cabecera.

### Elementos de la pantalla
- "Apariencia" → "Tema": "Claro", "Oscuro", "Sistema".
- "Seguridad": "Cambiar contraseña" y "Verificación en dos pasos" ("Activa" o "Inactiva").

### Acciones

**Cambiar el tema**
1. Tocar "Claro", "Oscuro" o "Sistema". Se aplica de inmediato y se recuerda.

**Cambiar contraseña**
1. Tocar "Cambiar contraseña".
2. Completar "Contraseña actual", "Contraseña nueva (mínimo 10)" y "Repite la contraseña nueva".
3. Pulsar "Cambiar contraseña". Mensaje: "Contraseña actualizada. Se cerraron tus otras sesiones."

**Activar la verificación en dos pasos**
1. Tocar "Verificación en dos pasos".
2. Escanear el QR con una aplicación autenticadora, o copiar la clave con "Copiar clave" e ingresarla a mano.
3. Escribir el código de 6 dígitos y pulsar "Activar".
4. Guardar los 8 "Códigos de recuperación" (se muestran una sola vez): "Copiar" y "Listo".

**Desactivar la verificación en dos pasos**
1. Tocar "Verificación en dos pasos".
2. Escribir "Contraseña actual" y pulsar "Desactivar".

### Restricciones y reglas
- La contraseña nueva cumple las reglas de la sección 1.

### Estados especiales
- **Cargando:** indicador al preparar o confirmar la verificación en dos pasos.
- **Error:** "La contraseña actual no es correcta.", "El código no es correcto." u otro mensaje del servidor.
- **Sin conexión:** el tema se puede cambiar; las opciones de seguridad no.

## 2.10 Cerrar sesión

### Propósito
Terminar la sesión en el dispositivo.

### Cómo se accede
Botón "Cerrar sesión" de la cabecera.

### Elementos de la pantalla
Solo el botón.

### Acciones
1. Pulsar "Cerrar sesión". Se vuelve al inicio de sesión, sin pedir confirmación.

### Restricciones y reglas
- Ninguna.

### Estados especiales
- **Sin conexión:** la sesión se cierra en el dispositivo de todos modos.

---

## 3. Perfil Chofer

**Elementos comunes**
- Cabecera "App Chofer en Terreno · EcoRuta Temuco" (en celular, "App Chofer · EcoRuta"), con "Camión asignado: (patente)" cuando hay ruta, el acceso a "Mi perfil" (avatar) y los botones "Notificaciones", "Configuración" y "Cerrar sesión".
- Menú "Mi ruta", "Recolección", "Mi licencia" y "Desvíos".
- Deslizar hacia abajo actualiza la vista.

## 3.1 Mi ruta

### Propósito
Ver la ruta asignada, iniciarla, navegar, registrar paradas y finalizarla.

### Cómo se accede
Menú "Mi ruta". Es la vista inicial del chofer.

### Elementos de la pantalla
- "Ruta del (fecha)", estado, barra de avance y "Parada X de N".
- "Siguiente parada": nombre, dirección, estado, llenado y botones.
- Mapa con la ruta planificada, el tramo activo resaltado, paradas numeradas, el camión y otros contenedores.
- Leyenda: "Alto", "Lleno" y "Medio" ("Medio: no incluido en la ruta de hoy").
- Botón principal: "Iniciar ruta", "Iniciar navegación", "Ruta completada" o "Ruta cancelada".
- Secciones plegables: "Detalles de la ruta", "Todas las paradas", "GPS y dispositivo" y "Más acciones".
- **"GPS y dispositivo":** estado ("Detenido", "Iniciando", "GPS activo", "Permiso requerido", "GPS apagado", "Sin sensor", "En cola"), coordenadas, velocidad, precisión, "Último envío" y posiciones en cola.

### Acciones

**Iniciar la ruta**
1. Pulsar "Iniciar ruta". Muestra "Ordenando paradas…" mientras se obtiene la ubicación y se ordenan las paradas desde la más cercana.
2. Mensaje: "Ruta iniciada. ¡Buen viaje!" Comienza la transmisión GPS.

**Navegar**
1. Pulsar "Iniciar navegación" (ver 3.2).

**Registrar una recolección** (ruta en curso)
1. En la tarjeta de la parada, pulsar "Recolectado".
2. En "Confirmar recolección", escribir "Observaciones" (opcional, máximo 500) si se desea.
3. Pulsar "Confirmar". Mensaje: "Parada N registrada como recolectada."

**Abrir una parada en una aplicación externa**
1. Pulsar "Abrir en GPS". Se abre Google Maps hacia la parada.

**Consultar un punto**
1. Tocar un marcador. Se muestra su detalle en modo solo lectura.

**Abrir todas las paradas en Google Maps**
1. "Más acciones" → "Abrir en Google Maps". Envía las paradas pendientes (como máximo 10: 9 intermedias y el destino).

**Proponer un nuevo punto**
1. "Más acciones" (o desde la pantalla sin ruta) → "Proponer nuevo punto".
2. Ubicar el marcador en el mapa o editar las coordenadas.
3. Completar "Nombre del punto" (o usar "Nombre automático"), "Tipo de punto", "Dirección o referencia" y "Observación (opcional)" (máximo 500).
4. Pulsar "Enviar propuesta". Mensaje: "Propuesta enviada al administrador para revisión."

**Finalizar la ruta**
1. "Más acciones" → "Finalizar ruta".
2. Confirmar en el diálogo (indica si quedan paradas sin recolectar) con "Finalizar".
3. Mensaje: "Ruta finalizada. El camión vuelve a quedar disponible."

**Resolver el GPS**
1. Si aparece "Permiso requerido" o "GPS apagado", pulsar "Reintentar GPS" o "Abrir ajustes" (solo celular).
2. Si hay posiciones en cola, pulsar "Reintentar envío GPS".

**Aviso de ruta cancelada**
1. Aparece "Tu ruta fue cancelada" con el motivo. Pulsar "Entendido".

**Buscar una ruta**
1. En la pantalla sin ruta, pulsar "Buscar ruta".

### Restricciones y reglas
- Solo se registran recolecciones con la ruta en curso: "Inicia la ruta para registrar recolecciones."
- Solo se inicia una ruta planificada con camión disponible: "El camión de esta ruta no está disponible. Avisa al administrador."
- Iniciar y finalizar requieren conexión.
- No se puede finalizar con recolecciones pendientes de envío: "Quedan recolecciones sin sincronizar. Busca señal e inténtalo de nuevo."
- La aplicación consulta cada 15 segundos si hay una ruta nueva o cambios.
- La ruta incluye solo contenedores en Alto y Lleno.

### Estados especiales
- **Cargando:** indicador circular.
- **Vacío:** "No tienes rutas asignadas por el momento", con "Buscar ruta", "Proponer nuevo punto" y, si hay datos, un mapa de contenedores en Alto, Lleno y Medio.
- **Error:** "No se pudo cargar la ruta.", "No se pudo abrir Google Maps.", "No se pudo abrir la aplicación de GPS."
- **Sin conexión:** "Sin conexión: se muestra la ruta guardada en el teléfono.", con "Reintentar conexión".

## 3.2 Navegación

### Propósito
Guiar al chofer giro a giro hasta la siguiente parada, dentro de la aplicación.

### Cómo se accede
Botón "Iniciar navegación" en "Mi ruta", con la ruta en curso.

### Elementos de la pantalla
- Panel superior: maniobra, distancia, calle y "Luego" (maniobra siguiente).
- Mapa a pantalla completa con la ruta, las paradas y el camión.
- Botones "Salir de la navegación", "Ver ruta completa" y "Recentrar".
- Barra inferior: tiempo, distancia, hora de llegada, paradas restantes y menú "Más opciones".
- "Incluye peaje" y "Acceso a pie" cuando corresponde.

### Acciones

**Elegir una alternativa**
1. Al comienzo de un tramo, si hay más de una, tocar la opción deseada.

**Mover y recentrar el mapa**
1. Arrastrar o ampliar el mapa (deja de seguir al camión).
2. Pulsar "Recentrar", o "Ver ruta completa".

**Ver las paradas restantes**
1. Pulsar "Ver paradas" u "Ocultar paradas".

**Llegada a una parada**
1. A 50 m o menos aparece "Llegaste: (parada)".
2. Pulsar "Marcar recolectado e ir a la siguiente" (o "Marcar recolectado" en la última). Se registra sin pedir observaciones.
3. O pulsar "Aún no"; luego queda el botón "Marcar recolectado".

**Reintentar el cálculo**
1. Si falla, pulsar "Reintentar".

**Salir**
1. Pulsar "Salir de la navegación", o "Más opciones" → "Terminar navegación". La ruta sigue en curso.
2. "Más opciones" → "Abrir en Google Maps" abre las paradas pendientes.

### Restricciones y reglas
- Requiere la ruta en curso: "Inicia la ruta para usar la navegación."
- Si el camión se aleja más de 40 m en dos lecturas seguidas se recalcula la ruta, como máximo una vez cada 15 segundos.
- Si el administrador cancela la ruta, la navegación se cierra con el aviso "El administrador canceló tu ruta" y el motivo.
- Cuando el contenedor no es accesible en camión: "Deja el camión y sigue a pie hasta el contenedor".

### Estados especiales
- **Cargando:** "Esperando señal GPS…", "Calculando ruta…", "Recalculando desde tu posición…".
- **Fuera de ruta:** "Fuera de la ruta".
- **Vacío:** "Sin paradas pendientes".
- **Error:** "No se encontró un camino hasta la parada.", "El servidor de rutas no respondió.", "El servidor de rutas respondió (código).".
- **Sin conexión:** "Sin conexión con el servidor de rutas." No se pueden calcular tramos nuevos.

## 3.3 Recolección

### Propósito
Registrar cada contenedor vaciado y controlar el envío de los registros.

### Cómo se accede
Menú "Recolección".

### Elementos de la pantalla
- "Registro de recolección".
- Estado de sincronización: "Todo sincronizado" o "N recolección(es) por sincronizar", con la última sincronización.
- Tarjeta de recolecciones rechazadas, si las hay.
- Aviso de recolecciones de otra cuenta guardadas en el teléfono.
- Lista de paradas: "Pendiente", "Recolectada a las (hora) · por sincronizar", "Recolectada … · sincronizada" u "Omitida", con observaciones y llenado.

### Acciones

**Registrar una recolección**
1. Pulsar "Recolectado" en la parada.
2. Completar "Observaciones" (opcional) y pulsar "Confirmar".

**Navegar externamente**
1. Pulsar "Abrir en GPS".

**Sincronizar a mano**
1. Pulsar "Sincronizar ahora".

**Resolver una recolección rechazada**
1. Leer el motivo.
2. Pulsar "Reintentar" o "Descartar" (sin confirmación).

### Restricciones y reglas
- Solo con la ruta en curso: "Inicia la ruta en "Mi ruta" para registrar recolecciones." o "La ruta está (estado)."
- Una parada recolectada no se puede registrar de nuevo ni deshacer.
- Una recolección rechazada deja la parada otra vez como pendiente.

### Estados especiales
- **Cargando:** indicador circular.
- **Vacío:** la misma pantalla sin ruta de "Mi ruta"; "Sin envíos en esta sesión."
- **Error:** "No se pudo cargar la ruta."; mensajes de rechazo como "La ruta o el punto ya no existe en el sistema." o "La ruta cambió de estado y ya no admite esta recolección."
- **Sin conexión:** se puede registrar; se envía después. "Sin conexión. Se reintentará automáticamente."

## 3.4 Mi licencia

### Propósito
Subir la Hoja de Vida del Conductor en PDF y seguir su verificación.

### Cómo se accede
Menú "Mi licencia".

### Elementos de la pantalla
- "Verificación de licencia".
- "Estado actual": "Sin PDF", "En revisión", "Verificada" o "Rechazada", con explicación.
- Motivo del rechazo, nombre y fecha del archivo, datos de la verificación y avisos de solicitudes de borrado.
- Botones "Ver mi documento" y "Eliminar documento" (si hay archivo).
- "Subir Hoja de Vida del Conductor (PDF)" (si se puede subir).

### Acciones

**Subir el documento**
1. Pulsar "Seleccionar PDF" ("Cambiar archivo" para elegir otro).
2. Revisar la "Vista previa obligatoria antes de subir".
3. Pulsar "Subir documento".
4. En "Revisar antes de subir", marcar la casilla de confirmación y pulsar "Continuar".
5. En "Confirmación final", pulsar "Confirmar subida definitiva".
6. Mensaje: "Documento subido. Tu licencia quedó en revisión."

**Ver el documento**
1. Pulsar "Ver mi documento".

**Solicitar el borrado**
1. Pulsar "Eliminar documento".
2. En "Borrado deshabilitado por seguridad", pulsar "Enviar solicitud".
3. Escribir "Motivo de la solicitud" (mínimo 5, máximo 500) y pulsar "Enviar al administrador".
4. Mensaje: "Solicitud enviada al administrador. Te avisaremos aquí cuando responda."

**Eliminar con el borrado habilitado**
1. Pulsar "Eliminar documento" y luego "Eliminar ahora".
2. Mensaje: "Documento eliminado. Ya puedes subir el PDF correcto."

### Restricciones y reglas
- Solo PDF de hasta 5 MB.
- El documento subido queda bloqueado: no se reemplaza ni borra sin autorización.
- Con una solicitud pendiente aparece "Solicitud ya enviada" y no se puede enviar otra.

### Estados especiales
- **Cargando:** indicador circular y botones bloqueados.
- **Vacío:** "Aún no has subido tu Hoja de Vida del Conductor."
- **Error:** "El archivo elegido no es un documento PDF válido. …", "El PDF supera el tamaño máximo permitido (5 MB).", "No se pudo cargar el estado de tu licencia."
- **Sin conexión:** no disponible; no usa cola.

## 3.5 Desvíos

### Propósito
Revisar los tramos donde se salió de la ruta planificada e informar, si se desea, el motivo.

### Cómo se accede
Menú "Desvíos".

### Elementos de la pantalla
- "Desvíos por revisar".
- Tarjetas con fecha y hora, metros fuera de la ruta, separación máxima y mini mapa ("Calle planificada" y "Calle que tomaste").

### Acciones

**Informar el motivo**
1. Elegir "Calle en otro sentido", "Calle cerrada / en obras", "No pasa el camión", "Atajo más rápido" u "Otro"; y/o escribir "Comentario (opcional)" (máximo 300).
2. Pulsar "Enviar motivo". Mensaje: "¡Gracias por contarnos el motivo!"

**Omitir**
1. Pulsar "Omitir". Mensaje: "Desvío omitido."

### Restricciones y reglas
- Informar es opcional.
- "Enviar motivo" se habilita al elegir un motivo o escribir un comentario.
- Los desvíos se detectan a partir del recorrido GPS al finalizar la ruta.

### Estados especiales
- **Cargando:** indicador circular.
- **Vacío:** "No tienes desvíos por revisar. ¡Buen trabajo!"; "Sin trazado para mostrar."
- **Error:** "No se pudieron cargar los desvíos."
- **Sin conexión:** no disponible; no usa cola.

## 3.6 Mi perfil

### Propósito
Consultar los datos propios y personalizar el avatar.

### Cómo se accede
Avatar de la cabecera.

### Elementos de la pantalla
Avatar, "Nombre", "Correo", "Rol" y "Camión de la ruta de hoy" ("Sin ruta asignada").

### Acciones

**Personalizar el avatar**
1. Pulsar "Personalizar mi avatar".
2. Elegir "Peinado / estilo" (Corto, Largo, Ondas, Moño, Rizado, Rapado), "Color de pelo" (Negro, Castaño, Rubio, Pelirrojo, Canoso), "Tono de piel" (Claro, Medio claro, Medio, Moreno, Oscuro) y "Usar lentes". La vista previa cambia en vivo.
3. Pulsar "Guardar avatar". Mensaje: "Avatar actualizado."

**Cerrar**
1. Pulsar "Cerrar".

### Restricciones y reglas
- Los datos personales son de solo lectura; los modifica el administrador.

### Estados especiales
- **Cargando:** indicador en "Guardar avatar".
- **Error:** mensaje del servidor en el diálogo.
- **Sin conexión:** se ven los datos guardados; no se puede guardar el avatar.

## 3.7 Cuenta desactivada

### Propósito
Informar la desactivación y permitir pedir la reactivación.

### Cómo se accede
Automáticamente, cuando un chofer desactivado inicia sesión o la aplicación reconoce que su cuenta lo está.

### Elementos de la pantalla
- "Tu cuenta fue desactivada", motivo y fecha.
- Estado de la solicitud: "Pendiente de revisión" o "Solicitud rechazada".
- Botones de "Notificaciones", "Actualizar estado" y "Cerrar sesión". No hay menú ni funciones operativas.

### Acciones

**Solicitar la reactivación**
1. Pulsar "Solicitar reactivación".
2. Escribir "Motivo" (mínimo 5, máximo 500) y pulsar "Enviar solicitud".
3. Mensaje: "Solicitud de reactivación enviada al administrador."

**Actualizar el estado**
1. Pulsar "Actualizar estado". Si la cuenta fue reactivada, se vuelve al portal.

### Restricciones y reglas
- Solo una solicitud pendiente a la vez.
- Si fue rechazada, no se puede enviar otra en ese ciclo de desactivación.

### Estados especiales
- **Cargando:** indicador circular.
- **Error:** "No se pudo consultar el estado de tu cuenta."
- **Sin conexión:** no se puede consultar ni solicitar.

## 3.8 Funcionamiento sin conexión y transmisión GPS

### Qué funciona sin conexión

| Función | Sin conexión |
|---|---|
| Ver la ruta ya descargada | Sí (copia guardada en el teléfono) |
| Registrar recolecciones | Sí (cola offline) |
| Iniciar o finalizar la ruta | No |
| Calcular o recalcular la navegación | No |
| Mi licencia, Desvíos, propuestas de puntos, avatar | No |

### Cola offline de recolecciones
- Cada recolección se guarda primero en el teléfono con su hora exacta y se envía cuando hay señal.
- Los reintentos son automáticos: la espera parte en 30 segundos y se duplica hasta 10 minutos. Sin red no se descarta nunca.
- Ante errores del servidor, tras 8 intentos pasa a rechazada. Los demás rechazos pasan directamente a rechazada, para "Reintentar" o "Descartar".
- Cada registro solo se envía con la cuenta que lo creó. Si la sesión vence, se conserva y se envía al volver a ingresar.

### Transmisión GPS
- Se transmite **solo mientras la ruta está en curso**; se detiene al finalizar, al cancelarse o al cerrar sesión.
- Se envía aproximadamente cada 10 segundos.
- Requiere el permiso de ubicación y el GPS encendido.
- En Android muestra la notificación "EcoRuta · GPS activo en ruta" mientras transmite.
- Sin señal, las posiciones esperan en cola (hasta 200; se descartan las más antiguas). Esta cola se mantiene solo mientras la aplicación está abierta.
- Antes de finalizar se intenta enviar lo pendiente.

## 3.9 Notificaciones

### Propósito
Conocer las respuestas y cambios del administrador.

### Cómo se accede
Botón de campana "Notificaciones"; el contador indica las no leídas.

### Elementos de la pantalla
Panel "Mis notificaciones" con título, fecha, mensaje, marca "Nueva" e ícono según el resultado (aprobación, información o rechazo), sobre licencia, borrado, reactivación y propuestas de puntos.

### Acciones
1. "Marcar como leída" en una notificación.
2. "Marcar todas como leídas".
3. "Actualizar notificaciones".
4. "Cerrar".

### Restricciones y reglas
- Cada chofer ve solo sus notificaciones.
- También están disponibles con la cuenta desactivada.

### Estados especiales
- **Cargando:** indicador circular.
- **Vacío:** "No tienes notificaciones por el momento."
- **Error:** "No se pudieron cargar tus notificaciones."
- **Sin conexión:** no se cargan.

## 3.10 Configuración

### Propósito
Ajustar la apariencia y cambiar la contraseña.

### Cómo se accede
Botón "Configuración" de la cabecera.

### Elementos de la pantalla
- "Apariencia" → "Tema": "Claro", "Oscuro", "Sistema".
- "Seguridad": "Cambiar contraseña".

### Acciones

**Cambiar el tema**
1. Tocar la opción deseada.

**Cambiar contraseña**
1. Tocar "Cambiar contraseña".
2. Completar "Contraseña actual", "Contraseña nueva (mínimo 10)" y "Repite la contraseña nueva".
3. Pulsar "Cambiar contraseña". Mensaje: "Contraseña actualizada. Se cerraron tus otras sesiones."

### Restricciones y reglas
- El chofer no tiene verificación en dos pasos ni recuperación por correo; si olvida su contraseña, la restablece el administrador.

### Estados especiales
- **Error:** mensaje bajo el formulario.
- **Sin conexión:** el tema se puede cambiar; la contraseña no.

## 3.11 Cerrar sesión

### Propósito
Terminar la sesión del chofer en el teléfono.

### Cómo se accede
Botón "Cerrar sesión" de la cabecera.

### Elementos de la pantalla
El botón y, si corresponde, el aviso "Hay recolecciones sin enviar".

### Acciones
1. Pulsar "Cerrar sesión". Sin recolecciones pendientes ni rechazadas, se cierra de inmediato.
2. Si las hay, elegir "Volver" o "Cerrar sesión".

### Restricciones y reglas
- Las recolecciones pendientes se conservan y se envían cuando la misma cuenta vuelva a ingresar.
- Se borra la copia local de la ruta y se detiene el GPS.

### Estados especiales
- **Sin conexión:** la sesión se cierra en el teléfono de todos modos.

---

## Por confirmar

1. **"Código ESP32 (opcional)"** en el formulario de punto convive con la vinculación de la vista "Sensores". El estado de sensor del punto depende de la vinculación, por lo que no está claro qué efecto debe tener ese campo.
2. **Fecha de la ruta:** el selector permite elegir fechas pasadas (hasta el año anterior) para generar una ruta. Confirmar si es intencional.
3. **Nombre del chofer:** las cuentas creadas desde el panel podrían mostrar el nombre genérico "Chofer" en la cabecera y en "Mi perfil" en lugar del nombre ingresado.
4. **GPS en segundo plano:** solo está configurado para Android; falta verificar el comportamiento en iOS, navegador y escritorio, y probarlo en un dispositivo real.
5. **Finalizar con recolecciones rechazadas:** las rechazadas no bloquean "Finalizar ruta" (solo las pendientes de envío). Confirmar que sea lo esperado.
6. **Posiciones GPS pendientes:** no bloquean la finalización y se pierden si se cierra la aplicación sin señal.
7. **Recuperación por correo:** depende de que el servidor y el correo estén configurados; no se ha probado con correo real.
8. **Detección de desvíos:** los umbrales (40 m de separación y 100 m de longitud mínima) y la duración de las sesiones son configurables en el servidor; confirmar los valores del ambiente real.
9. **Colores de "Bajo" y "Medio":** dependen del tema; conviene verificarlos en pantalla para describirlos.
10. **Capturas y recorrido manual:** el manual se redactó a partir del código; falta contrastarlo con la aplicación en ejecución.
