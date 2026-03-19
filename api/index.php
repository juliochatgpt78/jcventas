<?php
/**
 * JC VENTAS API - Página de inicio
 * Muestra información sobre los endpoints disponibles
 */
require_once 'config.php';
header("Content-Type: text/html; charset=UTF-8");
?>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>JC Ventas API</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            padding: 40px 20px;
        }
        .container {
            max-width: 900px;
            margin: 0 auto;
        }
        .header {
            text-align: center;
            color: white;
            margin-bottom: 40px;
        }
        .header h1 { font-size: 2.5em; margin-bottom: 10px; }
        .header p { font-size: 1.1em; opacity: 0.9; }
        .card {
            background: white;
            border-radius: 12px;
            padding: 30px;
            margin-bottom: 20px;
            box-shadow: 0 10px 40px rgba(0,0,0,0.2);
        }
        .card h2 {
            color: #333;
            margin-bottom: 20px;
            border-bottom: 2px solid #667eea;
            padding-bottom: 10px;
        }
        .endpoint {
            background: #f8f9fa;
            border-radius: 8px;
            padding: 15px;
            margin-bottom: 15px;
            border-left: 4px solid #667eea;
        }
        .endpoint h3 {
            color: #667eea;
            font-size: 1.1em;
            margin-bottom: 8px;
        }
        .endpoint code {
            background: #e9ecef;
            padding: 4px 8px;
            border-radius: 4px;
            font-family: 'Courier New', monospace;
            font-size: 0.9em;
        }
        .endpoint p {
            color: #666;
            margin-top: 8px;
            font-size: 0.95em;
        }
        .methods {
            display: flex;
            gap: 8px;
            margin-top: 10px;
        }
        .method {
            padding: 4px 12px;
            border-radius: 4px;
            font-size: 0.75em;
            font-weight: bold;
            text-transform: uppercase;
        }
        .method.get { background: #28a745; color: white; }
        .method.post { background: #007bff; color: white; }
        .method.put { background: #ffc107; color: black; }
        .method.delete { background: #dc3545; color: white; }
        .status {
            background: #d4edda;
            border: 1px solid #c3e6cb;
            color: #155724;
            padding: 15px;
            border-radius: 8px;
            margin-bottom: 20px;
        }
        .footer {
            text-align: center;
            color: white;
            opacity: 0.8;
            margin-top: 40px;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>📱 JC Ventas API</h1>
            <p>API REST para sincronización de datos con la aplicación Flutter</p>
        </div>

        <div class="status">
            ✅ <strong>Estado:</strong> API funcionando correctamente | 
            <strong>Versión:</strong> <?php echo API_VERSION; ?> |
            <strong>Hora del servidor:</strong> <?php echo date('Y-m-d H:i:s'); ?>
        </div>

        <div class="card">
            <h2>🔌 Endpoints Disponibles</h2>
            
            <div class="endpoint">
                <h3>Verificar Conexión</h3>
                <code>GET /api/verificar.php</code>
                <p>Verifica que la API y la base de datos estén funcionando correctamente.</p>
                <div class="methods"><span class="method get">GET</span></div>
            </div>

            <div class="endpoint">
                <h3>Empleados</h3>
                <code>/api/empleados.php</code>
                <p>Gestión completa de empleados (CRUD). Soporta activo/inactivo.</p>
                <div class="methods">
                    <span class="method get">GET</span>
                    <span class="method post">POST</span>
                    <span class="method put">PUT</span>
                    <span class="method delete">DELETE</span>
                </div>
            </div>

            <div class="endpoint">
                <h3>Productos</h3>
                <code>/api/productos.php</code>
                <p>Gestión de inventario. Incluye stock y precios.</p>
                <div class="methods">
                    <span class="method get">GET</span>
                    <span class="method post">POST</span>
                    <span class="method put">PUT</span>
                    <span class="method delete">DELETE</span>
                </div>
            </div>

            <div class="endpoint">
                <h3>Clientes</h3>
                <code>/api/clientes.php</code>
                <p>Registro de clientes con datos de contacto.</p>
                <div class="methods">
                    <span class="method get">GET</span>
                    <span class="method post">POST</span>
                    <span class="method put">PUT</span>
                    <span class="method delete">DELETE</span>
                </div>
            </div>

            <div class="endpoint">
                <h3>Proveedores</h3>
                <code>/api/proveedores.php</code>
                <p>Gestión de proveedores y contactos.</p>
                <div class="methods">
                    <span class="method get">GET</span>
                    <span class="method post">POST</span>
                    <span class="method put">PUT</span>
                    <span class="method delete">DELETE</span>
                </div>
            </div>

            <div class="endpoint">
                <h3>Ventas</h3>
                <code>/api/ventas.php</code>
                <p>Registro de cierres de venta con detalles. Actualiza stock automáticamente.</p>
                <div class="methods">
                    <span class="method get">GET</span>
                    <span class="method post">POST</span>
                </div>
            </div>

            <div class="endpoint">
                <h3>Compras</h3>
                <code>/api/compras.php</code>
                <p>Registro de compras a proveedores. Incrementa stock automáticamente.</p>
                <div class="methods">
                    <span class="method get">GET</span>
                    <span class="method post">POST</span>
                    <span class="method put">PUT</span>
                </div>
            </div>
        </div>

        <div class="card">
            <h2>⚙️ Configuración</h2>
            <p><strong>Base de datos:</strong> <?php echo DB_NAME; ?></p>
            <p><strong>Host:</strong> <?php echo DB_HOST; ?></p>
            <p><strong>Headers requeridos:</strong> Content-Type: application/json, X-Device-ID</p>
            <p><strong>CORS:</strong> Habilitado para desarrollo</p>
        </div>

        <div class="footer">
            <p>© <?php echo date('Y'); ?> JC Ventas - API de sincronización</p>
        </div>
    </div>
</body>
</html>
