<?php
/**
 * Script de migración para generar UUIDs a clientes existentes
 * Ejecutar después de agregar la columna uuid a la tabla clientes
 * 
 * Uso: php generate_uuids.php
 */

require_once '../config/database.php';

function generateUuid() {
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

try {
    $database = new Database();
    $db = $database->getConnection();
    
    // Buscar clientes sin UUID
    $stmt = $db->query("SELECT id, nombre FROM clientes WHERE uuid IS NULL");
    $clientes = $stmt->fetchAll();
    
    if (empty($clientes)) {
        echo "✅ Todos los clientes ya tienen UUID asignado.\n";
        exit(0);
    }
    
    echo "📝 Generando UUIDs para " . count($clientes) . " clientes...\n";
    
    $updateStmt = $db->prepare("UPDATE clientes SET uuid = ? WHERE id = ?");
    $generados = 0;
    
    foreach ($clientes as $cliente) {
        $uuid = generateUuid();
        $updateStmt->execute([$uuid, $cliente['id']]);
        $generados++;
        echo "  ✓ Cliente #{$cliente['id']} - {$cliente['nombre']}: $uuid\n";
    }
    
    echo "\n✅ $generados UUIDs generados exitosamente.\n";
    
} catch (Exception $e) {
    echo "❌ Error: " . $e->getMessage() . "\n";
    exit(1);
}
?>