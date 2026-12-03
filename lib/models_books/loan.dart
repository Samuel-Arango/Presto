import 'package:flutter/foundation.dart';

import 'book.dart';

const int loanDays = 15;

class Loan {
  final int? id; // Lo asigna la base de datos al guardar el préstamo.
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

  // Datos que se guardan en la tabla prestamos. El libro se guarda solo por su id.
  Map<String, dynamic> toMap() => {
    'id': id,
    'usuario': user,
    'libro_id': book.id,
    'fecha': date.toIso8601String(),
    'fecha_devolucion': returnedDate?.toIso8601String(),
  };

  // Arma el préstamo desde una fila de la consulta con JOIN que hace
  // prestamo_service.dart: trae los datos del préstamo y los de su libro.
  factory Loan.fromMap(Map<String, dynamic> map) => Loan(
    id: map['prestamo_id'] as int?,
    user: map['usuario'] as String,
    book: Book.fromMap(map),
    date: DateTime.parse(map['fecha'] as String),
    returnedDate: map['fecha_devolucion'] != null
        ? DateTime.parse(map['fecha_devolucion'] as String)
        : null,
  );

  DateTime get dueDate => dueDateFrom(date);

  bool get isReturned => returnedDate != null;

  bool get isOverdue => !isReturned && DateTime.now().isAfter(dueDate);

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

DateTime dueDateFrom(DateTime date) {
  return DateTime(date.year, date.month, date.day + loanDays);
}

String formatDate(DateTime date) {
  return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
}

// Lista de préstamos en memoria que ven las pantallas. Se llena desde SQLite
// con PrestamoService (registrar, devolver y cargar están en ese servicio).
final ValueNotifier<List<Loan>> loans = ValueNotifier<List<Loan>>([]);

// Lista de préstamos activos (no devueltos).
List<Loan> activeLoans() => loans.value.where((l) => !l.isReturned).toList();

// Indica si un libro (por id) tiene algún préstamo registrado (activo o devuelto).
bool libroTienePrestamo(int? libroId) {
  if (libroId == null) return false;
  return loans.value.any((prestamo) => prestamo.book.id == libroId);
}
