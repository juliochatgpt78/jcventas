class Compra {
  final int? id;
  final int? serverId;
  final String codigo;
  final int? proveedorId;
  final String fecha;
  final double total;
  final String estado;
  final String? notas;

  Compra({
    this.id,
    this.serverId,
    required this.codigo,
    this.proveedorId,
    required this.fecha,
    this.total = 0,
    this.estado = 'Pendiente',
    this.notas,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server_id': serverId,
      'codigo': codigo,
      'proveedor_id': proveedorId,
      'fecha': fecha,
      'total': total,
      'estado': estado,
      'notas': notas,
    };
  }

  factory Compra.fromMap(Map<String, dynamic> map) {
    return Compra(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      codigo: map['codigo'] as String,
      proveedorId: map['proveedor_id'] as int?,
      fecha: map['fecha'] as String,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      estado: map['estado'] as String? ?? 'Pendiente',
      notas: map['notas'] as String?,
    );
  }

  Compra copyWith({
    int? id,
    int? serverId,
    String? codigo,
    int? proveedorId,
    String? fecha,
    double? total,
    String? estado,
    String? notas,
  }) {
    return Compra(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      codigo: codigo ?? this.codigo,
      proveedorId: proveedorId ?? this.proveedorId,
      fecha: fecha ?? this.fecha,
      total: total ?? this.total,
      estado: estado ?? this.estado,
      notas: notas ?? this.notas,
    );
  }

  bool get esRecibida => estado == 'Recibida';
  bool get esPendiente => estado == 'Pendiente';
  bool get esCancelada => estado == 'Cancelada';
}

class CompraDetalle {
  final int? id;
  final int compraId;
  final int productoId;
  final int cantidad;
  final double precio;

  CompraDetalle({
    this.id,
    required this.compraId,
    required this.productoId,
    required this.cantidad,
    required this.precio,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'compra_id': compraId,
      'producto_id': productoId,
      'cantidad': cantidad,
      'precio': precio,
    };
  }

  factory CompraDetalle.fromMap(Map<String, dynamic> map) {
    return CompraDetalle(
      id: map['id'] as int?,
      compraId: map['compra_id'] as int,
      productoId: map['producto_id'] as int,
      cantidad: map['cantidad'] as int,
      precio: (map['precio'] as num).toDouble(),
    );
  }

  double get subtotal => cantidad * precio;

  CompraDetalle copyWith({
    int? id,
    int? compraId,
    int? productoId,
    int? cantidad,
    double? precio,
  }) {
    return CompraDetalle(
      id: id ?? this.id,
      compraId: compraId ?? this.compraId,
      productoId: productoId ?? this.productoId,
      cantidad: cantidad ?? this.cantidad,
      precio: precio ?? this.precio,
    );
  }
}
