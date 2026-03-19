<?php
/**
 * JC VENTAS API - Configuración de Base de Datos
 * 
 * Ajusta estos valores según tu configuración de WAMP Server
 */

// Configuración de la base de datos MARIADB
// WAMP usa MariaDB como servidor principal (puerto 3307)
define('DB_HOST', 'localhost');
define('DB_PORT', '3307');     // Puerto de MariaDB en WAMP
define('DB_USER', 'root');
define('DB_PASS', '');
define('DB_NAME', 'jcventas');

// Configuración de la API
define('API_VERSION', '1.0.0');
define('DEBUG_MODE', true);         // Cambiar a false en producción

// Headers CORS - Permitir acceso desde cualquier origen (ajustar en producción)
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type, Authorization, X-Device-ID");
header("Content-Type: application/json; charset=UTF-8");

// Manejar solicitudes OPTIONS (preflight)
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

// Respuesta de error consistente
function jsonResponse($success, $data = null, $message = '') {
    $response = [
        'success' => $success,
        'message' => $message,
        'timestamp' => date('Y-m-d H:i:s')
    ];
    
    if ($data !== null) {
        $response['data'] = $data;
    }
    
    echo json_encode($response);
    exit;
}

// Obtener datos del body (JSON)
function getJsonInput() {
    $json = file_get_contents('php://input');
    return json_decode($json, true) ?: [];
}

// Obtener ID del dispositivo del header
function getDeviceId() {
    return $_SERVER['HTTP_X_DEVICE_ID'] ?? 'unknown-device';
}

// Generar UUID v4
function generateUUID() {
    return sprintf(
        '%04x%04x-%04x-%04x-%04x-%04x%04x%04x',
        mt_rand(0, 0xffff),
        mt_rand(0, 0xffff),
        mt_rand(0, 0xffff),
        mt_rand(0, 0x0fff) | 0x4000,
        mt_rand(0, 0x3fff) | 0x8000,
        mt_rand(0, 0xffff),
        mt_rand(0, 0xffff),
        mt_rand(0, 0xffff)
    );
}
?>
