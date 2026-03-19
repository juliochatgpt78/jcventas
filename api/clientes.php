<?php
/**
 * JC VENTAS API - Endpoint para Clientes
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
            $estado = $_GET['estado'] ?? 'Activo';
            
            if ($id) {
                $stmt = $db->getConnection()->prepare("SELECT * FROM clientes WHERE id = ?");
                $stmt->execute([$id]);
                $cliente = $stmt->fetch();
                
                if ($cliente) {
                    jsonResponse(true, $cliente, 'Cliente encontrado');
                } else {
                    jsonResponse(false, null, 'Cliente no encontrado');
                }
            } else {
                $sql = "SELECT * FROM clientes WHERE estado = ? ORDER BY nombre ASC";
                $stmt = $db->getConnection()->prepare($sql);
                $stmt->execute([$estado]);
                $clientes = $stmt->fetchAll();
                
                jsonResponse(true, [
                    'clientes' => $clientes,
                    'total' => count($clientes)
                ], 'Lista de clientes');
            }
            break;
            
        case 'POST':
            if (empty($input['nombre'])) {
                jsonResponse(false, null, 'Nombre del cliente es requerido');
            }
            
            $uuid = $input['uuid'] ?? generateUUID();
            
            $sql = "INSERT INTO clientes (uuid, nombre, telefono, email, direccion, documento, tipo_documento, estado, device_id) 
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute([
                $uuid,
                $input['nombre'],
                $input['telefono'] ?? null,
                $input['email'] ?? null,
                $input['direccion'] ?? null,
                $input['documento'] ?? null,
                $input['tipo_documento'] ?? null,
                $input['estado'] ?? 'Activo',
                $deviceId
            ]);
            
            $newId = $db->lastInsertId();
            
            jsonResponse(true, [
                'id' => $newId,
                'uuid' => $uuid
            ], 'Cliente creado exitosamente');
            break;
            
        case 'PUT':
            $id = $input['id'] ?? $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de cliente requerido');
            }
            
            $fields = [];
            $params = [];
            
            $allowedFields = ['nombre', 'telefono', 'email', 'direccion', 'documento', 'tipo_documento', 'estado'];
            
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
            $sql = "UPDATE clientes SET " . implode(', ', $fields) . " WHERE id = ?";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute($params);
            
            jsonResponse(true, ['id' => $id], 'Cliente actualizado exitosamente');
            break;
            
        case 'DELETE':
            $id = $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de cliente requerido');
            }
            
            // Desactivar cliente en lugar de eliminar
            $stmt = $db->getConnection()->prepare("UPDATE clientes SET estado = 'Inactivo' WHERE id = ?");
            $stmt->execute([$id]);
            
            jsonResponse(true, ['id' => $id], 'Cliente desactivado exitosamente');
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