import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'services/libro_service.dart';
import 'services/notificacion_service.dart';
import 'services/prestamo_service.dart';
import 'views/login_screen.dart';

// FUNCIÓN: punto de entrada, lo primero que se ejecuta al abrir la app.
// Prepara las notificaciones, carga libros y préstamos desde SQLite y abre el login.
void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await NotificacionService.instance.iniciar();
  try {
    await LibroService.instance.cargarLibros();
    // Los préstamos se cargan después de los libros, porque cada uno se une a su libro.
    await PrestamoService.instance.cargarPrestamos();
  } catch (_) {}
  runApp(
    MaterialApp(debugShowCheckedModeBanner: false, home: const LoginScreen()),
  );
}
