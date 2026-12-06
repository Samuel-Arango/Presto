import 'package:flutter/material.dart';

import '../layouts/barra_superior.dart';
import '../models_books/book.dart';
import '../models_books/loan.dart';
import '../services/notificacion_service.dart';
import '../services/prestamo_service.dart';

// CLASE (pantalla): formulario para registrar el préstamo de un libro a un
// usuario (RF09) y lista de los préstamos con el botón Devolver.
// Es StatefulWidget porque la pantalla cambia (campos, fechas, lista).
class LoanRegistration extends StatefulWidget {
  const LoanRegistration({super.key});

  @override
  State<LoanRegistration> createState() => _LoanRegistrationState();
}

// CLASE: guarda el estado de la pantalla (lo que el usuario escribe y elige).
class _LoanRegistrationState extends State<LoanRegistration> {
  // VARIABLE: llave del formulario; sirve para validar todos los campos a la vez.
  final _formKey = GlobalKey<FormState>();

  // VARIABLES: controladores, leen y escriben el texto de cada campo.
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _dueDateController = TextEditingController();

  // VARIABLES: el libro elegido y la fecha del préstamo (null = todavía no hay).
  Book? _book;
  DateTime? _date;
  // VARIABLE: cambia al registrar un préstamo para reiniciar el desplegable de libros.
  int _formVersion = 0;

  @override
  void initState() {
    super.initState();
    // Por defecto, la fecha del préstamo es hoy.
    _setDate(DateTime.now());
  }

  @override
  void dispose() {
    _userController.dispose();
    _dateController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  // FUNCIÓN: guarda la fecha del préstamo y calcula la fecha de devolución.
  void _setDate(DateTime date) {
    _date = date;
    _dateController.text = formatDate(date);
    _dueDateController.text = formatDate(dueDateFrom(date));
  }

  // FUNCIÓN: abre el calendario para elegir la fecha del préstamo.
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() => _setDate(picked));
    }
  }

  // FUNCIÓN: se ejecuta al tocar "Registrar préstamo". Valida el formulario,
  // guarda el préstamo en SQLite (con PrestamoService), avisa y limpia los campos.
  Future<void> _registerLoan() async {
    if (_formKey.currentState!.validate()) {
      final loan = Loan(
        user: _userController.text.trim(),
        book: _book!,
        date: _date!,
      );
      final mensajero = ScaffoldMessenger.of(context);

      // Si no se puede guardar, se avisa y el formulario queda como estaba.
      try {
        await PrestamoService.instance.registrarPrestamo(loan);
      } catch (_) {
        mensajero.showSnackBar(
          const SnackBar(content: Text('No se pudo guardar el préstamo.')),
        );
        return;
      }
      if (!mounted) return;

      mensajero.showSnackBar(
        SnackBar(
          content: Text(
            'Préstamo de "${loan.book.title}" registrado a ${loan.user}. '
            'Devolución: ${formatDate(loan.dueDate)}',
          ),
        ),
      );

      _formKey.currentState!.reset();
      setState(() {
        _book = null;
        _formVersion++;
        _setDate(DateTime.now());
      });

      // Servicio del dispositivo: notificación de aviso y recordatorio de devolución.
      _notificar(loan);
    }
  }

  // FUNCIÓN: se ejecuta al tocar "Devolver". Marca el préstamo como devuelto en
  // la base (con PrestamoService) y redibuja la lista.
  Future<void> _devolver(Loan prestamo) async {
    final mensajero = ScaffoldMessenger.of(context);
    try {
      await PrestamoService.instance.devolverPrestamo(prestamo);
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(content: Text('No se pudo registrar la devolución.')),
      );
      return;
    }
    if (mounted) setState(() {});
  }

  // FUNCIÓN: lanza las notificaciones del préstamo (servicio del dispositivo).
  // Si el usuario no da el permiso o algo falla, la app avisa con un mensaje y
  // el préstamo queda registrado igual.
  Future<void> _notificar(Loan prestamo) async {
    final mensajero = ScaffoldMessenger.of(context);
    try {
      final enviadas = await NotificacionService.instance.notificarPrestamo(
        prestamo,
      );
      if (!enviadas) {
        mensajero.showSnackBar(
          const SnackBar(
            content: Text(
              'Activa el permiso de notificaciones para recibir los avisos del préstamo.',
            ),
          ),
        );
      }
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('No se pudieron programar las notificaciones.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Barra superior reutilizable (layouts/barra_superior.dart).
      appBar: const BarraSuperior(titulo: 'Registro de préstamos'),
      body: Padding(
        padding: const EdgeInsets.all(64.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Usuario: campo obligatorio.
              TextFormField(
                controller: _userController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Usuario',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el usuario';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Libro: se elige de la lista del catálogo.
              DropdownButtonFormField<Book>(
                key: ValueKey(_formVersion),
                initialValue: _book,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Libro',
                  prefixIcon: Icon(Icons.book),
                ),
                items: [
                  for (final book in books.value)
                    DropdownMenuItem(
                      value: book,
                      child: Text(book.title, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (newValue) {
                  setState(() {
                    _book = newValue;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Selecciona un libro';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Fecha del préstamo: solo se cambia con el calendario.
              TextFormField(
                controller: _dateController,
                readOnly: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Fecha del préstamo',
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                onTap: () => _selectDate(context),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Selecciona la fecha del préstamo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Fecha de devolución: solo lectura, se calcula sola.
              TextFormField(
                controller: _dueDateController,
                readOnly: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Fecha de devolución',
                  helperText: 'Se calcula $loanDays días después del préstamo',
                  prefixIcon: Icon(Icons.event_available),
                ),
              ),
              const SizedBox(height: 32),

              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Registrar préstamo'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                ),
                onPressed: _registerLoan,
              ),

              // Lista de los préstamos registrados (el más reciente primero).
              if (loans.value.isNotEmpty) ...[
                const SizedBox(height: 32),
                const Text(
                  'Préstamos registrados',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                for (final loan in loans.value.reversed)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        loan.isReturned
                            ? Icons.check_circle
                            : (loan.isOverdue
                                  ? Icons.warning_amber
                                  : Icons.book),
                        color: loan.isReturned
                            ? Colors.green
                            : (loan.isOverdue ? Colors.red : null),
                      ),
                      title: Text(loan.book.title),
                      subtitle: Text(
                        '${loan.user}\n'
                        'Préstamo: ${formatDate(loan.date)}  ·  '
                        'Devolución: ${formatDate(loan.dueDate)}'
                        '${loan.isReturned ? '\nDevuelto: ${formatDate(loan.returnedDate!)}' : ''}',
                      ),
                      isThreeLine: true,
                      trailing: loan.isReturned
                          ? const Text(
                              'Devuelto',
                              style: TextStyle(color: Colors.green),
                            )
                          : (loan.isOverdue
                                ? const Text(
                                    'Vencido',
                                    style: TextStyle(color: Colors.red),
                                  )
                                : TextButton(
                                    onPressed: () => _devolver(loan),
                                    child: const Text('Devolver'),
                                  )),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
