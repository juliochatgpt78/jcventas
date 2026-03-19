import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../exceptions/duplicado_exception.dart';
import '../models/producto.dart';
import '../services/auto_sync_service.dart';

class ProductoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SharedData _sharedData = SharedData();
  final AutoSyncService _autoSync = AutoSyncService.instance;

  bool get _esWeb => kIsWeb;

  /// Verifica si ya existe un producto con el nombre especificado (ignora mayúsculas/minúsculas)
  Future<bool> existsByNombre(String nombre, {int? excludeId}) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.productos.any((p) =>
          p.nombre.toLowerCase() == nombre.toLowerCase() &&
          (excludeId == null || p.id != excludeId));
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'productos',
      where: excludeId != null ? 'LOWER(nombre) = LOWER(?) AND id != ?' : 'LOWER(nombre) = LOWER(?)',
      whereArgs: excludeId != null ? [nombre, excludeId] : [nombre],
    );
    return maps.isNotEmpty;
  }

  Future<int> insert(Producto producto) async {
    // Validar que no exista un producto con el mismo nombre
    final existe = await existsByNombre(producto.nombre);
    if (existe) {
      throw DuplicadoException(
        message: 'Ya existe un producto con el nombre "${producto.nombre}"',
        campo: 'nombre',
        valor: producto.nombre,
      );
    }

    int result;
    if (_esWeb) {
      final nuevoId = _sharedData.productos.isEmpty
          ? 1
          : _sharedData.productos.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoProducto = producto.copyWith(id: nuevoId);
      _sharedData.productos.add(nuevoProducto);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      final map = producto.toMap();
      // Eliminar el ID si es null para que SQLite asigne uno automáticamente
      if (map['id'] == null) {
        map.remove('id');
      }
      result = await db.insert('productos', map);
    }
    
    // Sincronizar automáticamente
    _autoSync.syncModulo('productos');
    return result;
  }

  Future<int> insertWithServerId(Producto producto, int serverId) async {
    int result;
    if (_esWeb) {
      // Verificar si ya existe por server_id
      try {
        final existente = _sharedData.productos.firstWhere((p) => p.serverId == serverId);
        if (existente.id != null) {
          // Actualizar el existente en lugar de crear duplicado
          final index = _sharedData.productos.indexWhere((p) => p.id == existente.id);
          if (index >= 0) {
            _sharedData.productos[index] = producto.copyWith(id: existente.id);
          }
          return existente.id!;
        }
      } catch (e) {
        // No existe, continuar con inserción
      }
      final nuevoId = _sharedData.productos.isEmpty
          ? 1
          : _sharedData.productos.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoProducto = producto.copyWith(id: nuevoId, serverId: serverId);
      _sharedData.productos.add(nuevoProducto);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      // Verificar si ya existe por server_id antes de insertar
      final existente = await getByServerId(serverId);
      if (existente != null) {
        // Actualizar el producto existente en lugar de crear duplicado
        final productoActualizado = producto.copyWith(id: existente.id);
        await db.update(
          'productos',
          productoActualizado.toMap(),
          where: 'id = ?',
          whereArgs: [existente.id],
        );
        return existente.id!;
      }
      final nuevoProducto = producto.copyWith(serverId: serverId);
      final map = nuevoProducto.toMap();
      if (map['id'] == null) {
        map.remove('id');
      }
      result = await db.insert('productos', map);
    }
    return result;
  }

  Future<void> updateServerId(int localId, int serverId) async {
    if (_esWeb) {
      final index = _sharedData.productos.indexWhere((p) => p.id == localId);
      if (index >= 0) {
        _sharedData.productos[index] = _sharedData.productos[index].copyWith(serverId: serverId);
      }
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'productos',
      {'server_id': serverId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<List<Producto>> getPendientesSync() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.productos.where((p) => p.serverId == null).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'productos',
      where: 'server_id IS NULL',
    );
    return List.generate(maps.length, (i) => Producto.fromMap(maps[i]));
  }

  Future<Producto?> getByServerId(int serverId) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try {
        return _sharedData.productos.firstWhere((p) => p.serverId == serverId);
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'productos',
      where: 'server_id = ?',
      whereArgs: [serverId],
    );
    if (maps.isNotEmpty) {
      return Producto.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Producto>> getAll() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return List.from(_sharedData.productos);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'productos',
      distinct: true,
      orderBy: 'id ASC',
    );
    
    // Eliminar duplicados basados en server_id (mantener el primero)
    final seenServerIds = <int?>{};
    final uniqueMaps = <Map<String, dynamic>>[];
    
    for (final map in maps) {
      final serverId = map['server_id'] as int?;
      if (serverId != null) {
        if (!seenServerIds.contains(serverId)) {
          seenServerIds.add(serverId);
          uniqueMaps.add(map);
        }
      } else {
        // Para productos sin server_id, incluirlos todos (pueden ser locales únicos)
        uniqueMaps.add(map);
      }
    }
    
    return List.generate(uniqueMaps.length, (i) => Producto.fromMap(uniqueMaps[i]));
  }

  Future<Producto?> getById(int id) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.productos.firstWhere((p) => p.id == id);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'productos',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Producto.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Producto>> search(String query) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.productos.where((p) {
        return p.nombre.toLowerCase().contains(query.toLowerCase());
      }).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'productos',
      where: 'nombre LIKE ?',
      whereArgs: ['%$query%'],
    );
    return List.generate(maps.length, (i) => Producto.fromMap(maps[i]));
  }

  Future<int> update(Producto producto) async {
    // Validar que no exista otro producto con el mismo nombre (excluyendo el actual)
    if (producto.id != null) {
      final existe = await existsByNombre(producto.nombre, excludeId: producto.id);
      if (existe) {
        throw DuplicadoException(
          message: 'Ya existe otro producto con el nombre "${producto.nombre}"',
          campo: 'nombre',
          valor: producto.nombre,
        );
      }
    }

    int result;
    if (_esWeb) {
      final index = _sharedData.productos.indexWhere((p) => p.id == producto.id);
      if (index >= 0) {
        _sharedData.productos[index] = producto;
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'productos',
        producto.toMap(),
        where: 'id = ?',
        whereArgs: [producto.id],
      );
    }
    
    // Sincronizar automáticamente
    _autoSync.syncModulo('productos');
    return result;
  }

  Future<int> delete(int id) async {
    int result;
    if (_esWeb) {
      _sharedData.productos.removeWhere((p) => p.id == id);
      result = 1;
    } else {
      final db = await _dbHelper.database;
      result = await db.delete(
        'productos',
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    // Sincronizar automáticamente
    _autoSync.syncModulo('productos');
    return result;
  }

  Future<int> updateStock(int id, int nuevoStock) async {
    int result;
    if (_esWeb) {
      final index = _sharedData.productos.indexWhere((p) => p.id == id);
      if (index >= 0) {
        _sharedData.productos[index] = _sharedData.productos[index].copyWith(stock: nuevoStock);
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'productos',
        {'stock': nuevoStock},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    // Sincronizar automáticamente
    _autoSync.syncModulo('productos');
    return result;
  }

  // Nuevo método para borrar todos los productos (para desarrollo/depuración)
  Future<void> clearAll() async {
    if (_esWeb) {
      _sharedData.productos.clear();
      return;
    }
    final db = await _dbHelper.database;
    await db.delete('productos');
  }

  /// Método para limpiar productos duplicados en la base de datos
  /// Mantiene solo el primer producto de cada server_id
  Future<int> limpiarDuplicados() async {
    if (_esWeb) {
      // En web, usar un Map para eliminar duplicados por server_id
      final unicos = <int?, Producto>{};
      for (final p in _sharedData.productos) {
        if (unicos.containsKey(p.serverId)) {
          // Ya existe, ignorar duplicado
          continue;
        }
        unicos[p.serverId] = p;
      }
      _sharedData.productos = unicos.values.toList();
      return 0;
    }

    final db = await _dbHelper.database;
    
    // Eliminar duplicados por server_id (mantener el de menor id local)
    final result = await db.rawDelete('''
      DELETE FROM productos 
      WHERE id NOT IN (
        SELECT MIN(id) 
        FROM productos 
        WHERE server_id IS NOT NULL 
        GROUP BY server_id
      )
      AND server_id IS NOT NULL
    ''');
    
    // También eliminar duplicados por nombre (mantener el primero)
    final resultNombre = await db.rawDelete('''
      DELETE FROM productos 
      WHERE id NOT IN (
        SELECT MIN(id) 
        FROM productos 
        WHERE server_id IS NULL 
        GROUP BY nombre
      )
      AND server_id IS NULL
    ''');
    
    return result + resultNombre;
  }
}
