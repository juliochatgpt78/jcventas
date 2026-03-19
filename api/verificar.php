<?php
/**
 * JC VENTAS API - Verificar Conexión
 * Endpoint simple para verificar que la API está funcionando
 */
require_once 'db.php';

try {
    $db = Database::getInstance();
    
    // Verificar que la base de datos responde
    $stmt = $db->getConnection()->query("SELECT 1 as test");
    $result = $stmt->fetch();
    
    jsonResponse(true, [
        'api_version' => API_VERSION,
        'database' => DB_NAME,
        'server_time' => date('Y-m-d H:i:s'),
        'test_connection' => ($result['test'] == 1)
    ], 'API funcionando correctamente');
    
} catch (Exception $e) {
    jsonResponse(false, null, 'Error de conexión con la base de datos');
}
?>