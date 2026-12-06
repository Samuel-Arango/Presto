import '../core/database/database_helper.dart';
import '../models_books/loan.dart';

// CLASE: servicio de préstamos. Aquí está todo lo que guarda y lee la tabla
// "prestamos" de SQLite. Las pantallas no escriben SQL: le piden al servicio,
// igual que con los libros (LibroService).
// Es un "singleton": solo existe un objeto, PrestamoService.instance.
class PrestamoService {
  // Constructor privado: nadie fuera de esta clase puede crear otro objeto.
  PrestamoService._internal();
  // VARIABLE (estática): el único objeto de la clase.
  static final PrestamoService instance = PrestamoService._internal();

  // VARIABLE: la conexión compartida a la base (viene de database_helper.dart).
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // FUNCIÓN (CREATE): guarda un préstamo nuevo en la tabla y vuelve a cargar
  // la lista para que las pantallas lo muestren.
  Future<void> registrarPrestamo(Loan prestamo) async {
    final db = await _dbHelper.database;
    // insert: agrega una fila. toMap() convierte el préstamo en datos para la tabla.
    await db.insert('prestamos', prestamo.toMap());
    await cargarPrestamos();
  }

  // FUNCIÓN (GET): lee los préstamos junto con los datos de su libro.
  // La consulta usa un JOIN: une cada préstamo con su libro comparando
  // prestamos.libro_id con libros.id. "l.*" trae todas las columnas del libro,
  // así Loan.fromMap puede armar el préstamo completo con una sola fila.
  Future<List<Loan>> obtenerPrestamos() async {
    final db = await _dbHelper.database;
    final filas = await db.rawQuery('''
      SELECT p.id AS prestamo_id, p.usuario, p.fecha, p.fecha_devolucion, l.*
      FROM prestamos p
      INNER JOIN libros l ON l.id = p.libro_id
      ORDER BY p.id
    ''');
    // Convierte cada fila en un objeto Loan.
    return filas.map(Loan.fromMap).toList();
  }

  // FUNCIÓN (UPDATE): marca el préstamo como devuelto. Guarda la fecha de hoy
  // en la columna fecha_devolucion del préstamo que tiene ese id.
  Future<void> devolverPrestamo(Loan prestamo) async {
    final db = await _dbHelper.database;
    await db.update(
      'prestamos',
      {'fecha_devolucion': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [prestamo.id],
    );
    await cargarPrestamos();
  }

  // FUNCIÓN: lee la base y guarda el resultado en la variable global "loans",
  // que es la lista que ven las pantallas. Se llama al abrir la app, después de
  // cada cambio y cuando se edita un libro (para que Mis préstamos muestre el
  // título nuevo).
  Future<void> cargarPrestamos() async {
    loans.value = await obtenerPrestamos();
  }
}
