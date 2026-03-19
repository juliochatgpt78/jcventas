<?php
/**
 * JC Ventas - API de Sincronización de Empleados
 * Endpoint: /sync/empleados.php
 */

require_once '../config/database.php';

$database = new Database();
$db = $database->getConnection();

$method = $_SERVER['REQUEST_METHOD'];

switch($method) {
    case 'POST':
        $data = json_decode(file_get_contents("php://input"), true);
        
        if (!isset($data['empleados']) || !isset($data['device_id'])) {
            http_response_code(400);
            echo json_encode(["error" => "Datos incompletos"]);
            exit();
        }
        
        $device_id = $data['device_id'];
        $empleados = $data['empleados'];
        $resultados = [];
        
        try {
            $db->beginTransaction();
            
            foreach($empleados as $emp) {
                // Verificar por código
                $checkStmt = $db->prepare("SELECT id FROM empleados WHERE codigo = ?");
                $checkStmt->execute([$emp['codigo']]);
                
                if ($checkStmt->rowCount() > 0) {
                    // Actualizar
                    $existente = $checkStmt->fetch();
                    $empId = $existente['id'];
                    
                    $updateStmt = $db->prepare("
                        UPDATE empleados SET
                            imagen = ?,
                            nombre = ?,
                            telefono = ?,
                            direccion = ?,
                            ubicacion = ?,
                            cargo = ?,
                            activo = ?,
                            device_id = ?
                        WHERE id = ?
                    ");
                    $updateStmt->execute([
                        $emp['imagen'] ?? null,
                        $emp['nombre'],
                        $emp['telefono'] ?? null,
                        $emp['direccion'] ?? null,
                        $emp['ubicacion'] ?? null,
                        $emp['cargo'] ?? null,
                        $emp['activo'] ?? 1,
                        $device_id,
                        $empId
                    ]);
                } else {
                    // Insertar
                    $insertStmt = $db->prepare("
                        INSERT INTO empleados (codigo, imagen, nombre, telefono, direccion, ubicacion, cargo, activo, device_id)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ");
                    $insertStmt->execute([
                        $emp['codigo'],
                        $emp['imagen'] ?? null,
                        $emp['nombre'],
                        $emp['telefono'] ?? null,
                        $emp['direccion'] ?? null,
                        $emp['ubicacion'] ?? null,
                        $emp['cargo'] ?? null,
                        $emp['activo'] ?? 1,
                        $device_id
                    ]);
                    $empId = $db->lastInsertId();
                }
                
                $resultados[] = [
                    'local_id' => $emp['id'] ?? null,
                    'server_id' => $empId,
                    'codigo' => $emp['codigo'],
                    'status' => 'synced'
                ];
            }
            
            $db->commit();
            
            echo json_encode([
                "success" => true,
                "message" => count($empleados) . " empleados sincronizados",
                "resultados" => $resultados
            ]);
            
        } catch(Exception $e) {
            $db->rollBack();
            http_response_code(500);
            echo json_encode(["error" => "Error: " . $e->getMessage()]);
        }
        break;
        
    case 'GET':
        try {
            $stmt = $db->query("SELECT * FROM empleados ORDER BY nombre");
            $empleados = $stmt->fetchAll();
            
            echo json_encode([
                "success" => true,
                "empleados" => $empleados,
                "total" => count($empleados)
            ]);
            
        } catch(Exception $e) {
            http_response_code(500);
            echo json_encode(["error" => "Error: " . $e->getMessage()]);
        }
        break;
        
    default:
        http_response_code(405);
        echo json_encode(["error" => "Método no permitido"]);
}
?>
