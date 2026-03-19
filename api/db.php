<?php
/**
 * JC VENTAS API - Conexión a Base de Datos (PDO)
 */
require_once 'config.php';

class Database {
    private static $instance = null;
    private $connection;
    
    private function __construct() {
        try {
            // Conexión específica a MariaDB con puerto definido
            $dsn = "mysql:host=" . DB_HOST . ";port=" . DB_PORT . ";dbname=" . DB_NAME . ";charset=utf8mb4";
            $options = [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
            ];
            
            $this->connection = new PDO($dsn, DB_USER, DB_PASS, $options);
        } catch (PDOException $e) {
            if (DEBUG_MODE) {
                jsonResponse(false, null, 'Error de conexión a MariaDB: ' . $e->getMessage());
            } else {
                jsonResponse(false, null, 'Error de conexión a la base de datos');
            }
        }
    }
    
    public static function getInstance() {
        if (self::$instance === null) {
            self::$instance = new self();
        }
        return self::$instance;
    }
    
    public function getConnection() {
        return $this->connection;
    }
    
    // Método para comenzar una transacción
    public function beginTransaction() {
        return $this->connection->beginTransaction();
    }
    
    // Método para confirmar una transacción
    public function commit() {
        return $this->connection->commit();
    }
    
    // Método para revertir una transacción
    public function rollback() {
        return $this->connection->rollBack();
    }
    
    // Obtener el último ID insertado
    public function lastInsertId() {
        return $this->connection->lastInsertId();
    }
}
?>
