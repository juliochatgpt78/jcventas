<?php
/**
 * JC VENTAS API - Endpoint para Proveedores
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
            
            if ($id) {
                $stmt = $db->getConnection()->prepare("SELECT * FROM proveedores WHERE id = ?");
                $stmt->execute([$id]);
                $proveedor = $stmt->fetch();
                
                if ($proveedor) {
                    jsonResponse(true, $proveedor, 'Proveedor encontrado');
                } else {
                    jsonResponse(false, null, 'Proveedor no encontrado');
                }
            } else {
                $stmt = $db->getConnection()->prepare("SELECT * FROM proveedores ORDER BY nombre ASC");
                $stmt->execute();
                $proveedores = $stmt->fetchAll();
                
                jsonResponse(true, [
                    'proveedores' => $proveedores,
                    'total' => count($proveedores)
                ], 'Lista de proveedores');
            }
            break;
            
        case 'POST':
            if (empty($input['nombre'])) {
                jsonResponse(false, null, 'Nombre del proveedor es requerido');
            }
            
            $uuid = $input['uuid'] ?? generateUUID();
            
            $sql = "INSERT INTO proveedores (nombre, contacto, telefono, email, direccion, productos, estado, device_id, uuid) 
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute([
                $input['nombre'],
                $input['contacto'] ?? null,
                $input['telefono'] ?? null,
                $input['email'] ?? null,
                $input['direccion'] ?? null,
                $input['productos'] ?? null,
                $input['estado'] ?? 'Activo',
                $deviceId,
                $uuid
            ]);
            
            $newId = $db->lastInsertId();
            
            jsonResponse(true, [
                'id' => $newId,
                'uuid' => $uuid
            ], 'Proveedor creado exitosamente');
            break;
            
        case 'PUT':
            $id = $input['id'] ?? $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de proveedor requerido');
            }
            
            $fields = [];
            $params = [];
            
            $allowedFields = ['nombre', 'contacto', 'telefono', 'email', 'direccion', 'productos', 'estado'];
            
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
            $sql = "UPDATE proveedores SET " . implode(', ', $fields) . " WHERE id = ?";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute($params);
            
            jsonResponse(true, ['id' => $id], 'Proveedor actualizado exitosamente');
            break;
            
        case 'DELETE':
            $id = $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de proveedor requerido');
            }
            
            $stmt = $db->getConnection()->prepare("UPDATE proveedores SET estado = 'Inactivo' WHERE id = ?");
            $stmt->execute([$id]);
            
            jsonResponse(true, ['id' => $id], 'Proveedor desactivado exitosamente');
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