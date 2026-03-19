<?php
/**
 * JC VENTAS API - Endpoint para Compras
 * Métodos: GET, POST
 * Incluye gestión de compras y sus detalles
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
            $proveedorId = $_GET['proveedor_id'] ?? null;
            $estado = $_GET['estado'] ?? null;
            
            if ($id) {
                // Obtener compra con detalles
                $stmt = $db->getConnection()->prepare(
                    "SELECT c.*, p.nombre as proveedor_nombre 
                     FROM compras c 
                     LEFT JOIN proveedores p ON c.proveedor_id = p.id 
                     WHERE c.id = ?"
                );
                $stmt->execute([$id]);
                $compra = $stmt->fetch();
                
                if ($compra) {
                    // Obtener detalles de la compra
                    $stmtDet = $db->getConnection()->prepare(
                        "SELECT cd.*, p.nombre as producto_nombre 
                         FROM compra_detalles cd 
                         JOIN productos p ON cd.producto_id = p.id 
                         WHERE cd.compra_id = ?"
                    );
                    $stmtDet->execute([$id]);
                    $compra['detalles'] = $stmtDet->fetchAll();
                    
                    jsonResponse(true, $compra, 'Compra encontrada');
                } else {
                    jsonResponse(false, null, 'Compra no encontrada');
                }
            } else {
                // Listar compras con filtros
                $sql = "SELECT c.*, p.nombre as proveedor_nombre 
                        FROM compras c 
                        LEFT JOIN proveedores p ON c.proveedor_id = p.id 
                        WHERE 1=1";
                $params = [];
                
                if ($proveedorId) {
                    $sql .= " AND c.proveedor_id = ?";
                    $params[] = $proveedorId;
                }
                
                if ($estado) {
                    $sql .= " AND c.estado = ?";
                    $params[] = $estado;
                }
                
                $sql .= " ORDER BY c.fecha DESC";
                
                $stmt = $db->getConnection()->prepare($sql);
                $stmt->execute($params);
                $compras = $stmt->fetchAll();
                
                jsonResponse(true, [
                    'compras' => $compras,
                    'total' => count($compras)
                ], 'Lista de compras');
            }
            break;
            
        case 'POST':
            // Crear nueva compra con detalles
            if (empty($input['codigo']) || empty($input['fecha']) || empty($input['detalles'])) {
                jsonResponse(false, null, 'Código, fecha y detalles son requeridos');
            }
            
            $db->beginTransaction();
            
            try {
                // Insertar compra principal
                $uuid = $input['uuid'] ?? generateUUID();
                
                $sqlCompra = "INSERT INTO compras 
                             (codigo, proveedor_id, fecha, total, estado, notas, device_id, uuid) 
                             VALUES (?, ?, ?, ?, ?, ?, ?, ?)";
                
                $stmtCompra = $db->getConnection()->prepare($sqlCompra);
                $stmtCompra->execute([
                    $input['codigo'],
                    $input['proveedor_id'] ?? null,
                    $input['fecha'],
                    $input['total'] ?? 0,
                    $input['estado'] ?? 'Pendiente',
                    $input['notas'] ?? null,
                    $deviceId,
                    $uuid
                ]);
                
                $compraId = $db->lastInsertId();
                
                // Insertar detalles de la compra
                $sqlDetalle = "INSERT INTO compra_detalles 
                              (compra_id, producto_id, cantidad, precio, subtotal) 
                              VALUES (?, ?, ?, ?, ?)";
                
                $stmtDetalle = $db->getConnection()->prepare($sqlDetalle);
                
                foreach ($input['detalles'] as $detalle) {
                    $stmtDetalle->execute([
                        $compraId,
                        $detalle['producto_id'],
                        $detalle['cantidad'],
                        $detalle['precio'],
                        $detalle['subtotal']
                    ]);
                    
                    // Incrementar stock del producto
                    $db->getConnection()->prepare(
                        "UPDATE productos SET stock = stock + ? WHERE id = ?"
                    )->execute([$detalle['cantidad'], $detalle['producto_id']]);
                }
                
                $db->commit();
                
                jsonResponse(true, [
                    'id' => $compraId,
                    'uuid' => $uuid
                ], 'Compra creada exitosamente');
                
            } catch (Exception $e) {
                $db->rollback();
                throw $e;
            }
            break;
            
        case 'PUT':
            // Actualizar estado de compra
            $id = $input['id'] ?? $_GET['id'] ?? null;
            
            if (!$id || !isset($input['estado'])) {
                jsonResponse(false, null, 'ID y estado son requeridos');
            }
            
            $stmt = $db->getConnection()->prepare("UPDATE compras SET estado = ? WHERE id = ?");
            $stmt->execute([$input['estado'], $id]);
            
            jsonResponse(true, ['id' => $id], 'Compra actualizada exitosamente');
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