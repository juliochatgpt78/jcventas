<?php
/**
 * JC VENTAS API - Sincronización de Productos (VERSIÓN SIMPLE)
 * Endpoint: /api/sync/productos.php
 * 
 * POST: Recibe productos del dispositivo y los guarda en el servidor
 * GET: Retorna productos para descargar al dispositivo
 */
require_once '../config.php';
require_once '../db.php';

$db = Database::getInstance();
$method = $_SERVER['REQUEST_METHOD'];
$input = getJsonInput();
$deviceId = getDeviceId();

try {
    switch ($method) {
        case 'POST':
            // Recibir productos del dispositivo
            if (!isset($input['productos']) || !is_array($input['productos'])) {
                jsonResponse(false, null, 'No se recibieron productos');
            }
            
            $productos = $input['productos'];
            $resultados = [];
            
            $db->beginTransaction();
            
            foreach ($productos as $prod) {
                $localId = $prod['local_id'] ?? null;
                $nombre = $prod['nombre'] ?? '';
                
                if (empty($nombre)) {
                    continue; // Saltar productos sin nombre
                }
                
                // Verificar si ya existe por nombre
                $checkStmt = $db->getConnection()->prepare(
                    "SELECT id FROM productos WHERE LOWER(nombre) = LOWER(?)"
                );
                $checkStmt->execute([$nombre]);
                $existente = $checkStmt->fetch();
                
                if ($existente) {
                    // Actualizar producto existente (sin device_id)
                    $prodId = $existente['id'];
                    $updateStmt = $db->getConnection()->prepare("UPDATE productos SET
                        imagen = ?,
                        um = ?,
                        precio_compra = ?,
                        precio_venta = ?,
                        stock = ?
                    WHERE id = ?");
                    $updateStmt->execute([
                        $prod['imagen'] ?? null,
                        $prod['um'] ?? 'UND',
                        $prod['precio_compra'] ?? 0,
                        $prod['precio_venta'] ?? 0,
                        $prod['stock'] ?? 0,
                        $prodId
                    ]);
                    $status = 'updated';
                } else {
                    // Insertar nuevo producto (sin device_id ni uuid)
                    $insertStmt = $db->getConnection()->prepare("INSERT INTO productos 
                        (imagen, nombre, um, precio_compra, precio_venta, stock)
                        VALUES (?, ?, ?, ?, ?, ?)");
                    $insertStmt->execute([
                        $prod['imagen'] ?? null,
                        $nombre,
                        $prod['um'] ?? 'UND',
                        $prod['precio_compra'] ?? 0,
                        $prod['precio_venta'] ?? 0,
                        $prod['stock'] ?? 0
                    ]);
                    $prodId = $db->lastInsertId();
                    $status = 'inserted';
                }
                
                $resultados[] = [
                    'local_id' => $localId,
                    'server_id' => $prodId,
                    'nombre' => $nombre,
                    'status' => $status
                ];
            }
            
            $db->commit();
            
            jsonResponse(true, [
                'resultados' => $resultados,
                'total' => count($productos)
            ], count($productos) . ' productos sincronizados');
            break;
            
        case 'GET':
            // Enviar productos al dispositivo
            $stmt = $db->getConnection()->prepare("SELECT 
                id, imagen, nombre, um, precio_compra, precio_venta, stock
                FROM productos 
                ORDER BY nombre ASC");
            $stmt->execute();
            $productos = $stmt->fetchAll();
            
            jsonResponse(true, [
                'productos' => $productos,
                'total' => count($productos)
            ], 'Lista de productos');
            break;
            
        default:
            jsonResponse(false, null, 'Método no permitido');
    }
} catch (Exception $e) {
    if (isset($db)) {
        $db->rollback();
    }
    if (DEBUG_MODE) {
        jsonResponse(false, null, 'Error: ' . $e->getMessage());
    } else {
        jsonResponse(false, null, 'Error interno del servidor');
    }
}
?>