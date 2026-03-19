<?php
/**
 * JC Ventas - API de Sincronización
 * Endpoint: POST /sync/ventas
 * Ubicación: C:\wamp64\www\jcventas-api\sync\ventas.php
 */

require_once '../config/database.php';

$database = new Database();
$db = $database->getConnection();

$method = $_SERVER['REQUEST_METHOD'];

switch($method) {
    case 'POST':
        // Recibir ventas del dispositivo móvil/Windows
        $data = json_decode(file_get_contents("php://input"), true);
        
        if (!isset($data['ventas']) || !isset($data['device_id'])) {
            http_response_code(400);
            echo json_encode(["error" => "Datos incompletos. Se requiere 'ventas' y 'device_id'"]);
            exit();
        }
        
        $device_id = $data['device_id'];
        $ventas = $data['ventas'];
        $resultados = [];
        
        try {
            $db->beginTransaction();
            
            foreach($ventas as $venta) {
                // Verificar si la venta ya existe (evitar duplicados)
                $checkStmt = $db->prepare("SELECT id FROM ventas WHERE device_id = ? AND local_id = ?");
                $checkStmt->execute([$device_id, $venta['id']]);
                
                if ($checkStmt->rowCount() > 0) {
                    // Actualizar venta existente
                    $ventaExistente = $checkStmt->fetch();
                    $ventaId = $ventaExistente['id'];
                    
                    $updateStmt = $db->prepare("
                        UPDATE ventas SET
                            fecha = ?,
                            empleado_id = ?,
                            gastos = ?,
                            salario = ?,
                            total_ventas = ?,
                            total_neto = ?,
                            notas = ?
                        WHERE id = ?
                    ");
                    $updateStmt->execute([
                        $venta['fecha'],
                        $venta['empleado_id'] ?? null,
                        $venta['gastos'] ?? 0,
                        $venta['salario'] ?? 0,
                        $venta['total_ventas'] ?? 0,
                        $venta['total_neto'] ?? 0,
                        $venta['notas'] ?? null,
                        $ventaId
                    ]);
                    
                    // Eliminar detalles antiguos y recrear
                    $deleteDetStmt = $db->prepare("DELETE FROM venta_detalles WHERE venta_id = ?");
                    $deleteDetStmt->execute([$ventaId]);
                } else {
                    // Insertar nueva venta
                    $insertStmt = $db->prepare("
                        INSERT INTO ventas (fecha, empleado_id, gastos, salario, total_ventas, total_neto, notas, device_id, local_id)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ");
                    $insertStmt->execute([
                        $venta['fecha'],
                        $venta['empleado_id'] ?? null,
                        $venta['gastos'] ?? 0,
                        $venta['salario'] ?? 0,
                        $venta['total_ventas'] ?? 0,
                        $venta['total_neto'] ?? 0,
                        $venta['notas'] ?? null,
                        $device_id,
                        $venta['id']
                    ]);
                    
                    $ventaId = $db->lastInsertId();
                }
                
                // Insertar detalles de la venta
                if (isset($venta['detalles']) && is_array($venta['detalles'])) {
                    $detalleStmt = $db->prepare("
                        INSERT INTO venta_detalles 
                        (venta_id, producto_id, stock_inicial, stock_final, cantidad_vendida, precio_venta, subtotal, device_id, local_venta_id)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ");
                    
                    foreach($venta['detalles'] as $detalle) {
                        $detalleStmt->execute([
                            $ventaId,
                            $detalle['producto_id'],
                            $detalle['stock_inicial'],
                            $detalle['stock_final'],
                            $detalle['cantidad_vendida'],
                            $detalle['precio_venta'],
                            $detalle['subtotal'],
                            $device_id,
                            $venta['id']
                        ]);
                    }
                }
                
                $resultados[] = [
                    'local_id' => $venta['id'],
                    'server_id' => $ventaId,
                    'status' => 'synced'
                ];
            }
            
            $db->commit();
            
            echo json_encode([
                "success" => true,
                "message" => count($ventas) . " ventas sincronizadas",
                "resultados" => $resultados
            ]);
            
        } catch(Exception $e) {
            $db->rollBack();
            http_response_code(500);
            echo json_encode(["error" => "Error al sincronizar: " . $e->getMessage()]);
        }
        break;
        
    case 'GET':
        // Obtener TODAS las ventas del servidor (sin filtrar por device_id)
        $desde_fecha = isset($_GET['desde']) ? $_GET['desde'] : date('Y-m-d', strtotime('-30 days'));
        
        try {
            // Obtener TODAS las ventas de todos los dispositivos
            $stmt = $db->prepare("
                SELECT v.*, e.nombre as empleado_nombre
                FROM ventas v
                LEFT JOIN empleados e ON v.empleado_id = e.id
                WHERE v.fecha >= ?
                ORDER BY v.fecha DESC
            ");
            $stmt->execute([$desde_fecha]);
            
            $ventas = $stmt->fetchAll();
            
            // Obtener detalles de cada venta
            foreach($ventas as &$venta) {
                $detStmt = $db->prepare("
                    SELECT vd.*, p.nombre as producto_nombre
                    FROM venta_detalles vd
                    LEFT JOIN productos p ON vd.producto_id = p.id
                    WHERE vd.venta_id = ?
                ");
                $detStmt->execute([$venta['id']]);
                $venta['detalles'] = $detStmt->fetchAll();
            }
            
            echo json_encode([
                "success" => true,
                "ventas" => $ventas,
                "total" => count($ventas)
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode(["error" => "Error al obtener ventas: " . $e->getMessage()]);
        }
        break;
        
    default:
        http_response_code(405);
        echo json_encode(["error" => "Método no permitido"]);
}
?>
