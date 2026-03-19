class Venta {
  final int? id;
  final int? serverId;
  final String fecha;
  final int? empleadoId;
  final double gastos;
  final double salario;
  final double totalVentas;
  final double totalNeto;
  final String? notas;

  Venta({
    this.id,
    this.serverId,
    required this.fecha,
    this.empleadoId,
    this.gastos = 0,
    this.salario = 0,
    this.totalVentas = 0,
    this.totalNeto = 0,
    this.notas,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server_id': serverId,
      'fecha': fecha,
      'empleado_id': empleadoId,
      'gastos': gastos,
      'salario': salario,
      'total_ventas': totalVentas,
      'total_neto': totalNeto,
      'notas': notas,
    };
  }

  factory Venta.fromMap(Map<String, dynamic> map) {
    return Venta(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      fecha: map['fecha'] as String,
      empleadoId: map['empleado_id'] as int?,
      gastos: (map['gastos'] as num?)?.toDouble() ?? 0,
      salario: (map['salario'] as num?)?.toDouble() ?? 0,
      totalVentas: (map['total_ventas'] as num?)?.toDouble() ?? 0,
      totalNeto: (map['total_neto'] as num?)?.toDouble() ?? 0,
      notas: map['notas'] as String?,
    );
  }

  Venta copyWith({
    int? id,
    int? serverId,
    String? fecha,
    int? empleadoId,
    double? gastos,
    double? salario,
    double? totalVentas,
    double? totalNeto,
    String? notas,
  }) {
    return Venta(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      fecha: fecha ?? this.fecha,
      empleadoId: empleadoId ?? this.empleadoId,
      gastos: gastos ?? this.gastos,
      salario: salario ?? this.salario,
      totalVentas: totalVentas ?? this.totalVentas,
      totalNeto: totalNeto ?? this.totalNeto,
      notas: notas ?? this.notas,
    );
  }
}

class VentaDetalle {
  final int? id;
  final int ventaId;
  final int productoId;
  final int stockInicial;
  final int stockFinal;
  final int cantidadVendida;
  final double precioVenta;
  final double subtotal;

  VentaDetalle({
    this.id,
    required this.ventaId,
    required this.productoId,
    required this.stockInicial,
    required this.stockFinal,
    required this.cantidadVendida,
    required this.precioVenta,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'venta_id': ventaId,
      'producto_id': productoId,
      'stock_inicial': stockInicial,
      'stock_final': stockFinal,
      'cantidad_vendida': cantidadVendida,
      'precio_venta': precioVenta,
      'subtotal': subtotal,
    };
  }

  factory VentaDetalle.fromMap(Map<String, dynamic> map) {
    return VentaDetalle(
      id: map['id'] as int?,
      ventaId: map['venta_id'] as int,
      productoId: map['producto_id'] as int,
      stockInicial: map['stock_inicial'] as int,
      stockFinal: map['stock_final'] as int,
      cantidadVendida: map['cantidad_vendida'] as int,
      precioVenta: (map['precio_venta'] as num).toDouble(),
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }

  VentaDetalle copyWith({
    int? id,
    int? ventaId,
    int? productoId,
    int? stockInicial,
    int? stockFinal,
    int? cantidadVendida,
    double? precioVenta,
    double? subtotal,
  }) {
    return VentaDetalle(
      id: id ?? this.id,
      ventaId: ventaId ?? this.ventaId,
      productoId: productoId ?? this.productoId,
      stockInicial: stockInicial ?? this.stockInicial,
      stockFinal: stockFinal ?? this.stockFinal,
      cantidadVendida: cantidadVendida ?? this.cantidadVendida,
      precioVenta: precioVenta ?? this.precioVenta,
      subtotal: subtotal ?? this.subtotal,
    );
  }
}
