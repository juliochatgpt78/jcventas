<?php
/**
 * JC VENTAS API - Endpoint para Ventas
 * Métodos: GET, POST
 * Incluye gestión de ventas y sus detalles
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
            $empleadoId = $_GET['empleado_id'] ?? null;
            $fechaDesde = $_GET['fecha_desde'] ?? null;
            $fechaHasta = $_GET['fecha_hasta'] ?? null;
            
            if ($id) {
                // Obtener venta con detalles
                $stmt = $db->getConnection()->prepare(
                    "SELECT v.*, e.nombre as empleado_nombre 
                     FROM ventas v 
                     LEFT JOIN empleados e ON v.empleado_id = e.id 
                     WHERE v.id = ?"
                );
                $stmt->execute([$id]);
                $venta = $stmt->fetch();
                
                if ($venta) {
                    // Obtener detalles de la venta
                    $stmtDet = $db->getConnection()->prepare(
                        "SELECT vd.*, p.nombre as producto_nombre 
                         FROM venta_detalles vd 
                         JOIN productos p ON vd.producto_id = p.id 
                         WHERE vd.venta_id = ?"
                    );
                    $stmtDet->execute([$id]);
                    $venta['detalles'] = $stmtDet->fetchAll();
                    
                    jsonResponse(true, $venta, 'Venta encontrada');
                } else {
                    jsonResponse(false, null, 'Venta no encontrada');
                }
            } else {
                // Listar ventas con filtros
                $sql = "SELECT v.*, e.nombre as empleado_nombre 
                        FROM ventas v 
                        LEFT JOIN empleados e ON v.empleado_id = e.id 
                        WHERE 1=1";
                $params = [];
                
                if ($empleadoId) {
                    $sql .= " AND v.empleado_id = ?";
                    $params[] = $empleadoId;
                }
                
                if ($fechaDesde && $fechaHasta) {
                    $sql .= " AND DATE(v.fecha) BETWEEN ? AND ?";
                    $params[] = $fechaDesde;
                    $params[] = $fechaHasta;
                }
                
                $sql .= " ORDER BY v.fecha DESC";
                
                $stmt = $db->getConnection()->prepare($sql);
                $stmt->execute($params);
                $ventas = $stmt->fetchAll();
                
                jsonResponse(true, [
                    'ventas' => $ventas,
                    'total' => count($ventas)
                ], 'Lista de ventas');
            }
            break;
            
        case 'POST':
            // Crear nueva venta con detalles
            if (empty($input['fecha']) || empty($input['detalles'])) {
                jsonResponse(false, null, 'Fecha y detalles son requeridos');
            }
            
            $db->beginTransaction();
            
            try {
                // Insertar venta principal
                $uuid = $input['uuid'] ?? generateUUID();
                
                $sqlVenta = "INSERT INTO ventas 
                            (fecha, empleado_id, gastos, salario, total_ventas, total_neto, notas, device_id, uuid) 
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)";
                
                $stmtVenta = $db->getConnection()->prepare($sqlVenta);
                $stmtVenta->execute([
                    $input['fecha'],
                    $input['empleado_id'] ?? null,
                    $input['gastos'] ?? 0,
                    $input['salario'] ?? 0,
                    $input['total_ventas'] ?? 0,
                    $input['total_neto'] ?? 0,
                    $input['notas'] ?? null,
                    $deviceId,
                    $uuid
                ]);
                
                $ventaId = $db->lastInsertId();
                
                // Insertar detalles de la venta
                $sqlDetalle = "INSERT INTO venta_detalles 
                              (venta_id, producto_id, stock_inicial, stock_final, cantidad_vendida, precio_venta, subtotal) 
                              VALUES (?, ?, ?, ?, ?, ?, ?)";
                
                $stmtDetalle = $db->getConnection()->prepare($sqlDetalle);
                
                foreach ($input['detalles'] as $detalle) {
                    $stmtDetalle->execute([
                        $ventaId,
                        $detalle['producto_id'],
                        $detalle['stock_inicial'],
                        $detalle['stock_final'],
                        $detalle['cantidad_vendida'],
                        $detalle['precio_venta'],
                        $detalle['subtotal']
                    ]);
                    
                    // Actualizar stock del producto
                    $db->getConnection()->prepare(
                        "UPDATE productos SET stock = ? WHERE id = ?"
                    )->execute([$detalle['stock_final'], $detalle['producto_id']]);
                }
                
                $db->commit();
                
                jsonResponse(true, [
                    'id' => $ventaId,
                    'uuid' => $uuid
                ], 'Venta creada exitosamente');
                
            } catch (Exception $e) {
                $db->rollback();
                throw $e;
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