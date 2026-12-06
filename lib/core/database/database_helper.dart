import 'dart:async';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../models_books/book.dart';

// CLASE: se encarga de crear y abrir la base de datos SQLite del teléfono.
// Es un "singleton": solo existe un objeto de esta clase en toda la app.
class DatabaseHelper {
  // Constructor privado: nadie fuera de esta clase puede crear otro objeto.
  DatabaseHelper._internal();
  // VARIABLE (estática): el único objeto de la clase. Se usa como DatabaseHelper.instance.
  static final DatabaseHelper instance = DatabaseHelper._internal();

  // VARIABLE (constante): nombre del archivo de la base de datos en el teléfono.
  static const _dbName = 'presto.db';
  // VARIABLE (constante): número de versión de la base. Se sube cuando cambian
  // las tablas, para que Android ejecute _onUpgrade en los teléfonos que ya la tienen.
  static const _dbVersion = 4;

  // VARIABLE: la conexión a la base. Vale null hasta la primera vez que se usa.
  Database? _db;

  // GETTER (se usa como una variable, pero ejecuta código): entrega la conexión.
  // Si todavía no está abierta, la abre; así solo se abre una vez.
  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  // FUNCIÓN: abre la base. Busca la carpeta de bases de datos del teléfono, arma
  // la ruta del archivo presto.db y llama a openDatabase (del paquete sqflite).
  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    // onCreate: función que se ejecuta la primera vez (la base no existe).
    // onUpgrade: función que se ejecuta cuando la versión de la base sube.
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // FUNCIÓN: se ejecuta solo la primera vez, cuando el archivo de la base todavía
  // no existe. Crea las tres tablas: usuarios, libros y préstamos.
  Future<void> _onCreate(Database db, int version) async {
    // Tabla de usuarios: el correo es único y la contraseña se guarda cifrada.
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL
      )
    ''');
    await _crearTablaLibros(db);
    await _crearTablaPrestamos(db);
  }

  // FUNCIÓN: se ejecuta cuando el teléfono ya tenía la base con una versión
  // vieja. Agrega lo que falta sin borrar los datos que ya estaban guardados.
  // "versionAnterior" es la versión que tenía el teléfono.
  Future<void> _onUpgrade(
    Database db,
    int versionAnterior,
    int versionNueva,
  ) async {
    if (versionAnterior < 2) {
      // Versión 1: no tenía libros. La tabla nueva ya incluye la columna imagen.
      await _crearTablaLibros(db);
    } else if (versionAnterior < 3) {
      // Versión 2: ya tenía libros, solo falta la columna de la portada.
      await db.execute('ALTER TABLE libros ADD COLUMN imagen TEXT');
    }
    if (versionAnterior < 4) {
      // Si venía de una versión menor que 4, no tenía préstamos: se crea la tabla.
      await _crearTablaPrestamos(db);
    }
  }

  // FUNCIÓN: crea la tabla "prestamos" (cada fila es un préstamo).
  // Columnas: id, usuario, libro_id, fecha y fecha_devolucion.
  // El libro no se copia: solo se guarda su id (libro_id) y el título se busca
  // en la tabla libros. fecha_devolucion queda vacía hasta que se devuelva el libro.
  Future<void> _crearTablaPrestamos(Database db) async {
    await db.execute('''
      CREATE TABLE prestamos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        usuario TEXT NOT NULL,
        libro_id INTEGER NOT NULL,
        fecha TEXT NOT NULL,
        fecha_devolucion TEXT
      )
    ''');
  }

  // FUNCIÓN: crea la tabla "libros" (cada fila es un libro del catálogo).
  Future<void> _crearTablaLibros(Database db) async {
    await db.execute('''
      CREATE TABLE libros (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        titulo TEXT NOT NULL,
        autor TEXT NOT NULL,
        categoria TEXT,
        fecha_publicacion TEXT,
        imagen TEXT
      )
    ''');

    // Guarda los libros de ejemplo UNA sola vez, justo al crear la tabla.
    // Si el usuario los elimina después, ya no vuelven a aparecer.
    for (final libro in librosIniciales) {
      await db.insert('libros', libro.toMap());
    }
  }

  // FUNCIÓN: cierra la conexión con la base de datos.
  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}
