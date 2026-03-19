import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';

/// Wrapper para la base de datos que funciona en móvil, desktop y web
/// En móvil: usa SQLite (sqflite)
/// En desktop (Windows/Linux/macOS): usa sqflite_common_ffi
/// En web: usa almacenamiento en memoria (SharedData)
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  // Almacenamiento en memoria para web
  final SharedData _sharedData = SharedData();
  bool get _esWeb => kIsWeb;
  
  // Verificar si es plataforma desktop
  bool get _esDesktop => !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  DatabaseHelper._init() {
    // Inicializar FFI para desktop
    if (_esDesktop) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<Database> get database async {
    if (_esWeb) {
      throw UnsupportedError(
        'SQLite no está disponible en la plataforma web. '
        'Por favor ejecuta la app en un dispositivo Android o iOS.',
      );
    }

    if (_database != null) return _database!;
    _database = await _initDB('jcventas.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // En desktop, usar un directorio persistente
    String dbPath;
    if (_esDesktop) {
      // Para Windows/Linux/macOS, usar el directorio de documentos de la aplicación
      final appDir = await getApplicationDocumentsDirectory();
      dbPath = join(appDir.path, 'jcventas', filePath);
      
      // Crear el directorio si no existe
      final dbDir = Directory(join(appDir.path, 'jcventas'));
      if (!await dbDir.exists()) {
        await dbDir.create(recursive: true);
      }
      
      print('📁 Base de datos desktop en: $dbPath');
    } else {
      // Para móvil, usar el directorio estándar
      final basePath = await getDatabasesPath();
      dbPath = join(basePath, filePath);
      print('📁 Base de datos móvil en: $dbPath');
    }

    return await openDatabase(
      dbPath,
      version: 8,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
      onOpen: (db) async {
        print('✅ Base de datos abierta exitosamente');
        // Verificar tablas existentes
        final tables = await db.query('sqlite_master', where: 'type = ?', whereArgs: ['table']);
        print('📊 Tablas encontradas: ${tables.map((t) => t['name']).join(', ')}');
      },
    );
  }

  Future _createDB(Database db, int version) async {
    // Tabla Empleados
    await db.execute('''
      CREATE TABLE empleados (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER UNIQUE,
        codigo TEXT UNIQUE NOT NULL,
        imagen TEXT,
        nombre TEXT NOT NULL,
        telefono TEXT,
        direccion TEXT,
        ubicacion TEXT,
        cargo TEXT,
        activo INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Tabla Productos
    await db.execute('''
      CREATE TABLE productos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER UNIQUE,
        imagen TEXT,
        nombre TEXT NOT NULL,
        um TEXT DEFAULT 'UND',
        precio_compra REAL DEFAULT 0,
        precio_venta REAL DEFAULT 0,
        stock INTEGER DEFAULT 0
      )
    ''');

    // Tabla Unidades de Medida
    await db.execute('''
      CREATE TABLE unidades_medida (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo TEXT UNIQUE NOT NULL,
        nombre TEXT NOT NULL,
        descripcion TEXT,
        activo INTEGER DEFAULT 1
      )
    ''');

    // Tabla Proveedores
    await db.execute('''
      CREATE TABLE proveedores (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER UNIQUE,
        nombre TEXT NOT NULL,
        contacto TEXT,
        telefono TEXT,
        email TEXT,
        direccion TEXT,
        productos TEXT,
        estado TEXT DEFAULT 'Activo'
      )
    ''');

    // Tabla Clientes
    await db.execute('''
      CREATE TABLE clientes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER,
        uuid TEXT UNIQUE,
        nombre TEXT NOT NULL,
        telefono TEXT,
        email TEXT,
        direccion TEXT,
        documento TEXT,
        tipo_documento TEXT,
        estado TEXT DEFAULT 'Activo'
      )
    ''');

    // Tabla Compras
    await db.execute('''
      CREATE TABLE compras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER,
        codigo TEXT UNIQUE NOT NULL,
        proveedor_id INTEGER,
        fecha TEXT NOT NULL,
        total REAL DEFAULT 0,
        estado TEXT DEFAULT 'Pendiente',
        notas TEXT,
        FOREIGN KEY (proveedor_id) REFERENCES proveedores (id)
      )
    ''');

    // Tabla Detalle de Compras
    await db.execute('''
      CREATE TABLE compra_detalles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        compra_id INTEGER NOT NULL,
        producto_id INTEGER NOT NULL,
        cantidad INTEGER NOT NULL,
        precio REAL NOT NULL,
        FOREIGN KEY (compra_id) REFERENCES compras (id) ON DELETE CASCADE,
        FOREIGN KEY (producto_id) REFERENCES productos (id)
      )
    ''');

    // Tabla Ventas (Cierres de venta)
    await db.execute('''
      CREATE TABLE ventas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha TEXT NOT NULL,
        empleado_id INTEGER,
        gastos REAL DEFAULT 0,
        salario REAL DEFAULT 0,
        total_ventas REAL DEFAULT 0,
        total_neto REAL DEFAULT 0,
        notas TEXT,
        FOREIGN KEY (empleado_id) REFERENCES empleados (id)
      )
    ''');

    // Tabla Detalle de Ventas (productos vendidos en cada cierre)
    await db.execute('''
      CREATE TABLE venta_detalles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        venta_id INTEGER NOT NULL,
        producto_id INTEGER NOT NULL,
        stock_inicial INTEGER NOT NULL,
        stock_final INTEGER NOT NULL,
        cantidad_vendida INTEGER NOT NULL,
        precio_venta REAL NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (venta_id) REFERENCES ventas (id) ON DELETE CASCADE,
        FOREIGN KEY (producto_id) REFERENCES productos (id)
      )
    ''');

    // Tabla para rastrear sincronización
    await db.execute('''
      CREATE TABLE sync_referencias (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tabla TEXT NOT NULL,
        local_id INTEGER NOT NULL,
        server_id INTEGER,
        device_id TEXT,
        fecha_sync TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Insertar datos de ejemplo - DESCOMENTAR SOLO PARA DESARROLLO
    // await _insertarDatosEjemplo(db);
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Migración a versión 2: Agregar server_id a clientes
      try {
        await db.execute('ALTER TABLE clientes ADD COLUMN server_id INTEGER');
        print('✅ Migración v2: Columna server_id agregada a clientes');
      } catch (e) {
        print('⚠️ Migración v2: $e (posiblemente la columna ya existe)');
      }
    }
    if (oldVersion < 3) {
      // Migración a versión 3: Agregar server_id a proveedores, productos y empleados
      try {
        await db.execute('ALTER TABLE proveedores ADD COLUMN server_id INTEGER');
        print('✅ Migración v3: Columna server_id agregada a proveedores');
      } catch (e) {
        print('⚠️ Migración v3 proveedores: $e');
      }
      try {
        await db.execute('ALTER TABLE productos ADD COLUMN server_id INTEGER');
        print('✅ Migración v3: Columna server_id agregada a productos');
      } catch (e) {
        print('⚠️ Migración v3 productos: $e');
      }
      try {
        await db.execute('ALTER TABLE empleados ADD COLUMN server_id INTEGER');
        print('✅ Migración v3: Columna server_id agregada a empleados');
      } catch (e) {
        print('⚠️ Migración v3 empleados: $e');
      }
    }
    if (oldVersion < 4) {
      // Migración a versión 4: Agregar índices UNIQUE a server_id
      try {
        // Limpiar duplicados antes de agregar índice
        await db.execute('''
          DELETE FROM productos 
          WHERE id NOT IN (
            SELECT MIN(id) 
            FROM productos 
            WHERE server_id IS NOT NULL 
            GROUP BY server_id
          )
          AND server_id IS NOT NULL
        ''');
        await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_productos_server_id ON productos(server_id)');
        print('✅ Migración v4: Índice único agregado a productos.server_id');
      } catch (e) {
        print('⚠️ Migración v4 productos: $e');
      }
      try {
        // Limpiar duplicados antes de agregar índice
        await db.execute('''
          DELETE FROM proveedores 
          WHERE id NOT IN (
            SELECT MIN(id) 
            FROM proveedores 
            WHERE server_id IS NOT NULL 
            GROUP BY server_id
          )
          AND server_id IS NOT NULL
        ''');
        await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_proveedores_server_id ON proveedores(server_id)');
        print('✅ Migración v4: Índice único agregado a proveedores.server_id');
      } catch (e) {
        print('⚠️ Migración v4 proveedores: $e');
      }
      try {
        // Limpiar duplicados antes de agregar índice
        await db.execute('''
          DELETE FROM empleados 
          WHERE id NOT IN (
            SELECT MIN(id) 
            FROM empleados 
            WHERE server_id IS NOT NULL 
            GROUP BY server_id
          )
          AND server_id IS NOT NULL
        ''');
        await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_empleados_server_id ON empleados(server_id)');
        print('✅ Migración v4: Índice único agregado a empleados.server_id');
      } catch (e) {
        print('⚠️ Migración v4 empleados: $e');
      }
    }
    if (oldVersion < 5) {
      // Migración a versión 5: Agregar server_id a compras y ventas
      try {
        await db.execute('ALTER TABLE compras ADD COLUMN server_id INTEGER');
        print('✅ Migración v5: Columna server_id agregada a compras');
      } catch (e) {
        print('⚠️ Migración v5 compras: $e');
      }
      try {
        await db.execute('ALTER TABLE ventas ADD COLUMN server_id INTEGER');
        print('✅ Migración v5: Columna server_id agregada a ventas');
      } catch (e) {
        print('⚠️ Migración v5 ventas: $e');
      }
    }
    if (oldVersion < 6) {
      // Migración a versión 6: Agregar uuid a clientes
      try {
        await db.execute('ALTER TABLE clientes ADD COLUMN uuid TEXT UNIQUE');
        print('✅ Migración v6: Columna uuid agregada a clientes');
      } catch (e) {
        print('⚠️ Migración v6 clientes: $e (posiblemente la columna ya existe)');
      }
    }
    if (oldVersion < 7) {
      // Migración a versión 7: Agregar device_id y local_id a compras y ventas
      try {
        await db.execute('ALTER TABLE compras ADD COLUMN device_id TEXT');
        print('✅ Migración v7: Columna device_id agregada a compras');
      } catch (e) {
        print('⚠️ Migración v7 compras device_id: $e');
      }
      try {
        await db.execute('ALTER TABLE compras ADD COLUMN local_id INTEGER');
        print('✅ Migración v7: Columna local_id agregada a compras');
      } catch (e) {
        print('⚠️ Migración v7 compras local_id: $e');
      }
      try {
        await db.execute('ALTER TABLE ventas ADD COLUMN device_id TEXT');
        print('✅ Migración v7: Columna device_id agregada a ventas');
      } catch (e) {
        print('⚠️ Migración v7 ventas device_id: $e');
      }
      try {
        await db.execute('ALTER TABLE ventas ADD COLUMN local_id INTEGER');
        print('✅ Migración v7: Columna local_id agregada a ventas');
      } catch (e) {
        print('⚠️ Migración v7 ventas local_id: $e');
      }
    }
    if (oldVersion < 8) {
      // Migración a versión 8: Crear tabla de unidades de medida
      try {
        await db.execute('''
          CREATE TABLE unidades_medida (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            codigo TEXT UNIQUE NOT NULL,
            nombre TEXT NOT NULL,
            descripcion TEXT,
            activo INTEGER DEFAULT 1
          )
        ''');
        print('✅ Migración v8: Tabla unidades_medida creada');
      } catch (e) {
        print('⚠️ Migración v8: $e');
      }
    }
  }

  Future _insertarDatosEjemplo(Database db) async {
    // DATOS DE EJEMPLO ELIMINADOS - La app inicia con base de datos vacía
    // Los datos deben ser creados manualmente o sincronizados desde el servidor
  }

  Future close() async {
    if (!_esWeb) {
      final db = await instance.database;
      db.close();
    }
  }

  /// Limpiar todas las tablas de la base de datos (eliminar todos los datos locales)
  Future<void> limpiarTodasLasTablas() async {
    if (_esWeb) {
      _sharedData.productos.clear();
      _sharedData.empleados.clear();
      _sharedData.clientes.clear();
      _sharedData.proveedores.clear();
      _sharedData.ventas.clear();
      _sharedData.ventaDetalles.clear();
      _sharedData.compras.clear();
      _sharedData.compraDetalles.clear();
      print('🧹 Datos limpiados (modo web)');
      return;
    }

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('productos');
      await txn.delete('empleados');
      await txn.delete('clientes');
      await txn.delete('proveedores');
      await txn.delete('ventas');
      await txn.delete('venta_detalles');
      await txn.delete('compras');
      await txn.delete('compra_detalles');
      await txn.delete('sync_referencias');
    });
    print('🧹 Todas las tablas limpiadas exitosamente');
  }

  // ============================================
  // MÉTODOS PARA SINCRONIZACIÓN
  // ============================================

  /// Obtener una venta por ID
  Future<Venta?> getVentaById(int id) async {
    if (_esWeb) {
      try {
        return _sharedData.ventas.firstWhere((v) => v.id == id);
      } catch (e) {
        return null;
      }
    }
    final db = await database;
    final maps = await db.query(
      'ventas',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Venta.fromMap(maps.first);
    }
    return null;
  }

  /// Obtener todas las ventas
  Future<List<Venta>> getAllVentas() async {
    if (_esWeb) {
      return _sharedData.ventas;
    }
    final db = await database;
    final maps = await db.query('ventas', orderBy: 'fecha DESC');
    return maps.map((m) => Venta.fromMap(m)).toList();
  }

  /// Obtener detalles de una venta
  Future<List<VentaDetalle>> getVentaDetalles(int ventaId) async {
    if (_esWeb) {
      return _sharedData.ventaDetalles.where((d) => d.ventaId == ventaId).toList();
    }
    final db = await database;
    final maps = await db.query(
      'venta_detalles',
      where: 'venta_id = ?',
      whereArgs: [ventaId],
    );
    return maps.map((m) => VentaDetalle.fromMap(m)).toList();
  }

  /// Verificar si una venta externa ya existe localmente
  Future<bool> existeVentaExterna(String deviceId, int? localId) async {
    if (_esWeb) return false; // En web no hay duplicados complejos
    final db = await database;
    final maps = await db.query(
      'sync_referencias',
      where: 'tabla = ? AND device_id = ? AND server_id = ?',
      whereArgs: ['ventas', deviceId, localId],
    );
    return maps.isNotEmpty;
  }

  /// Insertar venta desde sincronización
  Future<int> insertVentaSync(Venta venta) async {
    if (_esWeb) {
      final newId = _sharedData.ventas.isEmpty ? 1 : _sharedData.ventas.map((v) => v.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final newVenta = venta.copyWith(id: newId);
      _sharedData.ventas.add(newVenta);
      return newId;
    }
    final db = await database;
    return await db.insert('ventas', venta.toMap());
  }

  /// Insertar detalle de venta desde sincronización
  Future<void> insertVentaDetalleSync(VentaDetalle detalle) async {
    if (_esWeb) {
      final newId = _sharedData.ventaDetalles.isEmpty ? 1 : _sharedData.ventaDetalles.map((d) => d.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      final newDetalle = detalle.copyWith(id: newId);
      _sharedData.ventaDetalles.add(newDetalle);
      return;
    }
    final db = await database;
    await db.insert('venta_detalles', detalle.toMap());
  }

  /// Guardar referencia de sincronización
  Future<void> guardarReferenciaSync({
    required int localId,
    required int serverId,
    required String deviceId,
  }) async {
    if (_esWeb) return;
    final db = await database;
    await db.insert('sync_referencias', {
      'tabla': 'ventas',
      'local_id': localId,
      'server_id': serverId,
      'device_id': deviceId,
      'fecha_sync': DateTime.now().toIso8601String(),
    });
  }

  /// Obtener ventas pendientes de sincronizar (sin referencia)
  Future<List<Venta>> getVentasPendientesSync() async {
    if (_esWeb) return _sharedData.ventas;
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT v.* FROM ventas v
      LEFT JOIN sync_referencias s ON v.id = s.local_id AND s.tabla = 'ventas'
      WHERE s.id IS NULL
      ORDER BY v.fecha DESC
    ''');
    return maps.map((m) => Venta.fromMap(m)).toList();
  }

  // ============================================
}

/// Datos compartidos en memoria para uso en web
/// Esto permite que la app funcione en web sin SQLite
class SharedData {
  static final SharedData _instance = SharedData._internal();
  factory SharedData() => _instance;
  SharedData._internal();

  List<Empleado> empleados = [];
  List<Producto> productos = [];
  List<Proveedor> proveedores = [];
  List<Cliente> clientes = [];
  List<Venta> ventas = [];
  List<VentaDetalle> ventaDetalles = [];
  List<Compra> compras = [];
  List<CompraDetalle> compraDetalles = [];
  List<UnidadMedida> unidadesMedida = [];

  bool _inicializado = false;

  void inicializar() {
    if (_inicializado) return;

    // Inicializar listas vacías (sin datos de ejemplo)
    empleados = [];
    productos = [];
    proveedores = [];
    clientes = [];
    ventas = [];
    ventaDetalles = [];
    compras = [];
    compraDetalles = [];
    unidadesMedida = [];

    _inicializado = true;
  }
}
