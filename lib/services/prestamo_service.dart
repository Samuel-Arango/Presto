import '../core/database/database_helper.dart';
import '../models_books/loan.dart';

// Servicio de préstamos: guarda y consulta la tabla prestamos en SQLite.
// Las pantallas no escriben SQL: le piden al servicio, igual que con los libros.
class PrestamoService {
  PrestamoService._internal();
  static final PrestamoService instance = PrestamoService._internal();

  // Conexión compartida a la base de datos (database_helper.dart).
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // CREATE: guarda un préstamo nuevo y actualiza la lista que ven las pantallas.
  Future<void> registrarPrestamo(Loan prestamo) async {
    final db = await _dbHelper.database;
    await db.insert('prestamos', prestamo.toMap());
    await cargarPrestamos();
  }

  // GET: lee los préstamos junto con los datos de su libro.
  // El JOIN une cada préstamo con su libro por el id (libro_id = libros.id).
  // "l.*" trae las columnas del libro, así Loan.fromMap arma todo con una fila.
  Future<List<Loan>> obtenerPrestamos() async {
    final db = await _dbHelper.database;
    final filas = await db.rawQuery('''
      SELECT p.id AS prestamo_id, p.usuario, p.fecha, p.fecha_devolucion, l.*
      FROM prestamos p
      INNER JOIN libros l ON l.id = p.libro_id
      ORDER BY p.id
    ''');
    return filas.map(Loan.fromMap).toList();
  }

  // UPDATE: marca el préstamo como devuelto con la fecha de hoy.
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

  // Carga los préstamos de la base en la lista `loans`.
  // Se llama al abrir la app y después de cada cambio, y también cuando se edita
  // un libro, para que "Mis préstamos" muestre el título actualizado.
  Future<void> cargarPrestamos() async {
    loans.value = await obtenerPrestamos();
  }
}
