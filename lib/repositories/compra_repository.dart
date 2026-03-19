import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/compra.dart';
import '../services/auto_sync_service.dart';

class CompraRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SharedData _sharedData = SharedData();
  final AutoSyncService _autoSync = AutoSyncService.instance;

  bool get _esWeb => kIsWeb;

  Future<int> insert(Compra compra, List<CompraDetalle> detalles) async {
    int compraId = 0;
    if (_esWeb) {
      final nuevoId = _sharedData.compras.isEmpty
          ? 1
          : _sharedData.compras.map((c) => c.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevaCompra = compra.copyWith(id: nuevoId);
      _sharedData.compras.add(nuevaCompra);

      // Guardar detalles con el nuevo ID
      final nuevosDetalles = detalles.map((d) => d.copyWith(compraId: nuevoId)).toList();
      _sharedData.compraDetalles.addAll(nuevosDetalles.cast<CompraDetalle>());

      // Actualizar stock si está recibida
      if (compra.esRecibida) {
        for (var detalle in nuevosDetalles.cast<CompraDetalle>()) {
          final productoIndex = _sharedData.productos.indexWhere((p) => p.id == detalle.productoId);
          if (productoIndex >= 0) {
            final producto = _sharedData.productos[productoIndex];
            _sharedData.productos[productoIndex] = producto.copyWith(
              stock: producto.stock + detalle.cantidad.toInt(),
            );
          }
        }
      }

      compraId = nuevoId;
    } else {
      final db = await _dbHelper.database;

      // Preparar el mapa de la compra - solo campos que existen en la tabla
      final compraMap = <String, dynamic>{
        'codigo': compra.codigo,
        'proveedor_id': compra.proveedorId,
        'fecha': compra.fecha,
        'total': compra.total,
        'estado': compra.estado,
        'notas': compra.notas,
        'server_id': compra.serverId,
      };

      debugPrint('🛒 Insertando compra: ${compraMap}');

      await db.transaction((txn) async {
        // Insertar la compra y obtener el ID generado
        compraId = await txn.insert('compras', compraMap);

        if (compraId <= 0) {
          throw Exception('Error al insertar la compra: ID inválido retornado ($compraId)');
        }

        debugPrint('✅ Compra insertada con ID: $compraId, código: ${compra.codigo}');

        for (var detalle in detalles) {
          final detalleMap = <String, dynamic>{
            'compra_id': compraId,
            'producto_id': detalle.productoId,
            'cantidad': detalle.cantidad,
            'precio': detalle.precio,
          };
          final detalleId = await txn.insert('compra_detalles', detalleMap);

          if (detalleId <= 0) {
            throw Exception('Error al insertar el detalle de compra');
          }

          debugPrint('✅ Detalle insertado con ID: $detalleId para producto ${detalle.productoId}');

          if (compra.esRecibida) {
            // Verificar stock antes de actualizar
            final stockAntes = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT stock FROM productos WHERE id = ?',
              [detalle.productoId]
            ));

            final updateCount = await txn.rawUpdate(
              'UPDATE productos SET stock = stock + ? WHERE id = ?',
              [detalle.cantidad, detalle.productoId],
            );

            // Verificar stock después de actualizar
            final stockDespues = Sqflite.firstIntValue(await txn.rawQuery(
              'SELECT stock FROM productos WHERE id = ?',
              [detalle.productoId]
            ));

            if (updateCount == 0) {
              debugPrint('⚠️ Advertencia: No se encontró el producto ${detalle.productoId} para actualizar stock');
            } else {
              debugPrint('📦 Stock actualizado: producto ${detalle.productoId} - Antes: $stockAntes, Después: $stockDespues (+${detalle.cantidad})');
            }
          }
        }
      });

      if (compraId <= 0) {
        throw Exception('La transacción de compra falló: no se generó un ID válido');
      }
    }

    // Sincronizar compras automáticamente
    debugPrint('🔄 Iniciando sincronización automática de compras...');
    try {
      await _autoSync.syncModulo('compras');
      debugPrint('✅ Sincronización automática completada');
    } catch (e) {
      debugPrint('⚠️ Error en sincronización automática: $e');
    }

    return compraId;
  }

  Future<List<Compra>> getAll() async {
    if (_esWeb) {
      return List.from(_sharedData.compras);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'compras',
      orderBy: 'fecha DESC',
    );
    return List.generate(maps.length, (i) => Compra.fromMap(maps[i]));
  }

  Future<List<Compra>> getByEstado(String estado) async {
    if (_esWeb) {
      return _sharedData.compras.where((c) => c.estado == estado).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'compras',
      where: 'estado = ?',
      whereArgs: [estado],
      orderBy: 'fecha DESC',
    );
    return List.generate(maps.length, (i) => Compra.fromMap(maps[i]));
  }

  Future<List<CompraDetalle>> getDetalles(int compraId) async {
    if (_esWeb) {
      return _sharedData.compraDetalles.where((d) => d.compraId == compraId).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'compra_detalles',
      where: 'compra_id = ?',
      whereArgs: [compraId],
    );
    return List.generate(maps.length, (i) => CompraDetalle.fromMap(maps[i]));
  }

  Future<List<Compra>> getPendientesSync() async {
    if (_esWeb) {
      return _sharedData.compras.where((c) => c.serverId == null).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'compras',
      where: 'server_id IS NULL',
      orderBy: 'fecha DESC',
    );
    return List.generate(maps.length, (i) => Compra.fromMap(maps[i]));
  }

  Future<void> updateServerId(int localId, int serverId) async {
    if (_esWeb) {
      final index = _sharedData.compras.indexWhere((c) => c.id == localId);
      if (index >= 0) {
        _sharedData.compras[index] = _sharedData.compras[index].copyWith(serverId: serverId);
      }
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'compras',
      {'server_id': serverId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<int> delete(int id) async {
    int result;
    if (_esWeb) {
      final compraIndex = _sharedData.compras.indexWhere((c) => c.id == id);
      if (compraIndex >= 0) {
        final compra = _sharedData.compras[compraIndex];
        
        // Si la compra estaba recibida, restar el stock de los productos
        if (compra.esRecibida) {
          final detalles = await getDetalles(id);
          for (var detalle in detalles.cast<CompraDetalle>()) {
            final productoIndex = _sharedData.productos.indexWhere((p) => p.id == detalle.productoId);
            if (productoIndex >= 0) {
              final producto = _sharedData.productos[productoIndex];
              _sharedData.productos[productoIndex] = producto.copyWith(
                stock: producto.stock - detalle.cantidad.toInt(),
              );
            }
          }
        }
      }
      
      _sharedData.compras.removeWhere((c) => c.id == id);
      _sharedData.compraDetalles.removeWhere((d) => d.compraId == id);
      result = 1;
    } else {
      final db = await _dbHelper.database;
      
      // Obtener la compra para verificar si estaba recibida
      final compraActual = await db.query(
        'compras',
        where: 'id = ?',
        whereArgs: [id],
      );
      
      if (compraActual.isNotEmpty) {
        final estado = compraActual.first['estado'] as String;
        
        // Si la compra estaba recibida, restar el stock
        if (estado == 'Recibida') {
          final detalles = await db.query(
            'compra_detalles',
            where: 'compra_id = ?',
            whereArgs: [id],
          );
          
          await db.transaction((txn) async {
            // Restar stock de cada producto
            for (var detalle in detalles) {
              await txn.rawUpdate(
                'UPDATE productos SET stock = stock - ? WHERE id = ?',
                [detalle['cantidad'], detalle['producto_id']],
              );
            }
            
            // Eliminar detalles de la compra
            await txn.delete(
              'compra_detalles',
              where: 'compra_id = ?',
              whereArgs: [id],
            );
            
            // Eliminar la compra
            await txn.delete(
              'compras',
              where: 'id = ?',
              whereArgs: [id],
            );
          });
          result = 1;
        } else {
          // Si no estaba recibida, solo eliminar sin modificar stock
          result = await db.delete(
            'compras',
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      } else {
        result = 0;
      }
    }
    
    // Sincronizar después de eliminar
    if (result > 0) {
      _autoSync.syncModulo('compras');
    }
    return result;
  }
}
