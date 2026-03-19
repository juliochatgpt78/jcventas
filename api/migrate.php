<?php
/**
 * JC VENTAS - Script de migración rápida
 * Ejecutar: http://localhost/jcventas/api/migrate.php
 */
require_once 'config.php';
require_once 'db.php';

try {
    $db = Database::getInstance();
    
    // Verificar si existe la columna device_id
    $stmt = $db->getConnection()->prepare("
        SELECT COUNT(*) as count 
        FROM information_schema.COLUMNS 
        WHERE TABLE_SCHEMA = 'jcventas' 
        AND TABLE_NAME = 'productos' 
        AND COLUMN_NAME = 'device_id'
    ");
    $stmt->execute();
    $result = $stmt->fetch();
    
    if ($result['count'] == 0) {
        // Agregar columna device_id
        $db->getConnection()->exec("ALTER TABLE productos ADD COLUMN device_id VARCHAR(50)");
        echo "✅ Columna 'device_id' agregada a productos<br>";
    } else {
        echo "ℹ️ Columna 'device_id' ya existe<br>";
    }
    
    // Verificar si existe la columna uuid
    $stmt2 = $db->getConnection()->prepare("
        SELECT COUNT(*) as count 
        FROM information_schema.COLUMNS 
        WHERE TABLE_SCHEMA = 'jcventas' 
        AND TABLE_NAME = 'productos' 
        AND COLUMN_NAME = 'uuid'
    ");
    $stmt2->execute();
    $result2 = $stmt2->fetch();
    
    if ($result2['count'] == 0) {
        // Agregar columna uuid
        $db->getConnection()->exec("ALTER TABLE productos ADD COLUMN uuid VARCHAR(36) UNIQUE");
        echo "✅ Columna 'uuid' agregada a productos<br>";
    } else {
        echo "ℹ️ Columna 'uuid' ya existe<br>";
    }
    
    echo "<br>🎉 Migración completada. La sincronización debería funcionar ahora.";
    
} catch (Exception $e) {
    echo "❌ Error: " . $e->getMessage();
}
?>