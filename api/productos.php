<?php
/**
 * JC VENTAS API - Endpoint para Productos
 * Métodos: GET, POST, PUT, DELETE
 */
require_once 'db.php';

$db = Database::getInstance();
$method = $_SERVER['REQUEST_METHOD'];
$input = getJsonInput();
$deviceId = getDeviceId();

try {
    switch ($method) {
        case 'GET':
            $id = $_GET['id'] ?? null;
            $stockBajo = isset($_GET['stock_bajo']);
            
            if ($id) {
                $stmt = $db->getConnection()->prepare("SELECT * FROM productos WHERE id = ?");
                $stmt->execute([$id]);
                $producto = $stmt->fetch();
                
                if ($producto) {
                    jsonResponse(true, $producto, 'Producto encontrado');
                } else {
                    jsonResponse(false, null, 'Producto no encontrado');
                }
            } else {
                $sql = "SELECT * FROM productos WHERE 1=1";
                $params = [];
                
                if ($stockBajo) {
                    $sql .= " AND stock <= 10";
                }
                
                $sql .= " ORDER BY nombre ASC";
                
                $stmt = $db->getConnection()->prepare($sql);
                $stmt->execute($params);
                $productos = $stmt->fetchAll();
                
                jsonResponse(true, [
                    'productos' => $productos,
                    'total' => count($productos)
                ], 'Lista de productos');
            }
            break;
            
        case 'POST':
            if (empty($input['nombre'])) {
                jsonResponse(false, null, 'Nombre del producto es requerido');
            }
            
            $uuid = $input['uuid'] ?? generateUUID();
            
            $sql = "INSERT INTO productos (nombre, imagen, um, precio_compra, precio_venta, stock, device_id, uuid) 
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute([
                $input['nombre'],
                $input['imagen'] ?? null,
                $input['um'] ?? 'UND',
                $input['precio_compra'] ?? 0,
                $input['precio_venta'] ?? 0,
                $input['stock'] ?? 0,
                $deviceId,
                $uuid
            ]);
            
            $newId = $db->lastInsertId();
            
            jsonResponse(true, [
                'id' => $newId,
                'uuid' => $uuid
            ], 'Producto creado exitosamente');
            break;
            
        case 'PUT':
            $id = $input['id'] ?? $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de producto requerido');
            }
            
            $fields = [];
            $params = [];
            
            $allowedFields = ['nombre', 'imagen', 'um', 'precio_compra', 'precio_venta', 'stock'];
            
            foreach ($allowedFields as $field) {
                if (isset($input[$field])) {
                    $fields[] = "$field = ?";
                    $params[] = $input[$field];
                }
            }
            
            if (empty($fields)) {
                jsonResponse(false, null, 'No hay campos para actualizar');
            }
            
            $params[] = $id;
            $sql = "UPDATE productos SET " . implode(', ', $fields) . " WHERE id = ?";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute($params);
            
            jsonResponse(true, ['id' => $id], 'Producto actualizado exitosamente');
            break;
            
        case 'DELETE':
            $id = $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de producto requerido');
            }
            
            $stmt = $db->getConnection()->prepare("DELETE FROM productos WHERE id = ?");
            $stmt->execute([$id]);
            
            jsonResponse(true, ['id' => $id], 'Producto eliminado exitosamente');
            break;
            
        default:
            jsonResponse(false, null, 'Método no soportado');
    }
} catch (Exception $e) {
    if (DEBUG_MODE) {
        jsonResponse(false, null, 'Error: ' . $e->getMessage());
    } else {
        jsonResponse(false, null, 'Error interno del servidor');
    }
}
?>