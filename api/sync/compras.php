<?php
/**
 * JC Ventas - API de Sincronización de Compras
 * Endpoint: /sync/compras.php
 *
 * POST: Sincronizar compras desde dispositivo local al servidor
 * GET: Descargar compras del servidor
 *
 * Ubicación: C:\wamp64\www\jcventas-api\sync\compras.php
 */

require_once '../config/database.php';

$database = new Database();
$db = $database->getConnection();

$method = $_SERVER['REQUEST_METHOD'];

switch($method) {
    case 'POST':
        // Sincronizar compras desde dispositivo local
        $data = json_decode(file_get_contents("php://input"), true);
        
        if (!isset($data['compras']) || !is_array($data['compras'])) {
            http_response_code(400);
            echo json_encode(["success" => false, "error" => "Se requiere array 'compras'"]);
            exit();
        }

        if (!isset($data['device_id'])) {
            http_response_code(400);
            echo json_encode(["success" => false, "error" => "Se requiere 'device_id'"]);
            exit();
        }

        $device_id = $data['device_id'];
        $compras = $data['compras'];
        $resultados = [];
        $comprasInsertadas = 0;

        try {
            foreach($compras as $compraData) {
                try {
                    $db->beginTransaction();

                    $local_id = $compraData['local_id'] ?? null;
                    $codigo = $compraData['codigo'] ?? '';
                    $proveedor_id = $compraData['proveedor_id'] ?? null;
                    $fecha = $compraData['fecha'] ?? date('Y-m-d');
                    $total = $compraData['total'] ?? 0;
                    $estado = $compraData['estado'] ?? 'Pendiente';
                    $notas = $compraData['notas'] ?? '';

                    // Validar datos requeridos
                    if (empty($codigo)) {
                        throw new Exception("Código de compra requerido");
                    }
                    if (empty($proveedor_id)) {
                        throw new Exception("Proveedor ID requerido");
                    }
                    if (!isset($compraData['detalles']) || !is_array($compraData['detalles'])) {
                        throw new Exception("Detalles de compra requeridos");
                    }

                    // Verificar si la compra ya existe por dispositivo e ID local
                    $checkStmt = $db->prepare(
                        "SELECT id FROM compras WHERE device_id = ? AND local_id = ? LIMIT 1"
                    );
                    $checkStmt->execute([$device_id, $local_id]);

                    if ($checkStmt->rowCount() > 0) {
                        $compraExistente = $checkStmt->fetch(PDO::FETCH_ASSOC);
                        $compraServerId = $compraExistente['id'];
                        $status = 'already_exists';

                        // Limpiar detalles anteriores
                        $db->prepare("DELETE FROM compra_detalles WHERE compra_id = ?")
                            ->execute([$compraServerId]);
                    } else {
                        // Insertar nueva compra
                        $insCompra = $db->prepare("
                            INSERT INTO compras
                            (codigo, proveedor_id, fecha, total, estado, notas, device_id, local_id)
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                        ");

                        $insCompra->execute([
                            $codigo,
                            $proveedor_id,
                            $fecha,
                            $total,
                            $estado,
                            $notas,
                            $device_id,
                            $local_id
                        ]);

                        $compraServerId = $db->lastInsertId();
                        $status = 'inserted';
                        $comprasInsertadas++;

                        if (empty($compraServerId) || $compraServerId == 0) {
                            throw new Exception("No se generó ID de compra válido");
                        }
                    }

                    // Insertar detalles de la compra
                    $insDetalle = $db->prepare("
                        INSERT INTO compra_detalles (compra_id, producto_id, cantidad, precio)
                        VALUES (?, ?, ?, ?)
                    ");

                    foreach($compraData['detalles'] as $det) {
                        if (!isset($det['producto_id'], $det['cantidad'], $det['precio'])) {
                            throw new Exception("Detalle incompleto: se requieren producto_id, cantidad, precio");
                        }

                        $insDetalle->execute([
                            $compraServerId,
                            $det['producto_id'],
                            $det['cantidad'],
                            $det['precio']
                        ]);
                    }

                    $db->commit();

                    $resultados[] = [
                        'local_id' => $local_id,
                        'server_id' => (int)$compraServerId,
                        'codigo' => $codigo,
                        'status' => $status
                    ];

                    echo "<!-- Compra $codigo procesada: $status -->\n";

                } catch(Exception $e) {
                    if ($db->inTransaction()) {
                        $db->rollBack();
                    }

                    $resultados[] = [
                        'local_id' => $compraData['local_id'] ?? null,
                        'error' => $e->getMessage(),
                        'status' => 'error'
                    ];

                    error_log("Error sincronizando compra: " . $e->getMessage());
                }
            }

            http_response_code(200);
            echo json_encode([
                "success" => true,
                "mensaje" => "Sincronización completada: $comprasInsertadas nuevas, " .
                             (count($resultados) - $comprasInsertadas) . " existentes",
                "resultados" => $resultados
            ]);

        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                "success" => false,
                "error" => "Error en sincronización: " . $e->getMessage(),
                "resultados" => $resultados
            ]);
        }
        break;

    case 'GET':
        // Descargar compras del servidor (para sincronización inversa)
        try {
            $device_id = $_GET['device_id'] ?? null;
            $desde = $_GET['desde'] ?? null;

            $query = "
                SELECT c.*, p.nombre as proveedor_nombre,
                       GROUP_CONCAT(
                           JSON_OBJECT(
                               'producto_id', cd.producto_id,
                               'cantidad', cd.cantidad,
                               'precio', cd.precio
                           )
                       ) as detalles_json
                FROM compras c
                LEFT JOIN proveedores p ON c.proveedor_id = p.id
                LEFT JOIN compra_detalles cd ON c.id = cd.compra_id
            ";

            $params = [];

            if (!empty($device_id)) {
                $query .= " WHERE c.device_id != ?";
                $params[] = $device_id;
            }

            if (!empty($desde)) {
                if (strpos($query, 'WHERE') === false) {
                    $query .= " WHERE c.created_at >= ?";
                } else {
                    $query .= " AND c.created_at >= ?";
                }
                $params[] = $desde;
            }

            $query .= " GROUP BY c.id ORDER BY c.created_at DESC LIMIT 100";

            $stmt = $db->prepare($query);
            $stmt->execute($params);
            $compras = $stmt->fetchAll(PDO::FETCH_ASSOC);

            $comprasFormateadas = [];
            foreach($compras as $compra) {
                $detalles = [];
                if (!empty($compra['detalles_json'])) {
                    $detallesJson = json_decode('[' . $compra['detalles_json'] . ']', true);
                    $detalles = $detallesJson ?? [];
                }

                $comprasFormateadas[] = [
                    'id' => $compra['id'],
                    'codigo' => $compra['codigo'],
                    'proveedor_id' => $compra['proveedor_id'],
                    'proveedor_nombre' => $compra['proveedor_nombre'],
                    'fecha' => $compra['fecha'],
                    'total' => $compra['total'],
                    'estado' => $compra['estado'],
                    'notas' => $compra['notas'],
                    'detalles' => $detalles
                ];
            }

            http_response_code(200);
            echo json_encode([
                "success" => true,
                "compras" => $comprasFormateadas,
                "total" => count($comprasFormateadas)
            ]);

        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode([
                "success" => false,
                "error" => $e->getMessage()
            ]);
        }
        break;

    default:
        http_response_code(405);
        echo json_encode(["error" => "Método no permitido"]);
}
?>
