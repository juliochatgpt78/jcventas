<?php
/**
 * JC Ventas - API de Sincronización de Proveedores
 * Endpoint: /sync/proveedores.php
 */

require_once '../config/database.php';

$database = new Database();
$db = $database->getConnection();

$method = $_SERVER['REQUEST_METHOD'];

switch($method) {
    case 'POST':
        $data = json_decode(file_get_contents("php://input"), true);
        
        if (!isset($data['proveedores']) || !isset($data['device_id'])) {
            http_response_code(400);
            echo json_encode(["error" => "Datos incompletos"]);
            exit();
        }
        
        $device_id = $data['device_id'];
        $proveedores = $data['proveedores'];
        $resultados = [];
        
        try {
            $db->beginTransaction();
            
            foreach($proveedores as $prov) {
                // Verificar por email si existe
                if (!empty($prov['email'])) {
                    $checkStmt = $db->prepare("SELECT id FROM proveedores WHERE email = ?");
                    $checkStmt->execute([$prov['email']]);
                    
                    if ($checkStmt->rowCount() > 0) {
                        $existente = $checkStmt->fetch();
                        $provId = $existente['id'];
                        
                        $updateStmt = $db->prepare("
                            UPDATE proveedores SET
                                nombre = ?,
                                contacto = ?,
                                telefono = ?,
                                direccion = ?,
                                productos = ?,
                                estado = ?,
                                device_id = ?
                            WHERE id = ?
                        ");
                        $updateStmt->execute([
                            $prov['nombre'],
                            $prov['contacto'] ?? null,
                            $prov['telefono'] ?? null,
                            $prov['direccion'] ?? null,
                            $prov['productos'] ?? null,
                            $prov['estado'] ?? 'Activo',
                            $device_id,
                            $provId
                        ]);
                        
                        $resultados[] = [
                            'local_id' => $prov['id'] ?? null,
                            'server_id' => $provId,
                            'nombre' => $prov['nombre'],
                            'status' => 'updated'
                        ];
                        continue;
                    }
                }
                
                // Insertar nuevo
                $insertStmt = $db->prepare("
                    INSERT INTO proveedores (nombre, contacto, telefono, email, direccion, productos, estado, device_id)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                ");
                $insertStmt->execute([
                    $prov['nombre'],
                    $prov['contacto'] ?? null,
                    $prov['telefono'] ?? null,
                    $prov['email'] ?? null,
                    $prov['direccion'] ?? null,
                    $prov['productos'] ?? null,
                    $prov['estado'] ?? 'Activo',
                    $device_id
                ]);
                $provId = $db->lastInsertId();
                
                $resultados[] = [
                    'local_id' => $prov['id'] ?? null,
                    'server_id' => $provId,
                    'nombre' => $prov['nombre'],
                    'status' => 'inserted'
                ];
            }
            
            $db->commit();
            
            echo json_encode([
                "success" => true,
                "message" => count($proveedores) . " proveedores sincronizados",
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
            $stmt = $db->query("SELECT * FROM proveedores ORDER BY nombre");
            $proveedores = $stmt->fetchAll();
            
            echo json_encode([
                "success" => true,
                "proveedores" => $proveedores,
                "total" => count($proveedores)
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
