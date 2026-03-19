import 'package:shared_preferences/shared_preferences.dart';

/// Servicio para almacenar y recuperar configuración local
/// Usa SharedPreferences para persistir datos entre sesiones
class ConfigService {
  static final ConfigService instance = ConfigService._init();
  SharedPreferences? _prefs;
  
  // Claves para almacenamiento
  static const String _keyServerIp = 'server_ip';
  static const String _keyServerPort = 'server_port';
  static const String _keyApiPath = 'api_path';
  static const String _keyDeviceId = 'device_id';
  static const String _keyLastSync = 'last_sync';
  static const String _keyOfflineMode = 'offline_mode';
  
  // Valores por defecto
  static const String _defaultIp = '192.168.40.10';  // Cambia por tu IP local
  static const String _defaultPort = '80';
  static const String _defaultApiPath = 'jcventas/api';  // Ruta correcta
  
  ConfigService._init();
  
  /// Inicializar el servicio (llamar al inicio de la app)
  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance()
          .timeout(const Duration(seconds: 5));
      
      // Generar device_id si no existe
      if (!hasDeviceId()) {
        final newDeviceId = 'device_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().hashCode}';
        await setDeviceId(newDeviceId);
      }
    } catch (e) {
      // Si hay error, _prefs queda null y se usan valores por defecto
      print('ConfigService init error: $e');
      _prefs = null;
    }
  }
  
  // ============================================
  // CONFIGURACIÓN DEL SERVIDOR
  // ============================================
  
  /// Obtener IP del servidor
  String getServerIp() {
    return _prefs?.getString(_keyServerIp) ?? _defaultIp;
  }
  
  /// Guardar IP del servidor
  Future<bool> setServerIp(String ip) async {
    return await _prefs?.setString(_keyServerIp, ip) ?? false;
  }
  
  /// Obtener puerto del servidor
  String getServerPort() {
    return _prefs?.getString(_keyServerPort) ?? _defaultPort;
  }
  
  /// Guardar puerto del servidor
  Future<bool> setServerPort(String port) async {
    return await _prefs?.setString(_keyServerPort, port) ?? false;
  }
  
  /// Obtener ruta de la API
  String getApiPath() {
    return _prefs?.getString(_keyApiPath) ?? _defaultApiPath;
  }
  
  /// Guardar ruta de la API
  Future<bool> setApiPath(String path) async {
    return await _prefs?.setString(_keyApiPath, path) ?? false;
  }
  
  /// Obtener URL base completa
  String getBaseUrl() {
    final ip = getServerIp();
    final port = getServerPort();
    final path = getApiPath();
    
    if (port == '80' || port == '443') {
      return 'http://$ip/$path';
    } else {
      return 'http://$ip:$port/$path';
    }
  }
  
  /// Verificar si hay configuración de servidor
  bool hasServerConfig() {
    return _prefs?.containsKey(_keyServerIp) ?? false;
  }
  
  // ============================================
  // CONFIGURACIÓN DEL DISPOSITIVO
  // ============================================
  
  /// Obtener ID único del dispositivo
  String getDeviceId() {
    return _prefs?.getString(_keyDeviceId) ?? 'unknown_device';
  }
  
  /// Guardar ID del dispositivo
  Future<bool> setDeviceId(String deviceId) async {
    return await _prefs?.setString(_keyDeviceId, deviceId) ?? false;
  }
  
  /// Verificar si tiene device_id
  bool hasDeviceId() {
    return _prefs?.containsKey(_keyDeviceId) ?? false;
  }
  
  // ============================================
  // CONFIGURACIÓN DE SINCRONIZACIÓN
  // ============================================
  
  /// Obtener fecha de última sincronización
  DateTime? getLastSync() {
    final timestamp = _prefs?.getInt(_keyLastSync);
    if (timestamp != null) {
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
    return null;
  }
  
  /// Guardar fecha de última sincronización
  Future<bool> setLastSync(DateTime date) async {
    return await _prefs?.setInt(_keyLastSync, date.millisecondsSinceEpoch) ?? false;
  }
  
  /// Verificar si está en modo offline
  bool getOfflineMode() {
    return _prefs?.getBool(_keyOfflineMode) ?? false;
  }
  
  /// Establecer modo offline
  Future<bool> setOfflineMode(bool enabled) async {
    return await _prefs?.setBool(_keyOfflineMode, enabled) ?? false;
  }
  
  // ============================================
  // MÉTODOS DE AYUDA
  // ============================================
  
  /// Restaurar configuración por defecto
  Future<bool> resetToDefaults() async {
    await setServerIp(_defaultIp);
    await setServerPort(_defaultPort);
    await setApiPath(_defaultApiPath);
    await setOfflineMode(false);
    return true;
  }
  
  /// Obtener toda la configuración como Map
  Map<String, dynamic> getAllConfig() {
    return {
      'server_ip': getServerIp(),
      'server_port': getServerPort(),
      'api_path': getApiPath(),
      'base_url': getBaseUrl(),
      'device_id': getDeviceId(),
      'last_sync': getLastSync()?.toIso8601String(),
      'offline_mode': getOfflineMode(),
    };
  }
}
