import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_datos;
import 'package:timezone/timezone.dart' as tz;

import '../models_books/loan.dart';

// CLASE: servicio de notificaciones locales (servicio del dispositivo). Avisa
// del préstamo y recuerda la devolución. Es un "singleton": solo existe un
// objeto, NotificacionService.instance.
class NotificacionService {
  // Constructor privado: nadie fuera de esta clase puede crear otro objeto.
  NotificacionService._internal();
  // VARIABLE (estática): el único objeto de la clase.
  static final NotificacionService instance = NotificacionService._internal();

  // VARIABLE: el plugin flutter_local_notifications, el que muestra los avisos.
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  // VARIABLE: true cuando el servicio ya se inició (ver iniciar).
  bool _listo = false;

  // VARIABLE (constante): configuración de las notificaciones. El "canal" de
  // Android agrupa los avisos de préstamos.
  static const _detalles = NotificationDetails(
    android: AndroidNotificationDetails(
      'prestamos',
      'Préstamos',
      channelDescription: 'Avisos de préstamos y devoluciones de libros',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  // FUNCIÓN: prepara el servicio. Se llama una vez al abrir la app (main.dart).
  Future<void> iniciar() async {
    // Las notificaciones programadas necesitan una zona horaria: se usa la de Bogotá.
    tz_datos.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Bogota'));

    const ajustes = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/launcher_icon'),
    );
    await _plugin.initialize(ajustes);
    _listo = true;
  }

  // FUNCIÓN: pide el permiso de notificaciones (solo Android 13 o superior lo
  // exige). Devuelve true si el usuario lo concedió.
  Future<bool> pedirPermiso() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final concedido = await android?.requestNotificationsPermission();
    return concedido ?? false;
  }

  // FUNCIÓN (la única que llama la pantalla de préstamos): pide el permiso,
  // avisa al instante y programa el recordatorio. Devuelve false si falta el permiso.
  Future<bool> notificarPrestamo(Loan prestamo) async {
    if (!_listo) return false;
    if (!await pedirPermiso()) return false;

    // Un id distinto por préstamo: uno para el aviso y otro para el recordatorio.
    final base = DateTime.now().millisecondsSinceEpoch % 100000000;
    await _mostrarPrestamoRegistrado(base * 2, prestamo);
    await _programarRecordatorio(base * 2 + 1, prestamo);
    return true;
  }

  // FUNCIÓN: muestra de inmediato la notificación que confirma el préstamo y
  // la fecha de devolución.
  Future<void> _mostrarPrestamoRegistrado(int id, Loan prestamo) {
    return _plugin.show(
      id,
      'Préstamo registrado',
      '"${prestamo.book.title}" para ${prestamo.user}. '
          'Devuélvelo el ${formatDate(prestamo.dueDate)}.',
      _detalles,
    );
  }

  // FUNCIÓN: programa el recordatorio para un día antes de la devolución,
  // a las 9:00 a. m.
  Future<void> _programarRecordatorio(int id, Loan prestamo) async {
    final diaAntes = prestamo.dueDate.subtract(const Duration(days: 1));
    final hora = tz.TZDateTime(
      tz.local,
      diaAntes.year,
      diaAntes.month,
      diaAntes.day,
      9,
    );

    // Si esa hora ya pasó (por ejemplo, préstamo con fecha antigua),
    // el aviso se muestra de inmediato en lugar de programarlo.
    if (!hora.isAfter(tz.TZDateTime.now(tz.local))) {
      final hoy = DateTime.now();
      final vencido = !prestamo.dueDate.isAfter(
        DateTime(hoy.year, hoy.month, hoy.day),
      );
      await _plugin.show(
        id,
        'Recordatorio de devolución',
        vencido
            ? 'El préstamo de "${prestamo.book.title}" venció el ${formatDate(prestamo.dueDate)}.'
            : 'El préstamo de "${prestamo.book.title}" vence el ${formatDate(prestamo.dueDate)}.',
        _detalles,
      );
      return;
    }

    // Programa el aviso para esa hora. "Aproximada" quiere decir que Android puede
    // retrasarlo unos minutos, pero no hace falta el permiso de alarmas exactas.
    await _plugin.zonedSchedule(
      id,
      'Recordatorio de devolución',
      'Mañana vence el préstamo de "${prestamo.book.title}".',
      hora,
      _detalles,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
