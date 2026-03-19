<?php
/**
 * JC VENTAS - Diagnóstico de Base de Datos
 * Verifica a qué servidor se está conectando (MySQL vs MariaDB)
 * Ejecutar: http://192.168.40.10/jcventas/api/diagnostico_db.php
 */
header('Content-Type: text/html; charset=utf-8');

echo "<h1>🔍 Diagnóstico de Base de Datos</h1>";
echo "<pre>";

// Configuración de MariaDB (puerto por defecto 3306)
$host = 'localhost';
$port = 3306; // Puerto estándar de MariaDB en WAMP
$dbname = 'jcventas';
$user = 'root';
$pass = '';

echo "Conectando a: $host:$port (MariaDB)...\n\n";

try {
    // Conexión específica con puerto
    $dsn = "mysql:host=$host;port=$port;dbname=$dbname;charset=utf8mb4";
    $pdo = new PDO($dsn, $user, $pass);
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    
    // Verificar versión del servidor
    $stmt = $pdo->query("SELECT VERSION() as version");
    $version = $stmt->fetch()['version'];
    
    echo "✅ Conexión exitosa\n";
    echo "📋 Versión del servidor: $version\n\n";
    
    // Detectar si es MariaDB o MySQL
    if (stripos($version, 'MariaDB') !== false) {
        echo "✅ Servidor detectado: MARIADB ✓\n";
    } elseif (stripos($version, 'MySQL') !== false) {
        echo "⚠️ Servidor detectado: MYSQL (se recomienda usar MariaDB)\n";
    } else {
        echo "ℹ️ Servidor: $version\n";
    }
    
    // Verificar base de datos actual
    $stmt = $pdo->query("SELECT DATABASE() as db");
    $dbActual = $stmt->fetch()['db'];
    echo "📊 Base de datos actual: $dbActual\n\n";
    
    // Listar tablas
    echo "📋 Tablas en la base de datos '$dbname':\n";
    $stmt = $pdo->query("SHOW TABLES");
    $tablas = $stmt->fetchAll(PDO::FETCH_COLUMN);
    foreach ($tablas as $tabla) {
        echo "   - $tabla\n";
    }
    
    echo "\n📋 Productos en la tabla:\n";
    $stmt = $pdo->query("SELECT id, nombre, stock FROM productos ORDER BY id DESC LIMIT 5");
    $productos = $stmt->fetchAll();
    foreach ($productos as $p) {
        echo "   - ID:{$p['id']} \"{$p['nombre']}\" Stock:{$p['stock']}\n";
    }
    
    echo "\n✅ Todo está configurado correctamente para MariaDB";
    
} catch (PDOException $e) {
    echo "❌ Error de conexión: " . $e->getMessage() . "\n";
    echo "\n💡 Posibles soluciones:\n";
    echo "   1. Verifica que MariaDB esté iniciado en WAMP\n";
    echo "   2. Verifica el puerto en el archivo my.ini de MariaDB\n";
    echo "   3. Prueba con puerto 3307 si MariaDB usa ese puerto\n";
}

echo "</pre>";
?>