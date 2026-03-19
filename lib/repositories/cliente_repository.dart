import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart'; // Importar el paquete uuid
import '../database/database_helper.dart';
import '../exceptions/duplicado_exception.dart';
import '../models/cliente.dart';
import '../services/auto_sync_service.dart';

class ClienteRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SharedData _sharedData = SharedData();
  final AutoSyncService _autoSync = AutoSyncService.instance;
  final Uuid _uuid = const Uuid(); // Inicializar el generador UUID

  bool get _esWeb => kIsWeb;

  /// Verifica si ya existe un cliente con el nombre especificado (ignora mayúsculas/minúsculas)
  Future<bool> existsByNombre(String nombre, {int? excludeId}) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.clientes.any((c) =>
          c.nombre.toLowerCase() == nombre.toLowerCase() &&
          (excludeId == null || c.id != excludeId));
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: excludeId != null ? 'LOWER(nombre) = LOWER(?) AND id != ?' : 'LOWER(nombre) = LOWER(?)',
      whereArgs: excludeId != null ? [nombre, excludeId] : [nombre],
    );
    return maps.isNotEmpty;
  }

  /// Verifica si ya existe un cliente con el documento especificado
  Future<bool> existsByDocumento(String documento, {int? excludeId}) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.clientes.any((c) =>
          c.documento != null &&
          c.documento!.toLowerCase() == documento.toLowerCase() &&
          (excludeId == null || c.id != excludeId));
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: excludeId != null
          ? 'LOWER(documento) = LOWER(?) AND id != ?'
          : 'LOWER(documento) = LOWER(?)',
      whereArgs: excludeId != null ? [documento, excludeId] : [documento],
    );
    return maps.isNotEmpty;
  }

  /// Verifica si ya existe un cliente con el UUID especificado
  Future<Cliente?> getByUuid(String uuid) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try {
        return _sharedData.clientes.firstWhere((c) => c.uuid == uuid);
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
    if (maps.isNotEmpty) {
      return Cliente.fromMap(maps.first);
    }
    return null;
  }

  Future<int> insert(Cliente cliente) async {
    // Validar que no exista un cliente con el mismo nombre
    final existeNombre = await existsByNombre(cliente.nombre);
    if (existeNombre) {
      throw DuplicadoException(
        message: 'Ya existe un cliente con el nombre "${cliente.nombre}"',
        campo: 'nombre',
        valor: cliente.nombre,
      );
    }

    // Validar que no exista un cliente con el mismo documento (si se proporcionó)
    if (cliente.documento != null && cliente.documento!.isNotEmpty) {
      final existeDocumento = await existsByDocumento(cliente.documento!);
      if (existeDocumento) {
        throw DuplicadoException(
          message: 'Ya existe un cliente con el documento "${cliente.documento}"',
          campo: 'documento',
          valor: cliente.documento!,
        );
      }
    }

    // Generar UUID si es un cliente nuevo y no tiene uno
    final clienteToInsert = cliente.copyWith(uuid: cliente.uuid ?? _uuid.v4());

    int result;
    if (_esWeb) {
      final nuevoId = _sharedData.clientes.isEmpty
          ? 1
          : _sharedData.clientes.map((c) => c.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoCliente = clienteToInsert.copyWith(id: nuevoId);
      _sharedData.clientes.add(nuevoCliente);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      result = await db.insert('clientes', clienteToInsert.toMap());
    }
    
    _autoSync.syncModulo('clientes');
    return result;
  }

  Future<int> insertWithServerId(Cliente cliente, int serverId) async {
    // Generar UUID si es un cliente nuevo y no tiene uno
    final clienteWithUuid = cliente.copyWith(uuid: cliente.uuid ?? _uuid.v4());

    int result;
    if (_esWeb) {
      // Verificar si ya existe por server_id
      try {
        final existente = _sharedData.clientes.firstWhere((c) => c.serverId == serverId);
        if (existente.id != null) {
          return existente.id!;
        }
      } catch (e) {
        // No existe, continuar con inserción
      }
      final nuevoId = _sharedData.clientes.isEmpty
          ? 1
          : _sharedData.clientes.map((c) => c.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevoCliente = clienteWithUuid.copyWith(id: nuevoId, serverId: serverId);
      _sharedData.clientes.add(nuevoCliente);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      // Verificar si ya existe por server_id antes de insertar
      final existente = await getByServerId(serverId);
      if (existente != null) {
        return existente.id!;
      }
      final nuevoCliente = clienteWithUuid.copyWith(serverId: serverId);
      result = await db.insert('clientes', nuevoCliente.toMap());
    }
    return result;
  }

  Future<void> updateServerId(int localId, int serverId) async {
    if (_esWeb) {
      final index = _sharedData.clientes.indexWhere((c) => c.id == localId);
      if (index >= 0) {
        _sharedData.clientes[index] = _sharedData.clientes[index].copyWith(serverId: serverId);
      }
      return;
    }

    final db = await _dbHelper.database;
    await db.update(
      'clientes',
      {'server_id': serverId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<Cliente?> getByServerId(int serverId) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try {
        return _sharedData.clientes.firstWhere((c) => c.serverId == serverId);
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: 'server_id = ?',
      whereArgs: [serverId],
    );
    if (maps.isNotEmpty) {
      return Cliente.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Cliente>> getPendientesSync() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.clientes.where((c) => c.serverId == null).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: 'server_id IS NULL',
    );
    return List.generate(maps.length, (i) => Cliente.fromMap(maps[i]));
  }

  Future<List<Cliente>> getAll() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return List.from(_sharedData.clientes);
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('clientes');
    return List.generate(maps.length, (i) => Cliente.fromMap(maps[i]));
  }

  Future<List<Cliente>> getActivos() async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.clientes.where((c) => c.esActivo).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: 'estado = ?',
      whereArgs: ['Activo'],
    );
    return List.generate(maps.length, (i) => Cliente.fromMap(maps[i]));
  }

  Future<Cliente?> getById(int id) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try { // Added try-catch for consistency with other get methods
        return _sharedData.clientes.firstWhere((c) => c.id == id);
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Cliente.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Cliente>> search(String query) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.clientes.where((c) {
        return c.nombre.toLowerCase().contains(query.toLowerCase()) ||
               (c.documento?.contains(query) ?? false) ||
               (c.telefono?.contains(query) ?? false);
      }).toList();
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'clientes',
      where: 'nombre LIKE ? OR documento LIKE ? OR telefono LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
    );
    return List.generate(maps.length, (i) => Cliente.fromMap(maps[i]));
  }

  Future<int> update(Cliente cliente) async {
    // Validar que no exista otro cliente con el mismo nombre (excluyendo el actual)
    if (cliente.id != null) {
      final existeNombre = await existsByNombre(cliente.nombre, excludeId: cliente.id);
      if (existeNombre) {
        throw DuplicadoException(
          message: 'Ya existe otro cliente con el nombre "${cliente.nombre}"',
          campo: 'nombre',
          valor: cliente.nombre,
        );
      }

      // Validar que no exista otro cliente con el mismo documento (si se proporcionó)
      if (cliente.documento != null && cliente.documento!.isNotEmpty) {
        final existeDocumento = await existsByDocumento(cliente.documento!, excludeId: cliente.id);
        if (existeDocumento) {
          throw DuplicadoException(
            message: 'Ya existe otro cliente con el documento "${cliente.documento}"',
            campo: 'documento',
            valor: cliente.documento!,
          );
        }
      }
    }

    int result;
    if (_esWeb) {
      final index = _sharedData.clientes.indexWhere((c) => c.id == cliente.id);
      if (index >= 0) {
        _sharedData.clientes[index] = cliente;
        result = 1;
      } else {
        result = 0;
      }
    }
    else {
      final db = await _dbHelper.database;
      result = await db.update(
        'clientes',
        cliente.toMap(),
        where: 'id = ?',
        whereArgs: [cliente.id],
      );
    }
    
    _autoSync.syncModulo('clientes');
    return result;
  }

  Future<int> delete(int id) async {
    int result;
    if (_esWeb) {
      _sharedData.clientes.removeWhere((c) => c.id == id);
      result = 1;
    } else {
      final db = await _dbHelper.database;
      result = await db.delete(
        'clientes',
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    _autoSync.syncModulo('clientes');
    return result;
  }

  Future<int> cambiarEstado(int id, String estado) async {
    int result;
    if (_esWeb) {
      final index = _sharedData.clientes.indexWhere((c) => c.id == id);
      if (index >= 0) {
        _sharedData.clientes[index] = _sharedData.clientes[index].copyWith(estado: estado);
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'clientes',
        {'estado': estado},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    
    _autoSync.syncModulo('clientes');
    return result;
  }
}
