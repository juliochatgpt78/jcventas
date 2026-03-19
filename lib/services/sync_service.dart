import '../database/database_helper.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import 'api_service.dart';
import 'package:uuid/uuid.dart';

/// Servicio para sincronizar datos entre dispositivo y servidor WAMP
class SyncService {
  static final SyncService instance = SyncService._init();
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  // Repositorios
  late final ProductoRepository _productoRepo;
  late final EmpleadoRepository _empleadoRepo;
  late final ClienteRepository _clienteRepo;
  late final ProveedorRepository _proveedorRepo;
  late final CompraRepository _compraRepo;
  late final VentaRepository _ventaRepo;
  
  SyncService._init() {
    _productoRepo = ProductoRepository();
    _empleadoRepo = EmpleadoRepository();
    _clienteRepo = ClienteRepository();
    _proveedorRepo = ProveedorRepository();
    _compraRepo = CompraRepository();
    _ventaRepo = VentaRepository();
  }
  
  // ============================================
  // SINCRONIZACIÓN COMPLETA - TODOS LOS MÓDULOS
  // ============================================
  
  /// Sincronización completa de todos los módulos
  Future<SincronizacionTotalResultado> sincronizarTodo() async {
    print('🔄 Iniciando sincronización completa con MariaDB...');
    
    // Verificar conexión
    final conectado = await ApiService.verificarConexion();
    if (!conectado) {
      print('❌ No hay conexión con el servidor MariaDB');
      return SincronizacionTotalResultado(
        exito: false,
        mensaje: 'No hay conexión con el servidor',
      );
    }
    
    print('✅ Conexión establecida con MariaDB');
    
    final resultado = SincronizacionTotalResultado(exito: true, mensaje: 'Sincronización completada');
    
    // 1. Sincronizar Empleados (primero, porque otros dependen de ellos)
    print('\n📋 === SINCRONIZANDO EMPLEADOS ===');
    final empResult = await sincronizarEmpleados();
    resultado.empleadosSubidos = empResult['subidos'] ?? 0;
    resultado.empleadosDescargados = empResult['descargados'] ?? 0;
    print('   Subidos: ${resultado.empleadosSubidos}, Descargados: ${resultado.empleadosDescargados}');
    
    // 2. Sincronizar Productos
    print('\n📦 === SINCRONIZANDO PRODUCTOS ===');
    final prodResult = await sincronizarProductos();
    resultado.productosSubidos = prodResult['subidos'] ?? 0;
    resultado.productosDescargados = prodResult['descargados'] ?? 0;
    print('   Subidos: ${resultado.productosSubidos}, Descargados: ${resultado.productosDescargados}');
    
    // 3. Sincronizar Clientes
    print('\n👥 === SINCRONIZANDO CLIENTES ===');
    final cliResult = await sincronizarClientes();
    resultado.clientesSubidos = cliResult['subidos'] ?? 0;
    resultado.clientesDescargados = cliResult['descargados'] ?? 0;
    print('   Subidos: ${resultado.clientesSubidos}, Descargados: ${resultado.clientesDescargados}');
    
    // 4. Sincronizar Proveedores
    print('\n🏢 === SINCRONIZANDO PROVEEDORES ===');
    final provResult = await sincronizarProveedores();
    resultado.proveedoresSubidos = provResult['subidos'] ?? 0;
    resultado.proveedoresDescargados = provResult['descargados'] ?? 0;
    print('   Subidos: ${resultado.proveedoresSubidos}, Descargados: ${resultado.proveedoresDescargados}');
    
    // 5. Sincronizar Compras
    print('\n🛒 === SINCRONIZANDO COMPRAS ===');
    final compResult = await sincronizarCompras();
    resultado.comprasSubidas = compResult['subidas'] ?? 0;
    resultado.comprasDescargadas = compResult['descargadas'] ?? 0;
    print('   Subidas: ${resultado.comprasSubidas}, Descargadas: ${resultado.comprasDescargadas}');
    
    // 6. Sincronizar Ventas
    print('\n💰 === SINCRONIZANDO VENTAS ===');
    final ventResult = await sincronizarVentas();
    resultado.ventasSubidas = ventResult['subidas'] ?? 0;
    resultado.ventasDescargadas = ventResult['descargadas'] ?? 0;
    print('   Subidas: ${resultado.ventasSubidas}, Descargadas: ${resultado.ventasDescargadas}');
    
    // RESUMEN FINAL
    print('\n✅ === RESUMEN DE SINCRONIZACIÓN ===');
    print('Total descargados: ${resultado.totalDescargados}');
    print('Total subidos: ${resultado.totalSubidos}');
    
    return resultado;
  }
  
  // ============================================
  // SINCRONIZACIÓN DE PRODUCTOS
  // ============================================
  
  Future<Map<String, int>> sincronizarProductos() async {
    final subidos = await _subirProductos();
    final descargados = await _descargarProductos();
    return {'subidos': subidos, 'descargados': descargados};
  }
  
  Future<int> _subirProductos() async {
    try {
      // Solo subir productos pendientes (sin server_id)
      final productos = await _productoRepo.getPendientesSync();
      if (productos.isEmpty) {
        print('ℹ️ No hay productos pendientes de sincronización');
        return 0;
      }
      
      print('📤 Subiendo ${productos.length} productos pendientes...');
      
      final data = productos.map((p) => {
        'local_id': p.id,
        'imagen': p.imagen,
        'nombre': p.nombre,
        'um': p.um,
        'precio_compra': p.precioCompra,
        'precio_venta': p.precioVenta,
        'stock': p.stock,
      }).toList();
      
      final response = await ApiService.post('sync/productos.php', {
        'device_id': ApiService.deviceId,
        'productos': data,
      });
      
      if (response['success'] == true) {
        print('✅ Productos: ${response['message']}');
        
        // Actualizar server_id de los productos sincronizados
        if (response['resultados'] != null) {
          for (final resultado in response['resultados']) {
            final localId = resultado['local_id'];
            final serverId = resultado['server_id'];
            final status = resultado['status'];
            
            if (localId != null && serverId != null && status == 'inserted') {
              await _productoRepo.updateServerId(localId, serverId);
              print('🔄 Producto $localId actualizado con server_id: $serverId');
            }
          }
        }
        
        return productos.length;
      }
      return 0;
    } catch (e) {
      print('❌ Error subiendo productos: $e');
      return 0;
    }
  }
  
  Future<int> _descargarProductos() async {
    try {
      print('📥 Descargando productos desde MariaDB...');
      final response = await ApiService.get('sync/productos.php');
      
      // Manejar diferentes formatos de respuesta del servidor
      bool success = response['success'] == true || response['éxito'] == true;
      List<dynamic>? productosData;
      
      if (response['productos'] != null) {
        productosData = response['productos'] as List<dynamic>?;
      } else if (response['data'] != null && response['data']['productos'] != null) {
        productosData = response['data']['productos'] as List<dynamic>?;
      }
      
      print('📥 Respuesta API productos: success=$success, count=${productosData?.length ?? 0}');
      
      if (!success || productosData == null) {
        print('⚠️ No se recibieron productos del servidor');
        return 0;
      }
      
      int importados = 0;
      int actualizados = 0;
      
      print('📥 Procesando ${productosData.length} productos...');
      
      for (final data in productosData) {
        final serverId = data['id'] as int?;
        if (serverId == null) continue;
        
        // Buscar si ya existe localmente por server_id
        final existente = await _productoRepo.getByServerId(serverId);
        
        final producto = Producto(
          id: existente?.id, // Mantener el ID local si existe
          serverId: serverId,
          imagen: data['imagen']?.toString(),
          nombre: data['nombre']?.toString() ?? 'Sin nombre',
          um: data['um']?.toString() ?? 'UND',
          precioCompra: (data['precio_compra'] ?? data['precioCompra'])?.toDouble() ?? 0,
          precioVenta: (data['precio_venta'] ?? data['precioVenta'])?.toDouble() ?? 0,
          stock: (data['stock'] ?? 0) as int,
        );
        
        if (existente != null) {
          // Actualizar existente
          await _productoRepo.update(producto);
          actualizados++;
        } else {
          // Insertar nuevo
          await _productoRepo.insertWithServerId(producto, serverId);
          importados++;
        }
      }
      
      print('✅ Productos descargados: $importados importados, $actualizados actualizados');
      return importados + actualizados;
    } catch (e, stack) {
      print('❌ Error descargando productos: $e');
      print('Stack: $stack');
      return 0;
    }
  }
  
  // ============================================
  // SINCRONIZACIÓN DE EMPLEADOS
  // ============================================
  
  Future<Map<String, int>> sincronizarEmpleados() async {
    final subidos = await _subirEmpleados();
    final descargados = await _descargarEmpleados();
    return {'subidos': subidos, 'descargados': descargados};
  }
  
  Future<int> _subirEmpleados() async {
    try {
      // Solo subir empleados pendientes (sin server_id)
      final empleados = await _empleadoRepo.getPendientesSync();
      if (empleados.isEmpty) {
        print('ℹ️ No hay empleados pendientes de sincronización');
        return 0;
      }
      
      print('📤 Subiendo ${empleados.length} empleados pendientes...');
      
      final data = empleados.map((e) => {
        'local_id': e.id,
        'codigo': e.codigo,
        'imagen': e.imagen,
        'nombre': e.nombre,
        'telefono': e.telefono,
        'direccion': e.direccion,
        'ubicacion': e.ubicacion,
        'cargo': e.cargo,
        'activo': e.activo ? 1 : 0,
      }).toList();
      
      final response = await ApiService.post('sync/empleados.php', {
        'device_id': ApiService.deviceId,
        'empleados': data,
      });
      
      if (response['success'] == true) {
        print('✅ Empleados: ${response['message']}');
        
        // Actualizar server_id de los empleados sincronizados
        if (response['resultados'] != null) {
          for (final resultado in response['resultados']) {
            final localId = resultado['local_id'];
            final serverId = resultado['server_id'];
            final status = resultado['status'];
            
            if (localId != null && serverId != null && status == 'inserted') {
              await _empleadoRepo.updateServerId(localId, serverId);
              print('🔄 Empleado $localId actualizado con server_id: $serverId');
            }
          }
        }
        
        return empleados.length;
      }
      return 0;
    } catch (e) {
      print('❌ Error subiendo empleados: $e');
      return 0;
    }
  }
  
  Future<int> _descargarEmpleados() async {
    try {
      print('📥 Descargando empleados desde MariaDB...');
      final response = await ApiService.get('sync/empleados.php');
      
      // Manejar diferentes formatos de respuesta del servidor
      // Formato 1: {"success": true, "empleados": [...]}
      // Formato 2: {"éxito": true, "data": {"empleados": [...]}}
      
      bool success = response['success'] == true || response['éxito'] == true;
      List<dynamic>? empleadosData;
      
      if (response['empleados'] != null) {
        // Formato directo
        empleadosData = response['empleados'] as List<dynamic>?;
      } else if (response['data'] != null && response['data']['empleados'] != null) {
        // Formato anidado en data
        empleadosData = response['data']['empleados'] as List<dynamic>?;
      }
      
      print('📥 Respuesta API empleados: success=$success, count=${empleadosData?.length ?? 0}');
      print('📥 Estructura de respuesta: ${response.keys.join(", ")}');
      
      if (!success || empleadosData == null) {
        print('⚠️ No se recibieron empleados del servidor');
        return 0;
      }
      
      int importados = 0;
      int actualizados = 0;
      
      print('📥 Procesando ${empleadosData.length} empleados...');
      
      for (final data in empleadosData) {
        final serverId = data['id'] as int?;
        if (serverId == null) continue;
        
        // Buscar si ya existe localmente por server_id
        final existente = await _empleadoRepo.getByServerId(serverId);
        
        final empleado = Empleado(
          id: existente?.id, // Mantener el ID local si existe
          serverId: serverId,
          codigo: data['codigo']?.toString() ?? 'EMP-$serverId',
          imagen: data['imagen']?.toString(),
          nombre: data['nombre']?.toString() ?? 'Sin nombre',
          telefono: data['telefono']?.toString(),
          direccion: data['direccion']?.toString(),
          ubicacion: data['ubicacion']?.toString(),
          cargo: data['cargo']?.toString(),
          activo: data['activo'] == 1 || data['activo'] == true,
        );
        
        if (existente != null) {
          // Actualizar existente
          await _empleadoRepo.update(empleado);
          actualizados++;
        } else {
          // Insertar nuevo
          await _empleadoRepo.insertWithServerId(empleado, serverId);
          importados++;
        }
      }
      
      print('✅ Empleados descargados: $importados importados, $actualizados actualizados');
      return importados + actualizados;
    } catch (e, stack) {
      print('❌ Error descargando empleados: $e');
      print('Stack: $stack');
      return 0;
    }
  }
  
  // ============================================
  // SINCRONIZACIÓN DE CLIENTES
  // ============================================
  
  Future<Map<String, int>> sincronizarClientes() async {
    final subidos = await _subirClientes();
    final descargados = await _descargarClientes();
    return {'subidos': subidos, 'descargados': descargados};
  }
  
  Future<int> _subirClientes() async {
    try {
      // Solo subir clientes pendientes (sin server_id)
      final clientes = await _clienteRepo.getPendientesSync();
      if (clientes.isEmpty) {
        print('ℹ️ No hay clientes pendientes de sincronización');
        return 0;
      }
      
      print('📤 Subiendo ${clientes.length} clientes pendientes...');
      
      // Asegurar que todos los clientes tengan UUID antes de subir
      final clientesConUuid = <Cliente>[];
      for (final c in clientes) {
        if (c.uuid == null || c.uuid!.isEmpty) {
          // Generar UUID para clientes que no lo tengan
          final nuevoUuid = const Uuid().v4();
          final clienteConUuid = c.copyWith(uuid: nuevoUuid);
          // Actualizar en la base de datos local
          await _clienteRepo.update(clienteConUuid);
          clientesConUuid.add(clienteConUuid);
          print('📝 UUID generado para cliente ${c.id} (${c.nombre}): $nuevoUuid');
        } else {
          clientesConUuid.add(c);
        }
      }
      
      final data = clientesConUuid.map((c) => {
        'local_id': c.id,
        'uuid': c.uuid, // Enviar UUID al servidor
        'nombre': c.nombre,
        'telefono': c.telefono,
        'email': c.email,
        'direccion': c.direccion,
        'documento': c.documento,
        'tipo_documento': c.tipoDocumento,
        'estado': c.estado,
      }).toList();
      
      final response = await ApiService.post('sync/clientes.php', {
        'device_id': ApiService.deviceId,
        'clientes': data,
      });
      
      if (response['success'] == true) {
        print('✅ Clientes: ${response['message']}');
        
        // Actualizar server_id de los clientes sincronizados
        if (response['resultados'] != null) {
          for (final resultado in response['resultados']) {
            final localId = resultado['local_id'];
            final serverId = resultado['server_id'];
            final status = resultado['status'];
            // final uuid = resultado['uuid']; // UUID disponible si se necesita en el futuro
            
            if (localId != null && serverId != null) {
              if (status == 'inserted' || status == 'updated') {
                await _clienteRepo.updateServerId(localId, serverId);
                print('🔄 Cliente $localId actualizado con server_id: $serverId');
              }
            }
          }
        }
        
        return clientes.length;
      }
      return 0;
    } catch (e) {
      print('❌ Error subiendo clientes: $e');
      return 0;
    }
  }

  Future<int> _descargarClientes() async {
    try {
      print('📥 Descargando clientes desde MariaDB...');
      final response = await ApiService.get('sync/clientes.php');
      
      // Manejar diferentes formatos de respuesta del servidor
      bool success = response['success'] == true || response['éxito'] == true;
      List<dynamic>? clientesData;
      
      if (response['clientes'] != null) {
        clientesData = response['clientes'] as List<dynamic>?;
      } else if (response['data'] != null && response['data']['clientes'] != null) {
        clientesData = response['data']['clientes'] as List<dynamic>?;
      }
      
      print('📥 Respuesta API clientes: success=$success, count=${clientesData?.length ?? 0}');
      
      if (!success || clientesData == null) {
        print('⚠️ No se recibieron clientes del servidor');
        return 0;
      }
      
      int importados = 0;
      int actualizados = 0;
      
      print('📥 Procesando ${clientesData.length} clientes...');
      
      for (final data in clientesData) {
        final serverId = data['id'] as int?;
        final uuid = data['uuid'] as String?;
        
        if (serverId == null) continue;
        
        // Buscar si ya existe localmente por server_id
        Cliente? existente = await _clienteRepo.getByServerId(serverId);
        
        // Si no se encontró por server_id, buscar por UUID
        if (existente == null && uuid != null) {
          existente = await _clienteRepo.getByUuid(uuid);
          if (existente != null) {
            await _clienteRepo.updateServerId(existente.id!, serverId);
          }
        }
        
        // Si aún no se encontró, buscar por documento como último recurso
        if (existente == null && data['documento'] != null && data['documento'].toString().isNotEmpty) {
          final documento = data['documento'].toString();
          final clientesLocales = await _clienteRepo.getAll();
          for (final local in clientesLocales) {
            if (local.documento != null && local.documento!.toLowerCase() == documento.toLowerCase()) {
              existente = local;
              await _clienteRepo.updateServerId(local.id!, serverId);
              break;
            }
          }
        }
        
        // Si aún no se encontró, buscar por nombre
        if (existente == null && data['nombre'] != null) {
          final nombreServidor = data['nombre'].toString();
          final clientesLocales = await _clienteRepo.getAll();
          for (final local in clientesLocales) {
            if (local.nombre.trim().toLowerCase() == nombreServidor.trim().toLowerCase()) {
              existente = local;
              await _clienteRepo.updateServerId(local.id!, serverId);
              break;
            }
          }
        }
        
        final cliente = Cliente(
          id: existente?.id,
          serverId: serverId,
          uuid: uuid ?? existente?.uuid,
          nombre: data['nombre']?.toString() ?? 'Sin nombre',
          telefono: data['telefono']?.toString(),
          email: data['email']?.toString(),
          direccion: data['direccion']?.toString(),
          documento: data['documento']?.toString(),
          tipoDocumento: data['tipo_documento']?.toString(),
          estado: data['estado']?.toString() ?? 'Activo',
        );
        
        if (existente != null) {
          await _clienteRepo.update(cliente);
          actualizados++;
        } else {
          await _clienteRepo.insertWithServerId(cliente, serverId);
          importados++;
        }
      }
      
      print('✅ Clientes descargados: $importados importados, $actualizados actualizados');
      return importados + actualizados;
    } catch (e, stack) {
      print('❌ Error descargando clientes: $e');
      print('Stack: $stack');
      return 0;
    }
  }
  
  // ============================================
  // SINCRONIZACIÓN DE PROVEEDORES
  // ============================================
  
  Future<Map<String, int>> sincronizarProveedores() async {
    final subidos = await _subirProveedores();
    final descargados = await _descargarProveedores();
    return {'subidos': subidos, 'descargados': descargados};
  }
  
  Future<int> _subirProveedores() async {
    try {
      // Solo subir proveedores pendientes (sin server_id)
      final proveedores = await _proveedorRepo.getPendientesSync();
      if (proveedores.isEmpty) {
        print('ℹ️ No hay proveedores pendientes de sincronización');
        return 0;
      }
      
      print('📤 Subiendo ${proveedores.length} proveedores pendientes...');
      
      final data = proveedores.map((p) => {
        'local_id': p.id,
        'nombre': p.nombre,
        'contacto': p.contacto,
        'telefono': p.telefono,
        'email': p.email,
        'direccion': p.direccion,
        'productos': p.productos,
        'estado': p.estado,
      }).toList();
      
      final response = await ApiService.post('sync/proveedores.php', {
        'device_id': ApiService.deviceId,
        'proveedores': data,
      });
      
      if (response['success'] == true) {
        print('✅ Proveedores: ${response['message']}');
        
        // Actualizar server_id de los proveedores sincronizados
        if (response['resultados'] != null) {
          for (final resultado in response['resultados']) {
            final localId = resultado['local_id'];
            final serverId = resultado['server_id'];
            final status = resultado['status'];
            
            if (localId != null && serverId != null && status == 'inserted') {
              await _proveedorRepo.updateServerId(localId, serverId);
              print('🔄 Proveedor $localId actualizado con server_id: $serverId');
            }
          }
        }
        
        return proveedores.length;
      }
      return 0;
    } catch (e) {
      print('❌ Error subiendo proveedores: $e');
      return 0;
    }
  }
  
  Future<int> _descargarProveedores() async {
    try {
      print('📥 Descargando proveedores desde MariaDB...');
      final response = await ApiService.get('sync/proveedores.php');
      
      // Manejar diferentes formatos de respuesta del servidor
      bool success = response['success'] == true || response['éxito'] == true;
      List<dynamic>? proveedoresData;
      
      if (response['proveedores'] != null) {
        proveedoresData = response['proveedores'] as List<dynamic>?;
      } else if (response['data'] != null && response['data']['proveedores'] != null) {
        proveedoresData = response['data']['proveedores'] as List<dynamic>?;
      }
      
      print('📥 Respuesta API proveedores: success=$success, count=${proveedoresData?.length ?? 0}');
      
      if (!success || proveedoresData == null) {
        print('⚠️ No se recibieron proveedores del servidor');
        return 0;
      }
      
      int importados = 0;
      int actualizados = 0;
      
      print('📥 Procesando ${proveedoresData.length} proveedores...');
      
      for (final data in proveedoresData) {
        final serverId = data['id'] as int?;
        if (serverId == null) continue;
        
        // Buscar si ya existe localmente por server_id
        final existente = await _proveedorRepo.getByServerId(serverId);
        
        // Si no existe por server_id, buscar por nombre como respaldo
        Proveedor? existentePorNombre;
        if (existente == null && data['nombre'] != null) {
          final nombreServidor = data['nombre'].toString();
          final proveedoresLocales = await _proveedorRepo.getAll();
          for (final local in proveedoresLocales) {
            if (local.nombre.trim().toLowerCase() == nombreServidor.trim().toLowerCase()) {
              existentePorNombre = local;
              // Actualizar el server_id para futuras sincronizaciones
              if (local.id != null) {
                await _proveedorRepo.updateServerId(local.id!, serverId);
              }
              break;
            }
          }
        }
        
        final proveedorExistente = existente ?? existentePorNombre;
        
        final proveedor = Proveedor(
          id: proveedorExistente?.id, // Mantener el ID local si existe
          serverId: serverId,
          nombre: data['nombre']?.toString() ?? 'Sin nombre',
          contacto: data['contacto']?.toString(),
          telefono: data['telefono']?.toString(),
          email: data['email']?.toString(),
          direccion: data['direccion']?.toString(),
          productos: data['productos']?.toString(),
          estado: data['estado']?.toString() ?? 'Activo',
        );
        
        if (proveedorExistente != null) {
          // Actualizar existente
          await _proveedorRepo.update(proveedor);
          actualizados++;
        } else {
          // Insertar nuevo
          await _proveedorRepo.insertWithServerId(proveedor, serverId);
          importados++;
        }
      }
      
      print('✅ Proveedores descargados: $importados importados, $actualizados actualizados');
      return importados + actualizados;
    } catch (e, stackTrace) {
      print('❌ Error descargando proveedores: $e');
      print('Stack: $stackTrace');
      return 0;
    }
  }
  
  // ============================================
  // SINCRONIZACIÓN DE COMPRAS
  // ============================================
  
  Future<Map<String, int>> sincronizarCompras() async {
    final subidas = await _subirCompras();
    final descargadas = await _descargarCompras();
    return {'subidas': subidas, 'descargadas': descargadas};
  }
  
  Future<int> _subirCompras() async {
    try {
      // Solo subir compras pendientes (sin server_id)
      final compras = await _compraRepo.getPendientesSync();
      if (compras.isEmpty) {
        print('ℹ️ No hay compras pendientes de sincronización');
        return 0;
      }

      print('📤 Subiendo ${compras.length} compras pendientes...');

      // Verificar estado de sincronización de proveedores y productos
      final proveedores = await _proveedorRepo.getAll();
      final productos = await _productoRepo.getAll();

      final proveedoresConServerId = proveedores.where((p) => p.serverId != null).length;
      final productosConServerId = productos.where((p) => p.serverId != null).length;

      print('📊 Estado de sincronización:');
      print('   Proveedores: $proveedoresConServerId/${proveedores.length} sincronizados');
      print('   Productos: $productosConServerId/${productos.length} sincronizados');

      final data = <Map<String, dynamic>>[];
      int comprasConError = 0;

      for (final c in compras) {
        // Obtener detalles de cada compra
        final detalles = await _compraRepo.getDetalles(c.id!);

        if (detalles.isEmpty) {
          print('⚠️ Compra ${c.id} (${c.codigo}) no tiene detalles, se omitirá');
          continue;
        }

        // Obtener el proveedor para conseguir su server_id
        if (c.proveedorId == null) {
          print('⚠️ Compra ${c.id} (${c.codigo}) no tiene proveedor asignado, se omitirá');
          comprasConError++;
          continue;
        }

        final proveedor = await _proveedorRepo.getById(c.proveedorId!);
        if (proveedor == null) {
          print('❌ Error: No se encontró el proveedor local ${c.proveedorId} para la compra ${c.id}');
          comprasConError++;
          continue;
        }

        if (proveedor.serverId == null) {
          print('❌ Error: El proveedor ${proveedor.nombre} (ID local: ${proveedor.id}) no tiene server_id. Sincronice los proveedores primero.');
          comprasConError++;
          continue;
        }

        // Validar y preparar detalles de la compra
        final detallesValidos = <Map<String, dynamic>>[];
        bool tieneErrorDetalle = false;

        for (final detalle in detalles) {
          // Obtener el producto para conseguir su server_id
          final producto = await _productoRepo.getById(detalle.productoId);
          if (producto == null) {
            print('❌ Error: No se encontró el producto local ${detalle.productoId} para la compra ${c.id}');
            tieneErrorDetalle = true;
            break;
          }

          if (producto.serverId == null) {
            print('❌ Error: El producto ${producto.nombre} (ID local: ${producto.id}) no tiene server_id. Sincronice los productos primero.');
            tieneErrorDetalle = true;
            break;
          }

          detallesValidos.add({
            'producto_id': producto.serverId, // Enviar server_id, no el id local
            'cantidad': detalle.cantidad,
            'precio': detalle.precio,
          });
        }

        if (tieneErrorDetalle) {
          comprasConError++;
          continue;
        }

        // Agregar la compra completa con sus detalles anidados
        data.add({
          'local_id': c.id,
          'codigo': c.codigo,
          'proveedor_id': proveedor.serverId, // Enviar server_id, no el id local
          'fecha': c.fecha,
          'total': c.total,
          'estado': c.estado,
          'notas': c.notas,
          'detalles': detallesValidos,
        });

        print('  ✓ Compra ${c.codigo}: ${detallesValidos.length} detalles listos');
      }

      if (data.isEmpty) {
        print('⚠️ No hay datos válidos para sincronizar. Compras con error: $comprasConError');
        return 0;
      }

      print('📤 Enviando ${data.length} compras al servidor...');

      final response = await ApiService.post('sync/compras.php', {
        'device_id': ApiService.deviceId,
        'compras': data,
      });

      print('📥 Respuesta del servidor: ${response['success'] == true ? 'ÉXITO' : 'FALLO'}');

      if (response['success'] == true) {
        print('✅ Compras sincronizadas');

        // Actualizar server_id de las compras sincronizadas
        if (response['resultados'] != null) {
          for (final resultado in response['resultados']) {
            final localId = resultado['local_id'];
            final serverId = resultado['server_id'];
            final status = resultado['status'];

            if (localId != null && serverId != null && status == 'inserted') {
              await _compraRepo.updateServerId(localId, serverId);
              print('🔄 Compra $localId actualizada con server_id: $serverId');
            }
          }
        }

        return data.length;
      } else {
        print('❌ Error del servidor: ${response['error'] ?? response['message'] ?? 'Desconocido'}');
        return 0;
      }
    } catch (e, stackTrace) {
      print('❌ Error subiendo compras: $e');
      print('Stack trace: $stackTrace');
      return 0;
    }
  }
  
  Future<int> _descargarCompras() async {
    try {
      final params = {'device_id': ApiService.deviceId};
      final response = await ApiService.get('sync/compras.php', params: params);
      
      if (response['success'] != true || response['compras'] == null) return 0;
      
      int importadas = 0;
      for (final data in response['compras']) {
        // Generar código único para la compra importada
        final codigo = 'SYNC-${DateTime.now().millisecondsSinceEpoch}-$importadas';
        
        final compra = Compra(
          id: null,
          codigo: codigo,
          proveedorId: data['proveedor_id'],
          fecha: data['fecha'],
          total: data['total']?.toDouble() ?? 0,
          estado: 'Recibida', // Compras sincronizadas se marcan como recibidas
          notas: '[SYNC] ${data['notas'] ?? ''}',
        );
        
        // Crear detalle de la compra
        final detalle = CompraDetalle(
          compraId: 0, // Se actualizará después
          productoId: data['producto_id'],
          cantidad: data['cantidad'],
          precio: data['precio_unitario']?.toDouble() ?? 0,
        );
        
        await _compraRepo.insert(compra, [detalle]);
        importadas++;
      }
      
      print('✅ Compras importadas: $importadas');
      return importadas;
    } catch (e) {
      print('❌ Error descargando compras: $e');
      return 0;
    }
  }
  
  // ============================================
  // SINCRONIZACIÓN DE VENTAS (métodos originales)
  // ============================================
  
  Future<Map<String, int>> sincronizarVentas() async {
    final subidas = await sincronizarVentasAlServidor();
    final descargadas = await sincronizarVentasDesdeServidor();
    return {'subidas': subidas, 'descargadas': descargadas};
  }
  
  /// Sincronizar ventas locales → Servidor (subir)
  Future<int> sincronizarVentasAlServidor({List<int>? ventaIds}) async {
    try {
      List<Venta> ventas;
      if (ventaIds != null) {
        ventas = [];
        for (var id in ventaIds) {
          final venta = await _db.getVentaById(id);
          if (venta != null) ventas.add(venta);
        }
      } else {
        // Solo subir ventas pendientes (sin server_id)
        ventas = await _ventaRepo.getPendientesSync();
        if (ventas.isEmpty) {
          print('ℹ️ No hay ventas pendientes de sincronización');
          return 0;
        }
        print('📤 Subiendo ${ventas.length} ventas pendientes...');
      }
      
      if (ventas.isEmpty) return 0;
      
      final ventasData = await Future.wait(ventas.map((venta) async {
        final detalles = await _db.getVentaDetalles(venta.id!);
        return {
          'local_id': venta.id,
          'fecha': venta.fecha,
          'empleado_id': venta.empleadoId,
          'gastos': venta.gastos,
          'salario': venta.salario,
          'total_ventas': venta.totalVentas,
          'total_neto': venta.totalNeto,
          'notas': venta.notas,
          'detalles': detalles.map((d) => {
            'producto_id': d.productoId,
            'stock_inicial': d.stockInicial,
            'stock_final': d.stockFinal,
            'cantidad_vendida': d.cantidadVendida,
            'precio_venta': d.precioVenta,
            'subtotal': d.subtotal,
          }).toList(),
        };
      }));
      
      final response = await ApiService.post('sync/ventas.php', {
        'device_id': ApiService.deviceId,
        'ventas': ventasData,
      });
      
      if (response['success'] == true) {
        print('✅ ${response['message']}');
        
        // Actualizar server_id de las ventas sincronizadas
        if (response['resultados'] != null) {
          for (final resultado in response['resultados']) {
            final localId = resultado['local_id'];
            final serverId = resultado['server_id'];
            final status = resultado['status'];
            
            if (localId != null && serverId != null && status == 'inserted') {
              await _ventaRepo.updateServerId(localId, serverId);
              print('🔄 Venta $localId actualizada con server_id: $serverId');
            }
          }
        }
        
        return ventas.length;
      } else {
        print('❌ Error: ${response['error']}');
        return 0;
      }
    } catch (e) {
      print('❌ Error sincronizando ventas: $e');
      return 0;
    }
  }
  
  /// Sincronizar ventas del servidor → Local (descargar)
  Future<int> sincronizarVentasDesdeServidor({String? desdeFecha}) async {
    try {
      final params = {
        'device_id': ApiService.deviceId,
        if (desdeFecha != null) 'desde': desdeFecha,
      };
      
      final response = await ApiService.get('sync/ventas.php', params: params);
      
      if (response['success'] != true || response['ventas'] == null) {
        print('❌ No se pudieron obtener ventas del servidor');
        return 0;
      }
      
      final List<dynamic> ventasServidor = response['ventas'];
      int ventasImportadas = 0;
      
      for (final ventaData in ventasServidor) {
        final existe = await _db.existeVentaExterna(
          ventaData['device_id'],
          ventaData['local_id'],
        );
        
        if (!existe) {
          final nuevaVenta = Venta(
            fecha: ventaData['fecha'],
            empleadoId: ventaData['empleado_id'],
            gastos: ventaData['gastos']?.toDouble() ?? 0,
            salario: ventaData['salario']?.toDouble() ?? 0,
            totalVentas: ventaData['total_ventas']?.toDouble() ?? 0,
            totalNeto: ventaData['total_neto']?.toDouble() ?? 0,
            notas: '[SYNC] ${ventaData['notas'] ?? ''}',
          );
          
          final localId = await _db.insertVentaSync(nuevaVenta);
          
          if (ventaData['detalles'] != null) {
            for (final detData in ventaData['detalles']) {
              final detalle = VentaDetalle(
                ventaId: localId,
                productoId: detData['producto_id'],
                stockInicial: detData['stock_inicial'],
                stockFinal: detData['stock_final'],
                cantidadVendida: detData['cantidad_vendida'],
                precioVenta: detData['precio_venta']?.toDouble() ?? 0,
                subtotal: detData['subtotal']?.toDouble() ?? 0,
              );
              await _db.insertVentaDetalleSync(detalle);
            }
          }
          
          await _db.guardarReferenciaSync(
            localId: localId,
            serverId: ventaData['id'],
            deviceId: ventaData['device_id'],
          );
          
          ventasImportadas++;
        }
      }
      
      print('✅ $ventasImportadas ventas importadas del servidor');
      return ventasImportadas;
    } catch (e) {
      print('❌ Error descargando ventas: $e');
      return 0;
    }
  }
  
  /// Verificar estado de conexión
  Future<Map<String, dynamic>> verificarEstado() async {
    final conectado = await ApiService.verificarConexion();
    final ventasPendientes = await _db.getVentasPendientesSync();
    
    return {
      'conectado': conectado,
      'ventas_pendientes': ventasPendientes.length,
      'device_id': ApiService.deviceId,
    };
  }
}

/// Resultado de sincronización total
class SincronizacionTotalResultado {
  final bool exito;
  final String mensaje;
  
  int empleadosSubidos = 0;
  int empleadosDescargados = 0;
  int productosSubidos = 0;
  int productosDescargados = 0;
  int clientesSubidos = 0;
  int clientesDescargados = 0;
  int proveedoresSubidos = 0;
  int proveedoresDescargados = 0;
  int comprasSubidas = 0;
  int comprasDescargadas = 0;
  int ventasSubidas = 0;
  int ventasDescargadas = 0;
  
  SincronizacionTotalResultado({
    required this.exito,
    required this.mensaje,
  });
  
  int get totalSubidos => 
    empleadosSubidos + productosSubidos + clientesSubidos + 
    proveedoresSubidos + comprasSubidas + ventasSubidas;
    
  int get totalDescargados => 
    empleadosDescargados + productosDescargados + clientesDescargados + 
    proveedoresDescargados + comprasDescargadas + ventasDescargadas;
  
  @override
  String toString() {
    return 'SincronizacionTotalResultado{exito: $exito, subidos: $totalSubidos, descargados: $totalDescargados}';
  }
}

/// Resultado de sincronización simple (para compatibilidad)
class SincronizacionResultado {
  final bool exito;
  final String mensaje;
  final int ventasSubidas;
  final int ventasDescargadas;
  
  SincronizacionResultado({
    required this.exito,
    required this.mensaje,
    this.ventasSubidas = 0,
    this.ventasDescargadas = 0,
  });
}
