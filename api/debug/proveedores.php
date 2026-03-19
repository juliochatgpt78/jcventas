<?php
/**
 * JC Ventas - API de Diagnóstico de Proveedores
 * Endpoint: /debug/proveedores.php
 * Muestra todos los proveedores en la base de datos
 */

require_once '../config/database.php';

header('Content-Type: application/json');

$database = new Database();
$db = $database->getConnection();

try {
    // Consulta para obtener todos los proveedores
    $stmt = $db->query("SELECT * FROM proveedores ORDER BY id");
    $proveedores = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    // Contar proveedores por estado
    $stmtEstado = $db->query("SELECT estado, COUNT(*) as cantidad FROM proveedores GROUP BY estado");
    $estadisticas = $stmtEstado->fetchAll(PDO::FETCH_ASSOC);
    
    // Información de la tabla
    $stmtInfo = $db->query("SHOW COLUMNS FROM proveedores");
    $columnas = $stmtInfo->fetchAll(PDO::FETCH_ASSOC);
    
    echo json_encode([
        'success' => true,
        'total' => count($proveedores),
        'estadisticas' => $estadisticas,
        'proveedores' => $proveedores,
        'estructura_tabla' => $columnas,
        'timestamp' => date('Y-m-d H:i:s'),
        'nota' => 'Este endpoint es solo para diagnóstico'
    ], JSON_PRETTY_PRINT);
    
} catch (Exception $e) {
    http_response_code(500);
    echo json_encode([
        'success' => false,
        'error' => $e->getMessage(),
        'timestamp' => date('Y-m-d H:i:s')
    ], JSON_PRETTY_PRINT);
}
?>
