/// Excepción lanzada cuando se intenta insertar un registro duplicado
class DuplicadoException implements Exception {
  final String message;
  final String campo;
  final String valor;

  DuplicadoException({
    required this.message,
    required this.campo,
    required this.valor,
  });

  @override
  String toString() => 'DuplicadoException: $message (campo: $campo, valor: $valor)';
}
