import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../exceptions/duplicado_exception.dart';
import '../models/unidad_medida.dart';

class UnidadMedidaRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SharedData _sharedData = SharedData();

  bool get _esWeb => kIsWeb;

  /// Unidades de medida predefinidas para comercio
  static final List<UnidadMedida> _unidadesPorDefecto = [
    UnidadMedida(codigo: 'UND', nombre: 'Unidad', descripcion: 'Unidad individual'),
    UnidadMedida(codigo: 'KG', nombre: 'Kilogramo', descripcion: 'Peso en kilogramos'),
    UnidadMedida(codigo: 'GR', nombre: 'Gramo', descripcion: 'Peso en gramos'),
    UnidadMedida(codigo: 'LT', nombre: 'Litro', descripcion: 'Volumen en litros'),
    UnidadMedida(codigo: 'ML', nombre: 'Mililitro', descripcion: 'Volumen en mililitros'),
    UnidadMedida(codigo: 'MT', nombre: 'Metro', descripcion: 'Longitud en metros'),
    UnidadMedida(codigo: 'CM', nombre: 'Centímetro', descripcion: 'Longitud en centímetros'),
    UnidadMedida(codigo: 'MM', nombre: 'Milímetro', descripcion: 'Longitud en milímetros'),
    UnidadMedida(codigo: 'M2', nombre: 'Metro cuadrado', descripcion: 'Área en metros cuadrados'),
    UnidadMedida(codigo: 'M3', nombre: 'Metro cúbico', descripcion: 'Volumen en metros cúbicos'),
    UnidadMedida(codigo: 'CJ', nombre: 'Caja', descripcion: 'Caja o envase'),
    UnidadMedida(codigo: 'PQ', nombre: 'Paquete', descripcion: 'Paquete o sobre'),
    UnidadMedida(codigo: 'BL', nombre: 'Bolsa', descripcion: 'Bolsa o funda'),
    UnidadMedida(codigo: 'BT', nombre: 'Botella', descripcion: 'Botella o frasco'),
    UnidadMedida(codigo: 'GL', nombre: 'Galón', descripcion: 'Galón (3.785 litros)'),
    UnidadMedida(codigo: 'LB', nombre: 'Libra', descripcion: 'Peso en libras'),
    UnidadMedida(codigo: 'ON', nombre: 'Onza', descripcion: 'Peso en onzas'),
    UnidadMedida(codigo: 'PL', nombre: 'Plancha', descripcion: 'Plancha o lámina'),
    UnidadMedida(codigo: 'RJ', nombre: 'Resma', descripcion: 'Resma de papel'),
    UnidadMedida(codigo: 'RL', nombre: 'Rollo', descripcion: 'Rollo o bobina'),
    UnidadMedida(codigo: 'TB', nombre: 'Tubo', descripcion: 'Tubo o cilindro'),
    UnidadMedida(codigo: 'DO', nombre: 'Docena', descripcion: 'Docena (12 unidades)'),
    UnidadMedida(codigo: 'MI', nombre: 'Millar', descripcion: 'Millar (1000 unidades)'),
    UnidadMedida(codigo: 'CM3', nombre: 'Centímetro cúbico', descripcion: 'Volumen en cm³ (cc)'),
    UnidadMedida(codigo: 'PAR', nombre: 'Par', descripcion: 'Par (2 unidades)'),
    UnidadMedida(codigo: 'JGO', nombre: 'Juego', descripcion: 'Juego o set completo'),
    UnidadMedida(codigo: 'KIT', nombre: 'Kit', descripcion: 'Kit o conjunto'),
    UnidadMedida(codigo: 'SAC', nombre: 'Saco', descripcion: 'Saco o costal'),
    UnidadMedida(codigo: 'TAMB', nombre: 'Tambor', descripcion: 'Tambor o barril'),
    UnidadMedida(codigo: 'BID', nombre: 'Bidón', descripcion: 'Bidón o garrafón'),
  ];

  /// Verifica si ya existe una unidad de medida con el código especificado
  Future<bool> existsByCodigo(String codigo, {int? excludeId}) async {
    if (_esWeb) {
      _sharedData.inicializar();
      return _sharedData.unidadesMedida.any((u) =>
          u.codigo.toUpperCase() == codigo.toUpperCase() &&
          (excludeId == null || u.id != excludeId));
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'unidades_medida',
      where: excludeId != null ? 'UPPER(codigo) = UPPER(?) AND id != ?' : 'UPPER(codigo) = UPPER(?)',
      whereArgs: excludeId != null ? [codigo, excludeId] : [codigo],
    );
    return maps.isNotEmpty;
  }

  /// Inserta una nueva unidad de medida
  Future<int> insert(UnidadMedida unidad) async {
    final existe = await existsByCodigo(unidad.codigo);
    if (existe) {
      throw DuplicadoException(
        message: 'Ya existe una unidad de medida con el código "${unidad.codigo}"',
        campo: 'codigo',
        valor: unidad.codigo,
      );
    }

    int result;
    if (_esWeb) {
      final nuevoId = _sharedData.unidadesMedida.isEmpty
          ? 1
          : _sharedData.unidadesMedida.map((u) => u.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final nuevaUnidad = unidad.copyWith(id: nuevoId);
      _sharedData.unidadesMedida.add(nuevaUnidad);
      result = nuevoId;
    } else {
      final db = await _dbHelper.database;
      final map = unidad.toMap();
      if (map['id'] == null) {
        map.remove('id');
      }
      result = await db.insert('unidades_medida', map);
    }
    return result;
  }

  /// Obtiene todas las unidades de medida
  Future<List<UnidadMedida>> getAll({bool soloActivas = false}) async {
    if (_esWeb) {
      _sharedData.inicializar();
      var lista = List<UnidadMedida>.from(_sharedData.unidadesMedida);
      if (soloActivas) {
        lista = lista.where((u) => u.activo).toList();
      }
      return lista..sort((a, b) => a.codigo.compareTo(b.codigo));
    }

    final db = await _dbHelper.database;
    String whereClause = '';
    List<dynamic>? whereArgs;
    
    if (soloActivas) {
      whereClause = 'activo = ?';
      whereArgs = [1];
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'unidades_medida',
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs,
      orderBy: 'codigo ASC',
    );
    
    return List.generate(maps.length, (i) => UnidadMedida.fromMap(maps[i]));
  }

  /// Obtiene una unidad de medida por ID
  Future<UnidadMedida?> getById(int id) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try {
        return _sharedData.unidadesMedida.firstWhere((u) => u.id == id);
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'unidades_medida',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return UnidadMedida.fromMap(maps.first);
    }
    return null;
  }

  /// Obtiene una unidad de medida por su código
  Future<UnidadMedida?> getByCodigo(String codigo) async {
    if (_esWeb) {
      _sharedData.inicializar();
      try {
        return _sharedData.unidadesMedida.firstWhere(
          (u) => u.codigo.toUpperCase() == codigo.toUpperCase(),
        );
      } catch (e) {
        return null;
      }
    }

    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'unidades_medida',
      where: 'UPPER(codigo) = UPPER(?)',
      whereArgs: [codigo],
    );
    if (maps.isNotEmpty) {
      return UnidadMedida.fromMap(maps.first);
    }
    return null;
  }

  /// Actualiza una unidad de medida
  Future<int> update(UnidadMedida unidad) async {
    if (unidad.id != null) {
      final existe = await existsByCodigo(unidad.codigo, excludeId: unidad.id);
      if (existe) {
        throw DuplicadoException(
          message: 'Ya existe otra unidad de medida con el código "${unidad.codigo}"',
          campo: 'codigo',
          valor: unidad.codigo,
        );
      }
    }

    int result;
    if (_esWeb) {
      final index = _sharedData.unidadesMedida.indexWhere((u) => u.id == unidad.id);
      if (index >= 0) {
        _sharedData.unidadesMedida[index] = unidad;
        result = 1;
      } else {
        result = 0;
      }
    } else {
      final db = await _dbHelper.database;
      result = await db.update(
        'unidades_medida',
        unidad.toMap(),
        where: 'id = ?',
        whereArgs: [unidad.id],
      );
    }
    return result;
  }

  /// Elimina una unidad de medida
  Future<int> delete(int id) async {
    int result;
    if (_esWeb) {
      _sharedData.unidadesMedida.removeWhere((u) => u.id == id);
      result = 1;
    } else {
      final db = await _dbHelper.database;
      result = await db.delete(
        'unidades_medida',
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    return result;
  }

  /// Inicializa las unidades de medida por defecto si no existen
  Future<void> inicializarUnidadesPorDefecto() async {
    final existentes = await getAll();
    if (existentes.isEmpty) {
      for (final unidad in _unidadesPorDefecto) {
        try {
          await insert(unidad);
        } catch (e) {
          // Ignorar duplicados
        }
      }
    }
  }

  /// Cambia el estado activo/inactivo de una unidad
  Future<int> toggleActivo(int id, bool activo) async {
    final unidad = await getById(id);
    if (unidad != null) {
      return await update(unidad.copyWith(activo: activo));
    }
    return 0;
  }
}
