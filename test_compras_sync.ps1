#!/usr/bin/env powershell
# =============================================================================
# SCRIPT: Test de Sincronización de Compras
# Descripción: Prueba la API de compras directamente
# =============================================================================

param(
    [string]$ServerIP = "localhost",
    [int]$ServerPort = 8080,
    [string]$DatabaseName = "jcventas"
)

# Colores para output
$Colors = @{
    Success = 'Green'
    Error = 'Red'
    Warning = 'Yellow'
    Info = 'Cyan'
}

function Write-Log {
    param([string]$Message, [string]$Level = "Info")
    $Color = $Colors[$Level]
    Write-Host "[$Level] $Message" -ForegroundColor $Color
}

# Verificar si WAMP está corriendo
Write-Log "Verificando conectividad con servidor..." "Info"
try {
    $testUrl = "http://$($ServerIP):$($ServerPort)/jcventas-api/config/database.php"
    $response = Invoke-WebRequest -Uri $testUrl -Method GET -TimeoutSec 5 -ErrorAction Stop
    Write-Log "✅ Servidor WAMP está activo" "Success"
} catch {
    Write-Log "❌ No se puede conectar con el servidor en http://$($ServerIP):$($ServerPort)" "Error"
    Write-Log "Asegúrate que WAMP está corriendo y el puerto es correcto" "Error"
    exit 1
}

# Datos de prueba para una compra
$TestData = @{
    device_id = "test-windows-$(Get-Date -Format 'yyyyMMddHHmmss')"
    compras = @(
        @{
            local_id = 1
            codigo = "TEST-COM-$(Get-Date -Format 'yyyyMMdd-HHmm')"
            proveedor_id = 1
            fecha = (Get-Date -Format 'yyyy-MM-dd')
            total = 150.00
            estado = "Pendiente"
            notas = "Compra de prueba - Test Sync Script"
            detalles = @(
                @{
                    producto_id = 1
                    cantidad = 5
                    precio = 30.00
                }
            )
        }
    )
} | ConvertTo-Json -Depth 10

Write-Log "Enviando compra de prueba al servidor..." "Info"
Write-Host "URL: http://$($ServerIP):$($ServerPort)/jcventas-api/sync/compras.php" -ForegroundColor Gray
Write-Host "Device ID: $($TestData | ConvertFrom-Json | Select-Object -ExpandProperty device_id)" -ForegroundColor Gray

try {
    $Response = Invoke-WebRequest `
        -Uri "http://$($ServerIP):$($ServerPort)/jcventas-api/sync/compras.php" `
        -Method POST `
        -ContentType "application/json; charset=utf-8" `
        -Body $TestData `
        -TimeoutSec 10 `
        -ErrorAction Stop

    $JsonResponse = $Response.Content | ConvertFrom-Json

    if ($JsonResponse.success -eq $true) {
        Write-Log "✅ Sincronización exitosa" "Success"
        Write-Host $JsonResponse.mensaje -ForegroundColor Green

        Write-Host "`nResultados:" -ForegroundColor Cyan
        $JsonResponse.resultados | ForEach-Object {
            Write-Host "  - Código: $($_.codigo)" -ForegroundColor Green
            Write-Host "    Local ID: $($_.local_id)" -ForegroundColor Gray
            Write-Host "    Server ID: $($_.server_id)" -ForegroundColor Gray
            Write-Host "    Status: $($_.status)" -ForegroundColor Gray
        }
    } else {
        Write-Log "❌ Error del servidor" "Error"
        Write-Host $JsonResponse.error -ForegroundColor Red
        if ($JsonResponse.resultados) {
            $JsonResponse.resultados | Where-Object { $_.error } | ForEach-Object {
                Write-Host "  - Error en compra $($_.local_id): $($_.error)" -ForegroundColor Red
            }
        }
        exit 1
    }
} catch {
    Write-Log "❌ Error en la solicitud HTTP" "Error"
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}

# Verificar en la base de datos
Write-Log "Verificando base de datos..." "Info"

# Crear un script SQL temporal
$SqlScript = @"
SELECT c.*, p.nombre as proveedor_nombre
FROM compras c
LEFT JOIN proveedores p ON c.proveedor_id = p.id
WHERE c.codigo LIKE 'TEST-COM-%'
ORDER BY c.created_at DESC
LIMIT 5;
"@

Write-Host "`nPróximos pasos:" -ForegroundColor Yellow
Write-Host "1. Verifica en phpMyAdmin (http://localhost/phpmyadmin)" -ForegroundColor Yellow
Write-Host "2. Selecciona base de datos 'jcventas'" -ForegroundColor Yellow
Write-Host "3. Abre la tabla 'compras'" -ForegroundColor Yellow
Write-Host "4. Busca registros con código que comience con 'TEST-COM-'" -ForegroundColor Yellow
Write-Host "" -ForegroundColor Yellow
Write-Host "Si ves los registros, ¡la sincronización está funcionando!" -ForegroundColor Green

Write-Log "✅ Test completado" "Success"

