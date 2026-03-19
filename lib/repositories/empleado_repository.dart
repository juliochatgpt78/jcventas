import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../exceptions/duplicado_exception.dart';
import '../models/empleado.dart';
import '../services/auto_sync_service.dart';

class EmpleadoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SharedData _sharedData = SharedData();
  final AutoSyncService _autoSync = AutoSyncService.instance;

  bool get _esWeb => kIsWeb;

  /// Verifica si ya existe un empleado con el nombre especificado (ignora mayúsculas/minúsculas)
  Future<bool> existsByNombre(String nombre, {int? excludeId}) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.empleados.any((e) =>
          e.nombre.toLowerCase() == nombre.toLowerCase() &&
          (excludeId == null || e.id != excludeId));
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'empleados',
      where: excludeId != null ? 'LOWER(nombre) = LOWER(?) AND id != ?' : 'LOWER(nombre) = LOWER(?)',
      whereArgs: excludeId != null ? [nombre, excludeId] : [nombre],
    );
    return maps.isNotEmpty;
  }

  Future<int> insert(Empleado empleado) async {
    // Validar que no exista un empleado con el mismo nombre
    final existe = await existsByNombre(empleado.nombre);
    if (existe) {
      throw DuplicadoException(
        message: 'Ya existe un empleado con el nombre "${empleado.nombre}"',
        campo: 'nombre',
        valor: empleado.nombre,
      );
    }

    int result;
    if (_esWeb) {
      final nuevoId = _sharedData.empleados.isEmpty
          ? 1
          : _sharedData.empleados.map((e) => e.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoEmpleado = empleado.copyWith(id: nuevoId);
      _sharedData.empleados.add(nuevoEmpleado);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      result = await db.insert('empleados', empleado.toMap());
    }
    
    _autoSync.syncModulo('empleados');
    return result;
  }

  Future<int> insertWithServerId(Empleado empleado, int serverId) async {
    int result;
    if (_esWeb) {
      // Verificar si ya existe por server_id
      try {
        final existente = _sharedData.empleados.firstWhere((e) => e.serverId == serverId);
        if (existente.id != null) {
          return existente.id!;
        }
      } catch (e) {
        // No existe, continuar con inserción
      }
      final nuevoId = _sharedData.empleados.isEmpty
          ? 1
          : _sharedData.empleados.map((e) => e.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoEmpleado = empleado.copyWith(id: nuevoId, serverId: serverId);
      _sharedData.empleados.add(nuevoEmpleado);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      // Verificar si ya existe por server_id antes de insertar
      final existente = await getByServerId(serverId);
      if (existente != null) {
        return existente.id!;
      }
      final nuevoEmpleado = empleado.copyWith(serverId: serverId);
      result = await db.insert('empleados', nuevoEmpleado.toMap());
    }
    return result;
  }

  Future<void> updateServerId(int localId, int serverId) async {
    if (_esWeb) {
      final index = _sharedData.empleados.indexWhere((e) => e.id == localId);
      if (index >= 0) {
        _sharedData.empleados[index] = _sharedData.empleados[index].copyWith(serverId: serverId);
      }
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'empleados',
      {'server_id': serverId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<List<Empleado>> getPendientesSync() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.empleados.where((e) => e.serverId == null).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'empleados',
      where: 'server_id IS NULL',
    );
    return List.generate(maps.length, (i) => Empleado.fromMap(maps[i]));
  }

  Future<Empleado?> getByServerId(int serverId) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try {
        return _sharedData.empleados.firstWhere((e) => e.serverId == serverId);
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'empleados',
      where: 'server_id = ?',
      whereArgs: [serverId],
    );
    if (maps.isNotEmpty) {
      return Empleado.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Empleado>> getAll() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return List.from(_sharedData.empleados);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('empleados');
    return List.generate(maps.length, (i) => Empleado.fromMap(maps[i]));
  }

  Future<List<Empleado>> getActivos() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.empleados.where((e) => e.activo).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'empleados',
      where: 'activo = ?',
      whereArgs: [1],
    );
    return List.generate(maps.length, (i) => Empleado.fromMap(maps[i]));
  }

  Future<Empleado?> getById(int id) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.empleados.firstWhere((e) => e.id == id);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'empleados',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Empleado.fromMap(maps.first);
    }
    return null;
  }

  Future<int> update(Empleado empleado) async {
    // Validar que no exista otro empleado con el mismo nombre (excluyendo el actual)
    if (empleado.id != null) {
      final existe = await existsByNombre(empleado.nombre, excludeId: empleado.id);
      if (existe) {
        throw DuplicadoException(
          message: 'Ya existe otro empleado con el nombre "${empleado.nombre}"',
          campo: 'nombre',
          valor: empleado.nombre,
        );
      }
    }

    int result;
    if (_esWeb) {
      final index = _sharedData.empleados.indexWhere((e) => e.id == empleado.id);
      if (index >= 0) {
        _sharedData.empleados[index] = empleado;
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'empleados',
        empleado.toMap(),
        where: 'id = ?',
        whereArgs: [empleado.id],
      );
    }
    
    _autoSync.syncModulo('empleados');
    return result;
  }

  Future<int> delete(int id) async {
    int result;
    if (_esWeb) {
      _sharedData.empleados.removeWhere((e) => e.id == id);
      result = 1;
    } else {
      final db = await _dbHelper.database;
      result = await db.delete(
        'empleados',
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    _autoSync.syncModulo('empleados');
    return result;
  }

  Future<int> cambiarEstado(int id, bool activo) async {
    int result;
    if (_esWeb) {
      final index = _sharedData.empleados.indexWhere((e) => e.id == id);
      if (index >= 0) {
        _sharedData.empleados[index] = _sharedData.empleados[index].copyWith(activo: activo);
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'empleados',
        {'activo': activo ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    _autoSync.syncModulo('empleados');
    return result;
  }
}
