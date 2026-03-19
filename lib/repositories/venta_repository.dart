import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/venta.dart';
import '../models/producto.dart';
import '../models/empleado.dart';
import '../services/auto_sync_service.dart';

class VentaRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SharedData _sharedData = SharedData();
  final AutoSyncService _autoSync = AutoSyncService.instance;

  bool get _esWeb => kIsWeb;

  Future<int> insert(Venta venta, List<VentaDetalle> detalles) async {
    late int ventaId;
    if (_esWeb) {
      final nuevoId = _sharedData.ventas.isEmpty
          ? 1
          : _sharedData.ventas.map((v) => v.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevaVenta = venta.copyWith(id: nuevoId);
      _sharedData.ventas.add(nuevaVenta);

      // Guardar detalles
      final nuevosDetalles = detalles.map((d) => d.copyWith(ventaId: nuevoId)).toList();
      _sharedData.ventaDetalles.addAll(nuevosDetalles.cast<VentaDetalle>());

      // Actualizar stock de productos
      for (var detalle in nuevosDetalles) {
        final productoIndex = _sharedData.productos.indexWhere((p) => p.id == detalle.productoId);
        if (productoIndex >= 0) {
          _sharedData.productos[productoIndex] = _sharedData.productos[productoIndex].copyWith(
            stock: detalle.stockFinal,
          );
        }
      }

      ventaId = nuevoId;
    } else {
      final db = await _dbHelper.database;
      
      await db.transaction((txn) async {
        ventaId = await txn.insert('ventas', venta.toMap());

        for (var detalle in detalles) {
          final detalleMap = detalle.toMap();
          detalleMap['venta_id'] = ventaId;
          await txn.insert('venta_detalles', detalleMap);

          await txn.rawUpdate(
            'UPDATE productos SET stock = ? WHERE id = ?',
            [detalle.stockFinal, detalle.productoId],
          );
        }
      });
    }
    
    // Sincronizar ventas automáticamente
    _autoSync.syncModulo('ventas');
    return ventaId;
  }

  Future<List<Venta>> getAll() async {
    if (_esWeb) {
      return List.from(_sharedData.ventas);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'ventas',
      orderBy: 'fecha DESC',
    );
    return List.generate(maps.length, (i) => Venta.fromMap(maps[i]));
  }

  Future<List<Venta>> getByFecha(String fecha) async {
    if (_esWeb) {
      return _sharedData.ventas.where((v) => v.fecha == fecha).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'ventas',
      where: 'fecha = ?',
      whereArgs: [fecha],
      orderBy: 'id DESC',
    );
    return List.generate(maps.length, (i) => Venta.fromMap(maps[i]));
  }

  Future<List<Venta>> getByRangoFechas(String fechaInicio, String fechaFin) async {
    if (_esWeb) {
      return _sharedData.ventas.where((v) {
        return v.fecha.compareTo(fechaInicio) >= 0 && v.fecha.compareTo(fechaFin) <= 0;
      }).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'ventas',
      where: 'fecha >= ? AND fecha <= ?',
      whereArgs: [fechaInicio, fechaFin],
      orderBy: 'fecha DESC',
    );
    return List.generate(maps.length, (i) => Venta.fromMap(maps[i]));
  }

  Future<Map<String, dynamic>> getResumenFinanciero(String fechaInicio, String fechaFin) async {
    final ventas = await getByRangoFechas(fechaInicio, fechaFin);

    double totalVentas = 0;
    double totalGastos = 0;
    double totalSalarios = 0;
    double totalNeto = 0;
    int totalTransacciones = ventas.length;

    for (var venta in ventas) {
      totalVentas += venta.totalVentas;
      totalGastos += venta.gastos;
      totalSalarios += venta.salario;
      totalNeto += venta.totalNeto;
    }

    // Calcular promedios
    double promedioVenta = totalTransacciones > 0 ? totalVentas / totalTransacciones : 0;

    // Margen promedio (Neto / Ventas)
    double margenPorcentaje = totalVentas > 0 ? (totalNeto / totalVentas) * 100 : 0;

    return {
      'totalVentas': totalVentas,
      'totalGastos': totalGastos,
      'totalSalarios': totalSalarios,
      'totalNeto': totalNeto,
      'totalTransacciones': totalTransacciones,
      'promedioVenta': promedioVenta,
      'margenPorcentaje': margenPorcentaje,
      'ventas': ventas,
    };
  }

  Future<List<VentaDetalle>> getDetalles(int ventaId) async {
    if (_esWeb) {
      return _sharedData.ventaDetalles.where((d) => d.ventaId == ventaId).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'venta_detalles',
      where: 'venta_id = ?',
      whereArgs: [ventaId],
    );
    return List.generate(maps.length, (i) => VentaDetalle.fromMap(maps[i]));
  }

  Future<int> delete(int id) async {
    int result;
    if (_esWeb) {
      _sharedData.ventas.removeWhere((v) => v.id == id);
      _sharedData.ventaDetalles.removeWhere((d) => d.ventaId == id);
      result = 1;
    } else {
      final db = await _dbHelper.database;
      result = await db.delete(
        'ventas',
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    // Sincronizar después de eliminar
    if (result > 0) {
      _autoSync.syncModulo('ventas');
    }
    return result;
  }

  Future<List<Venta>> getPendientesSync() async {
    if (_esWeb) {
      return _sharedData.ventas.where((v) => v.serverId == null).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'ventas',
      where: 'server_id IS NULL',
      orderBy: 'fecha DESC',
    );
    return List.generate(maps.length, (i) => Venta.fromMap(maps[i]));
  }

  Future<void> updateServerId(int localId, int serverId) async {
    if (_esWeb) {
      final index = _sharedData.ventas.indexWhere((v) => v.id == localId);
      if (index >= 0) {
        _sharedData.ventas[index] = _sharedData.ventas[index].copyWith(serverId: serverId);
      }
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'ventas',
      {'server_id': serverId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  // Métodos para reportes de rendimiento
  Future<List<Map<String, dynamic>>> getProductosMasVendidos(
    String fechaInicio,
    String fechaFin, {
    int limite = 10,
  }) async {
    if (_esWeb) {
      // Agregar detalles de todas las ventas del período
      final ventasPeriodo = _sharedData.ventas.where((v) {
        return v.fecha.compareTo(fechaInicio) >= 0 && v.fecha.compareTo(fechaFin) <= 0;
      }).toList();

      final detallesPeriodo = <VentaDetalle>[];
      for (var venta in ventasPeriodo) {
        detallesPeriodo.addAll(
          _sharedData.ventaDetalles.where((d) => d.ventaId == venta.id),
        );
      }

      // Agrupar por producto
      final Map<int, Map<String, dynamic>> productosMap = {};
      for (var detalle in detallesPeriodo) {
        if (!productosMap.containsKey(detalle.productoId)) {
          final producto = _sharedData.productos.firstWhere(
            (p) => p.id == detalle.productoId,
            orElse: () => Producto(nombre: 'Producto #${detalle.productoId}'),
          );
          productosMap[detalle.productoId] = {
            'producto_id': detalle.productoId,
            'nombre': producto.nombre,
            'cantidad_vendida': 0,
            'total_ventas': 0.0,
          };
        }
        productosMap[detalle.productoId]!['cantidad_vendida'] += detalle.cantidadVendida;
        productosMap[detalle.productoId]!['total_ventas'] += detalle.subtotal;
      }

      final resultado = productosMap.values.toList()
        ..sort((a, b) => (b['cantidad_vendida'] as int).compareTo(a['cantidad_vendida'] as int));

      return resultado.take(limite).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT 
        vd.producto_id,
        p.nombre,
        SUM(vd.cantidad_vendida) as cantidad_vendida,
        SUM(vd.subtotal) as total_ventas
      FROM venta_detalles vd
      INNER JOIN ventas v ON vd.venta_id = v.id
      INNER JOIN productos p ON vd.producto_id = p.id
      WHERE v.fecha >= ? AND v.fecha <= ?
      GROUP BY vd.producto_id, p.nombre
      ORDER BY cantidad_vendida DESC
      LIMIT ?
    ''', [fechaInicio, fechaFin, limite]);

    return maps;
  }

  Future<List<Map<String, dynamic>>> getEmpleadosTop(
    String fechaInicio,
    String fechaFin, {
    int limite = 10,
  }) async {
    if (_esWeb) {
      final ventasPeriodo = _sharedData.ventas.where((v) {
        return v.fecha.compareTo(fechaInicio) >= 0 && v.fecha.compareTo(fechaFin) <= 0;
      }).toList();

      final Map<int, Map<String, dynamic>> empleadosMap = {};
      for (var venta in ventasPeriodo) {
        if (venta.empleadoId == null) continue;

        if (!empleadosMap.containsKey(venta.empleadoId)) {
          final empleado = _sharedData.empleados.firstWhere(
            (e) => e.id == venta.empleadoId,
            orElse: () => Empleado(codigo: '', nombre: 'Desconocido'),
          );
          empleadosMap[venta.empleadoId!] = {
            'empleado_id': venta.empleadoId,
            'nombre': empleado.nombre,
            'total_ventas': 0.0,
            'cantidad_ventas': 0,
            'total_netos': 0.0,
          };
        }
        empleadosMap[venta.empleadoId]!['total_ventas'] += venta.totalVentas;
        empleadosMap[venta.empleadoId]!['cantidad_ventas'] += 1;
        empleadosMap[venta.empleadoId]!['total_netos'] += venta.totalNeto;
      }

      final resultado = empleadosMap.values.toList()
        ..sort((a, b) => (b['total_ventas'] as double).compareTo(a['total_ventas'] as double));

      return resultado.take(limite).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT 
        v.empleado_id,
        e.nombre,
        SUM(v.total_ventas) as total_ventas,
        COUNT(v.id) as cantidad_ventas,
        SUM(v.total_neto) as total_netos
      FROM ventas v
      INNER JOIN empleados e ON v.empleado_id = e.id
      WHERE v.fecha >= ? AND v.fecha <= ?
      GROUP BY v.empleado_id, e.nombre
      ORDER BY total_ventas DESC
      LIMIT ?
    ''', [fechaInicio, fechaFin, limite]);

    return maps;
  }
}
