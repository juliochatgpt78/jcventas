<?php
/**
 * JC VENTAS - Script de migración FORZADA
 * Fuerza la creación de columnas faltantes
 * Ejecutar: http://192.168.40.10/jcventas/api/migrate_force.php
 */
header('Content-Type: text/html; charset=utf-8');

try {
    // Conexión directa a la base de datos
    $pdo = new PDO(
        "mysql:host=localhost;dbname=jcventas;charset=utf8mb4",
        "root",
        ""
    );
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    
    echo "<h2>🔧 Migración de Base de Datos</h2>";
    echo "<pre>";
    
    // Ver columnas actuales de productos
    echo "📋 Columnas actuales en tabla 'productos':\n";
    $cols = $pdo->query("SHOW COLUMNS FROM productos")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($cols as $col) {
        echo "   - $col\n";
    }
    echo "\n";
    
    // Agregar device_id si no existe
    if (!in_array('device_id', $cols)) {
        echo "➂️ Agregando columna 'device_id'...\n";
        $pdo->exec("ALTER TABLE productos ADD COLUMN device_id VARCHAR(50) AFTER updated_at");
        echo "✅ Columna 'device_id' agregada\n\n";
    } else {
        echo "ℹ️ Columna 'device_id' ya existe\n\n";
    }
    
    // Agregar uuid si no existe
    if (!in_array('uuid', $cols)) {
        echo "➂️ Agregando columna 'uuid'...\n";
        $pdo->exec("ALTER TABLE productos ADD COLUMN uuid VARCHAR(36) AFTER device_id");
        echo "✅ Columna 'uuid' agregada\n\n";
    } else {
        echo "ℹ️ Columna 'uuid' ya existe\n\n";
    }
    
    // Verificar columnas después de la migración
    echo "📋 Columnas después de la migración:\n";
    $colsAfter = $pdo->query("SHOW COLUMNS FROM productos")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($colsAfter as $col) {
        echo "   - $col\n";
    }
    
    echo "\n🎉 ¡Migración completada exitosamente!\n";
    echo "\n👉 Ahora prueba la sincronización nuevamente:\n";
    echo "   Invoke-RestMethod -Uri \"http://192.168.40.10/jcventas/api/sync/productos.php\" ...\n";
    echo "</pre>";
    
} catch (Exception $e) {
    echo "<h2>❌ Error</h2>";
    echo "<pre>" . $e->getMessage() . "</pre>";
    
    // Si la base de datos no existe, mostrar instrucciones
    if (strpos($e->getMessage(), 'Unknown database') !== false) {
        echo "<p>⚠️ La base de datos 'jcventas' no existe.</p>";
        echo "<p>Por favor ejecuta el script database.sql en phpMyAdmin primero.</p>";
    }
}
?>