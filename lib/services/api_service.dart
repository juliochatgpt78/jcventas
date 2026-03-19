import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config_service.dart';

/// Servicio para conectar con la API de WAMP
/// La configuración se lee dinámicamente desde SharedPreferences
class ApiService {
  // ============================================
  // CONFIGURACIÓN - Se carga desde Preferences
  // ============================================
  
  /// Obtener URL base desde configuración
  static String get baseUrl => ConfigService.instance.getBaseUrl();
  
  /// Obtener device_id desde configuración
  static String get deviceId => ConfigService.instance.getDeviceId();
  
  // Cliente HTTP reutilizable
  static final http.Client _client = http.Client();
  
  // ============================================
  // MÉTODOS HTTP
  // ============================================
  
  /// GET request
  static Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? params}) async {
    try {
      // Verificar modo offline
      if (ConfigService.instance.getOfflineMode()) {
        return {'error': true, 'message': 'Modo offline activado'};
      }
      
      var uri = Uri.parse('$baseUrl/$endpoint');
      print('📡 GET: $uri');
      if (params != null) {
        uri = uri.replace(queryParameters: params);
      }
      
      final response = await _client.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      
      print('📡 Respuesta: ${response.statusCode}');
      return _handleResponse(response);
    } catch (e) {
      print('❌ Error GET: $e');
      return {'error': true, 'message': 'Error de conexión: $e'};
    }
  }
  
  /// POST request
  static Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> data) async {
    try {
      // Verificar modo offline
      if (ConfigService.instance.getOfflineMode()) {
        return {'error': true, 'message': 'Modo offline activado'};
      }
      
      final uri = Uri.parse('$baseUrl/$endpoint');
      print('📡 POST: $uri');
      print('📡 Body: ${jsonEncode(data).substring(0, min(200, jsonEncode(data).length))}...');
      
      final response = await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      ).timeout(const Duration(seconds: 15));
      
      print('📡 Respuesta: ${response.statusCode}');
      print('📡 Body: ${response.body.substring(0, min(200, response.body.length))}');
      
      return _handleResponse(response);
    } catch (e) {
      print('❌ Error POST: $e');
      return {'error': true, 'message': 'Error de conexión: $e'};
    }
  }
  
  /// Helper para min
  static int min(int a, int b) => a < b ? a : b;
  
  /// Manejar respuesta HTTP
  static Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      return {
        'error': true,
        'message': 'Error del servidor: ${response.statusCode}',
        'body': response.body,
      };
    }
  }
  
  /// Verificar conexión con el servidor
  static Future<bool> verificarConexion() async {
    // Si está en modo offline, siempre retorna false
    if (ConfigService.instance.getOfflineMode()) {
      return false;
    }
    
    try {
      final result = await get('verificar.php');
      return result['success'] == true;
    } catch (e) {
      return false;
    }
  }
  
  /// Obtener estado de conexión detallado
  static Future<Map<String, dynamic>> getEstadoConexion() async {
    final isOffline = ConfigService.instance.getOfflineMode();
    final url = baseUrl;
    
    if (isOffline) {
      return {
        'conectado': false,
        'modo_offline': true,
        'url': url,
        'mensaje': 'Modo offline activado',
      };
    }
    
    final conectado = await verificarConexion();
    return {
      'conectado': conectado,
      'modo_offline': false,
      'url': url,
      'mensaje': conectado ? 'Conectado al servidor' : 'No se pudo conectar al servidor',
    };
  }
}
