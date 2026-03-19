#!/usr/bin/env powershell
# =============================================================================
# SCRIPT: Limpiar Base de Datos Local
# Descripción: Elimina la BD local para que se recrece con la nueva estructura
# =============================================================================

Write-Host "🧹 Limpiador de Base de Datos Local para JC Ventas" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host ""

# Rutas posibles de la base de datos
$appDataPath = "$env:APPDATA\..\Local"
$possiblePaths = @(
    "$appDataPath\com.example.jcventas\jcventas.db",
    "$appDataPath\flutter_app\jcventas.db",
    "$appDataPath\jcventas\jcventas.db",
    "$env:USERPROFILE\AppData\Local\com.example.jcventas\jcventas.db"
)

Write-Host "🔍 Buscando archivos de base de datos..." -ForegroundColor Yellow
Write-Host ""

$encontrados = @()

foreach ($path in $possiblePaths) {
    if (Test-Path $path) {
        $encontrados += $path
        Write-Host "✅ Encontrado: $path" -ForegroundColor Green
    }
}

if ($encontrados.Count -eq 0) {
    Write-Host "ℹ️  No se encontraron archivos de base de datos." -ForegroundColor Cyan
    Write-Host "   Esto es normal en la primera ejecución." -ForegroundColor Cyan
    Write-Host ""
    Write-Host "📍 Ubicaciones buscadas:" -ForegroundColor Yellow
    foreach ($path in $possiblePaths) {
        Write-Host "   - $path" -ForegroundColor Gray
    }
    exit 0
}

Write-Host ""
Write-Host "⚠️  Se encontraron $($encontrados.Count) archivo(s) de base de datos" -ForegroundColor Yellow
Write-Host ""
Write-Host "Si continúas, se eliminarán estos archivos y se recrearán" -ForegroundColor Yellow
Write-Host "con la estructura de BD actualizada." -ForegroundColor Yellow
Write-Host ""

# Pedir confirmación
$confirmacion = Read-Host "¿Deseas continuar? (s/n)"

if ($confirmacion -ne "s" -and $confirmacion -ne "S") {
    Write-Host "❌ Operación cancelada" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "🗑️  Eliminando archivos..." -ForegroundColor Yellow

$eliminados = 0
foreach ($path in $encontrados) {
    try {
        Remove-Item -Path $path -Force -ErrorAction Stop
        Write-Host "✅ Eliminado: $path" -ForegroundColor Green
        $eliminados++
    } catch {
        Write-Host "❌ Error eliminando $path : $_" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "✅ Se eliminaron $eliminados archivo(s)" -ForegroundColor Green
Write-Host "════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""
Write-Host "📝 Próximos pasos:" -ForegroundColor Yellow
Write-Host "1. Ejecuta: flutter clean" -ForegroundColor Yellow
Write-Host "2. Ejecuta: flutter run -d windows" -ForegroundColor Yellow
Write-Host "3. La base de datos se recreará automáticamente" -ForegroundColor Yellow
Write-Host "4. Se ejecutarán todas las migraciones (v1-v7)" -ForegroundColor Yellow
Write-Host ""
Write-Host "✨ ¡Listo para comenzar fresh!" -ForegroundColor Green

