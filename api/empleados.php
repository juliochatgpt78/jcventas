<?php
/**
 * JC VENTAS API - Endpoint para Empleados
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
            // Listar empleados o obtener uno específico
            $id = $_GET['id'] ?? null;
            $activo = $_GET['activo'] ?? null;
            
            if ($id) {
                // Obtener empleado específico
                $stmt = $db->getConnection()->prepare("SELECT * FROM empleados WHERE id = ?");
                $stmt->execute([$id]);
                $empleado = $stmt->fetch();
                
                if ($empleado) {
                    jsonResponse(true, $empleado, 'Empleado encontrado');
                } else {
                    jsonResponse(false, null, 'Empleado no encontrado');
                }
            } else {
                // Listar todos los empleados
                $sql = "SELECT * FROM empleados WHERE 1=1";
                $params = [];
                
                if ($activo !== null) {
                    $sql .= " AND activo = ?";
                    $params[] = $activo;
                }
                
                $sql .= " ORDER BY nombre ASC";
                
                $stmt = $db->getConnection()->prepare($sql);
                $stmt->execute($params);
                $empleados = $stmt->fetchAll();
                
                jsonResponse(true, [
                    'empleados' => $empleados,
                    'total' => count($empleados)
                ], 'Lista de empleados');
            }
            break;
            
        case 'POST':
            // Crear nuevo empleado
            if (empty($input['nombre']) || empty($input['codigo'])) {
                jsonResponse(false, null, 'Nombre y código son requeridos');
            }
            
            // Generar UUID si no existe
            $uuid = $input['uuid'] ?? generateUUID();
            
            $sql = "INSERT INTO empleados (codigo, nombre, imagen, telefono, direccion, ubicacion, cargo, activo, device_id, uuid) 
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute([
                $input['codigo'],
                $input['nombre'],
                $input['imagen'] ?? null,
                $input['telefono'] ?? null,
                $input['direccion'] ?? null,
                $input['ubicacion'] ?? null,
                $input['cargo'] ?? null,
                $input['activo'] ?? 1,
                $deviceId,
                $uuid
            ]);
            
            $newId = $db->lastInsertId();
            
            // Registrar sincronización
            $db->getConnection()->prepare(
                "INSERT INTO sync_referencias (tabla, local_id, server_id, device_id) VALUES (?, ?, ?, ?)"
            )->execute(['empleados', $input['local_id'] ?? $newId, $newId, $deviceId]);
            
            jsonResponse(true, [
                'id' => $newId,
                'uuid' => $uuid,
                'codigo' => $input['codigo']
            ], 'Empleado creado exitosamente');
            break;
            
        case 'PUT':
            // Actualizar empleado
            $id = $input['id'] ?? $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de empleado requerido');
            }
            
            $fields = [];
            $params = [];
            
            $allowedFields = ['codigo', 'nombre', 'imagen', 'telefono', 'direccion', 'ubicacion', 'cargo', 'activo'];
            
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
            $sql = "UPDATE empleados SET " . implode(', ', $fields) . " WHERE id = ?";
            
            $stmt = $db->getConnection()->prepare($sql);
            $stmt->execute($params);
            
            if ($stmt->rowCount() > 0) {
                jsonResponse(true, ['id' => $id], 'Empleado actualizado exitosamente');
            } else {
                jsonResponse(false, null, 'No se pudo actualizar el empleado');
            }
            break;
            
        case 'DELETE':
            // Eliminar (desactivar) empleado
            $id = $_GET['id'] ?? null;
            
            if (!$id) {
                jsonResponse(false, null, 'ID de empleado requerido');
            }
            
            // En lugar de eliminar, desactivamos
            $stmt = $db->getConnection()->prepare("UPDATE empleados SET activo = 0 WHERE id = ?");
            $stmt->execute([$id]);
            
            if ($stmt->rowCount() > 0) {
                jsonResponse(true, ['id' => $id], 'Empleado desactivado exitosamente');
            } else {
                jsonResponse(false, null, 'No se pudo desactivar el empleado');
            }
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