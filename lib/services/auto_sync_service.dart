import 'dart:async';
import '../services/sync_service.dart';

/// Servicio para sincronización automática
/// Se ejecuta después de cada operación CRUD
class AutoSyncService {
  static final AutoSyncService instance = AutoSyncService._init();
  
  // Timer para evitar múltiples sincronizaciones seguidas
  Timer? _debounceTimer;
  bool _isSyncing = false;
  
  AutoSyncService._init();
  
  /// Sincronizar automáticamente con debounce
  /// Espera 2 segundos después de la última operación para sincronizar
  void syncAutomatically() {
    // Cancelar timer anterior si existe
    _debounceTimer?.cancel();
    
    // Crear nuevo timer
    _debounceTimer = Timer(const Duration(seconds: 2), () async {
      await _performSync();
    });
  }
  
  /// Sincronización inmediata (sin esperar)
  Future<void> syncImmediate() async {
    _debounceTimer?.cancel();
    await _performSync();
  }
  
  Future<void> _performSync() async {
    if (_isSyncing) return;
    
    _isSyncing = true;
    try {
      print('🔄 Auto-sincronizando...');
      final result = await SyncService.instance.sincronizarTodo();
      
      if (result.exito) {
        print('✅ Auto-sync exitoso: ${result.totalSubidos} subidos, ${result.totalDescargados} descargados');
      } else {
        print('⚠️ Auto-sync falló: ${result.mensaje}');
      }
    } catch (e) {
      print('❌ Error en auto-sync: $e');
    } finally {
      _isSyncing = false;
    }
  }
  
  /// Forzar sincronización de un módulo específico
  Future<void> syncModulo(String modulo) async {
    if (_isSyncing) return;
    
    _isSyncing = true;
    try {
      print('🔄 Auto-sincronizando $modulo...');
      
      switch (modulo) {
        case 'productos':
          await SyncService.instance.sincronizarProductos();
          break;
        case 'empleados':
          await SyncService.instance.sincronizarEmpleados();
          break;
        case 'clientes':
          await SyncService.instance.sincronizarClientes();
          break;
        case 'proveedores':
          await SyncService.instance.sincronizarProveedores();
          break;
        case 'ventas':
          await SyncService.instance.sincronizarVentas();
          break;
        case 'compras':
          await SyncService.instance.sincronizarCompras();
          break;
      }
      
      print('✅ Auto-sync $modulo completado');
    } catch (e) {
      print('❌ Error auto-sync $modulo: $e');
    } finally {
      _isSyncing = false;
    }
  }
}
