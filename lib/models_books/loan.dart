import 'package:flutter/foundation.dart';

import 'book.dart';

// VARIABLE (constante): días que dura un préstamo.
const int loanDays = 15;

// CLASE (modelo): representa un préstamo. Cada objeto Loan es un préstamo
// con sus datos (variables de abajo).
class Loan {
  final int? id; // Lo asigna la base de datos al guardar el préstamo (puede ser null).
  final String user;
  final Book book;
  final DateTime date;
  final DateTime? returnedDate;

  const Loan({
    this.id,
    required this.user,
    required this.book,
    required this.date,
    this.returnedDate,
  });

  // FUNCIÓN: convierte el préstamo en un mapa (nombre de columna -> valor) para
  // guardarlo en la tabla prestamos. El libro se guarda solo por su id.
  Map<String, dynamic> toMap() => {
    'id': id,
    'usuario': user,
    'libro_id': book.id,
    'fecha': date.toIso8601String(),
    'fecha_devolucion': returnedDate?.toIso8601String(),
  };

  // FUNCIÓN (constructor "factory"): hace lo contrario de toMap. Crea un préstamo
  // a partir de una fila de la base. La fila viene de la consulta con JOIN de
  // prestamo_service.dart, por eso trae los datos del préstamo y los de su libro.
  factory Loan.fromMap(Map<String, dynamic> map) => Loan(
    id: map['prestamo_id'] as int?,
    user: map['usuario'] as String,
    book: Book.fromMap(map),
    date: DateTime.parse(map['fecha'] as String),
    returnedDate: map['fecha_devolucion'] != null
        ? DateTime.parse(map['fecha_devolucion'] as String)
        : null,
  );

  // GETTER (se usa como variable): fecha límite de devolución del préstamo.
  DateTime get dueDate => dueDateFrom(date);

  // GETTER: true si el libro ya se devolvió (tiene fecha de devolución).
  bool get isReturned => returnedDate != null;

  // GETTER: true si no se ha devuelto y ya pasó la fecha límite.
  bool get isOverdue => !isReturned && DateTime.now().isAfter(dueDate);

  // FUNCIÓN: devuelve una copia del préstamo cambiando solo la fecha de devolución.
  Loan copyWith({DateTime? returnedDate, bool clearReturned = false}) {
    return Loan(
      id: id,
      user: user,
      book: book,
      date: date,
      returnedDate: clearReturned ? null : (returnedDate ?? this.returnedDate),
    );
  }
}

// FUNCIÓN: calcula la fecha límite sumando 15 días a la fecha del préstamo.
DateTime dueDateFrom(DateTime date) {
  return DateTime(date.year, date.month, date.day + loanDays);
}

// FUNCIÓN: convierte una fecha en texto con el formato año-mes-día (2026-12-05).
String formatDate(DateTime date) {
  return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
}

// VARIABLE (global): la lista de préstamos que ven las pantallas, guardada en
// memoria. Es un ValueNotifier: cuando cambia, las pantallas se redibujan solas.
// Se llena desde SQLite con PrestamoService (registrar, devolver y cargar).
final ValueNotifier<List<Loan>> loans = ValueNotifier<List<Loan>>([]);

// FUNCIÓN: devuelve solo los préstamos activos (los que no se han devuelto).
List<Loan> activeLoans() => loans.value.where((l) => !l.isReturned).toList();

// FUNCIÓN: dice si un libro (por su id) tiene algún préstamo, activo o devuelto.
// Se usa para no dejar eliminar un libro que ya fue prestado.
bool libroTienePrestamo(int? libroId) {
  if (libroId == null) return false;
  return loans.value.any((prestamo) => prestamo.book.id == libroId);
}
