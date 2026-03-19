import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../exceptions/duplicado_exception.dart';
import '../models/proveedor.dart';
import '../services/auto_sync_service.dart';

class ProveedorRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SharedData _sharedData = SharedData();
  final AutoSyncService _autoSync = AutoSyncService.instance;

  bool get _esWeb => kIsWeb;

  /// Verifica si ya existe un proveedor con el nombre especificado (ignora mayúsculas/minúsculas)
  Future<bool> existsByNombre(String nombre, {int? excludeId}) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.proveedores.any((p) =>
          p.nombre.toLowerCase() == nombre.toLowerCase() &&
          (excludeId == null || p.id != excludeId));
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'proveedores',
      where: excludeId != null ? 'LOWER(nombre) = LOWER(?) AND id != ?' : 'LOWER(nombre) = LOWER(?)',
      whereArgs: excludeId != null ? [nombre, excludeId] : [nombre],
    );
    return maps.isNotEmpty;
  }

  Future<int> insert(Proveedor proveedor) async {
    // Validar que no exista un proveedor con el mismo nombre
    final existe = await existsByNombre(proveedor.nombre);
    if (existe) {
      throw DuplicadoException(
        message: 'Ya existe un proveedor con el nombre "${proveedor.nombre}"',
        campo: 'nombre',
        valor: proveedor.nombre,
      );
    }

    int result;
    if (_esWeb) {
      final nuevoId = _sharedData.proveedores.isEmpty
          ? 1
          : _sharedData.proveedores.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoProveedor = proveedor.copyWith(id: nuevoId);
      _sharedData.proveedores.add(nuevoProveedor);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      result = await db.insert('proveedores', proveedor.toMap());
    }
    
    _autoSync.syncModulo('proveedores');
    return result;
  }

  Future<int> insertWithServerId(Proveedor proveedor, int serverId) async {
    int result;
    if (_esWeb) {
      // Verificar si ya existe por server_id
      try {
        final existente = _sharedData.proveedores.firstWhere((p) => p.serverId == serverId);
        if (existente.id != null) {
          return existente.id!;
        }
      } catch (e) {
        // No existe, continuar con inserción
      }
      final nuevoId = _sharedData.proveedores.isEmpty
          ? 1
          : _sharedData.proveedores.map((p) => p.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoProveedor = proveedor.copyWith(id: nuevoId, serverId: serverId);
      _sharedData.proveedores.add(nuevoProveedor);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      // Verificar si ya existe por server_id antes de insertar
      final existente = await getByServerId(serverId);
      if (existente != null) {
        return existente.id!;
      }
      final nuevoProveedor = proveedor.copyWith(serverId: serverId);
      result = await db.insert('proveedores', nuevoProveedor.toMap());
    }
    // NO llamar auto-sync aquí - esta función solo se usa durante sincronización
    return result;
  }

  Future<void> updateServerId(int localId, int serverId) async {
    if (_esWeb) {
      final index = _sharedData.proveedores.indexWhere((p) => p.id == localId);
      if (index >= 0) {
        _sharedData.proveedores[index] = _sharedData.proveedores[index].copyWith(serverId: serverId);
      }
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'proveedores',
      {'server_id': serverId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<List<Proveedor>> getPendientesSync() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.proveedores.where((p) => p.serverId == null).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'proveedores',
      where: 'server_id IS NULL',
    );
    return List.generate(maps.length, (i) => Proveedor.fromMap(maps[i]));
  }

  Future<Proveedor?> getByServerId(int serverId) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try {
        return _sharedData.proveedores.firstWhere((p) => p.serverId == serverId);
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'proveedores',
      where: 'server_id = ?',
      whereArgs: [serverId],
    );
    if (maps.isNotEmpty) {
      return Proveedor.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Proveedor>> getAll() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return List.from(_sharedData.proveedores);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('proveedores');
    return List.generate(maps.length, (i) => Proveedor.fromMap(maps[i]));
  }

  Future<List<Proveedor>> getActivos() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.proveedores.where((p) => p.esActivo).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'proveedores',
      where: 'estado = ?',
      whereArgs: ['Activo'],
    );
    return List.generate(maps.length, (i) => Proveedor.fromMap(maps[i]));
  }

  Future<Proveedor?> getById(int id) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.proveedores.firstWhere((p) => p.id == id);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'proveedores',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Proveedor.fromMap(maps.first);
    }
    return null;
  }

  Future<int> update(Proveedor proveedor) async {
    // Validar que no exista otro proveedor con el mismo nombre (excluyendo el actual)
    if (proveedor.id != null) {
      final existe = await existsByNombre(proveedor.nombre, excludeId: proveedor.id);
      if (existe) {
        throw DuplicadoException(
          message: 'Ya existe otro proveedor con el nombre "${proveedor.nombre}"',
          campo: 'nombre',
          valor: proveedor.nombre,
        );
      }
    }

    int result;
    if (_esWeb) {
      final index = _sharedData.proveedores.indexWhere((p) => p.id == proveedor.id);
      if (index >= 0) {
        _sharedData.proveedores[index] = proveedor;
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'proveedores',
        proveedor.toMap(),
        where: 'id = ?',
        whereArgs: [proveedor.id],
      );
    }
    
    _autoSync.syncModulo('proveedores');
    return result;
  }

  Future<int> delete(int id) async {
    int result;
    if (_esWeb) {
      _sharedData.proveedores.removeWhere((p) => p.id == id);
      result = 1;
    } else {
      final db = await _dbHelper.database;
      result = await db.delete(
        'proveedores',
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    _autoSync.syncModulo('proveedores');
    return result;
  }

  Future<int> cambiarEstado(int id, String estado) async {
    int result;
    if (_esWeb) {
      final index = _sharedData.proveedores.indexWhere((p) => p.id == id);
      if (index >= 0) {
        _sharedData.proveedores[index] = _sharedData.proveedores[index].copyWith(estado: estado);
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'proveedores',
        {'estado': estado},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    _autoSync.syncModulo('proveedores');
    return result;
  }
}
