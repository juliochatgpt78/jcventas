<?php
/**
 * JC Ventas - API de Sincronización de Clientes
 * Endpoint: /sync/clientes.php
 */

require_once '../config/database.php';

$database = new Database();
$db = $database->getConnection();

$method = $_SERVER['REQUEST_METHOD'];

switch($method) {
    case 'POST':
        $data = json_decode(file_get_contents("php://input"), true);
        
        if (!isset($data['clientes']) || !isset($data['device_id'])) {
            http_response_code(400);
            echo json_encode(["error" => "Datos incompletos"]);
            exit();
        }
        
        $device_id = $data['device_id'];
        $clientes = $data['clientes'];
        $resultados = [];
        
        try {
            $db->beginTransaction();
            
            foreach($clientes as $cli) {
                // Verificar por UUID primero si existe
                if (!empty($cli['uuid'])) {
                    $checkStmt = $db->prepare("SELECT id FROM clientes WHERE uuid = ?");
                    $checkStmt->execute([$cli['uuid']]);
                    
                    if ($checkStmt->rowCount() > 0) {
                        $existente = $checkStmt->fetch();
                        $cliId = $existente['id'];
                        
                        $updateStmt = $db->prepare("
                            UPDATE clientes SET
                                nombre = ?,
                                telefono = ?,
                                email = ?,
                                direccion = ?,
                                documento = ?,
                                tipo_documento = ?,
                                estado = ?,
                                device_id = ?
                            WHERE id = ?
                        ");
                        $updateStmt->execute([
                            $cli['nombre'],
                            $cli['telefono'] ?? null,
                            $cli['email'] ?? null,
                            $cli['direccion'] ?? null,
                            $cli['documento'] ?? null,
                            $cli['tipo_documento'] ?? null,
                            $cli['estado'] ?? 'Activo',
                            $device_id,
                            $cliId
                        ]);
                        
                        $resultados[] = [
                            'local_id' => $cli['id'] ?? null,
                            'server_id' => $cliId,
                            'uuid' => $cli['uuid'],
                            'nombre' => $cli['nombre'],
                            'status' => 'updated'
                        ];
                        continue;
                    }
                }
                
                // Verificar por documento si existe (fallback para clientes sin UUID)
                if (!empty($cli['documento'])) {
                    $checkStmt = $db->prepare("SELECT id FROM clientes WHERE documento = ?");
                    $checkStmt->execute([$cli['documento']]);
                    
                    if ($checkStmt->rowCount() > 0) {
                        $existente = $checkStmt->fetch();
                        $cliId = $existente['id'];
                        
                        // Actualizar UUID si no tenía
                        $updateStmt = $db->prepare("
                            UPDATE clientes SET
                                nombre = ?,
                                telefono = ?,
                                email = ?,
                                direccion = ?,
                                tipo_documento = ?,
                                estado = ?,
                                device_id = ?,
                                uuid = COALESCE(uuid, ?)
                            WHERE id = ?
                        ");
                        $updateStmt->execute([
                            $cli['nombre'],
                            $cli['telefono'] ?? null,
                            $cli['email'] ?? null,
                            $cli['direccion'] ?? null,
                            $cli['tipo_documento'] ?? null,
                            $cli['estado'] ?? 'Activo',
                            $device_id,
                            $cli['uuid'] ?? null,
                            $cliId
                        ]);
                        
                        $resultados[] = [
                            'local_id' => $cli['id'] ?? null,
                            'server_id' => $cliId,
                            'uuid' => $cli['uuid'],
                            'nombre' => $cli['nombre'],
                            'status' => 'updated'
                        ];
                        continue;
                    }
                }
                
                // Insertar nuevo
                $insertStmt = $db->prepare("
                    INSERT INTO clientes (uuid, nombre, telefono, email, direccion, documento, tipo_documento, estado, device_id)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                ");
                $insertStmt->execute([
                    $cli['uuid'] ?? null,
                    $cli['nombre'],
                    $cli['telefono'] ?? null,
                    $cli['email'] ?? null,
                    $cli['direccion'] ?? null,
                    $cli['documento'] ?? null,
                    $cli['tipo_documento'] ?? null,
                    $cli['estado'] ?? 'Activo',
                    $device_id
                ]);
                $cliId = $db->lastInsertId();
                
                $resultados[] = [
                    'local_id' => $cli['id'] ?? null,
                    'server_id' => $cliId,
                    'uuid' => $cli['uuid'],
                    'nombre' => $cli['nombre'],
                    'status' => 'inserted'
                ];
            }
            
            $db->commit();
            
            echo json_encode([
                "success" => true,
                "message" => count($clientes) . " clientes sincronizados",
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
            $stmt = $db->query("SELECT * FROM clientes ORDER BY nombre");
            $clientes = $stmt->fetchAll();
            
            echo json_encode([
                "success" => true,
                "clientes" => $clientes,
                "total" => count($clientes)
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
