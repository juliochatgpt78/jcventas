# Verificar Estado de Sincronización

Write-Host "🔍 Verificando estado de sincronización..." -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

# Verificar si Flutter está corriendo
$flutterProcess = Get-Process flutter -ErrorAction SilentlyContinue
if ($flutterProcess) {
    Write-Host "✅ Flutter está ejecutándose (PID: $($flutterProcess.Id))" -ForegroundColor Green
} else {
    Write-Host "❌ Flutter no está ejecutándose" -ForegroundColor Red
    Write-Host "Ejecuta: flutter run -d windows" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "📋 PASOS PARA DIAGNOSTICAR:" -ForegroundColor Yellow
Write-Host "1. Abre la app JC Ventas" -ForegroundColor Yellow
Write-Host "2. Ve a Configuración → Verifica IP: localhost:8080" -ForegroundColor Yellow
Write-Host "3. Ve a Sincronización → Haz clic en 'Sincronizar TODO'" -ForegroundColor Yellow
Write-Host "4. Abre la consola de Flutter (View → Debug Console)" -ForegroundColor Yellow
Write-Host "5. Busca logs que comiencen con:" -ForegroundColor Yellow
Write-Host "   - 📊 Estado de sincronización:" -ForegroundColor Yellow
Write-Host "   - ✅ o ❌ para ver resultados" -ForegroundColor Yellow
Write-Host ""

Write-Host "🎯 LO QUE DEBERÍAS VER:" -ForegroundColor Green
Write-Host "• Proveedores: X/Y sincronizados (debe ser Y/Y)" -ForegroundColor Green
Write-Host "• Productos: X/Y sincronizados (debe ser Y/Y)" -ForegroundColor Green
Write-Host "• ✅ Compras sincronizadas" -ForegroundColor Green
Write-Host ""

Write-Host "⚠️ SI NO FUNCIONA:" -ForegroundColor Red
Write-Host "1. Sincroniza Proveedores primero" -ForegroundColor Red
Write-Host "2. Sincroniza Productos después" -ForegroundColor Red
Write-Host "3. Luego sincroniza Compras" -ForegroundColor Red
Write-Host ""

Write-Host "💡 RECUERDA:" -ForegroundColor Cyan
Write-Host "Las compras requieren que proveedores y productos estén sincronizados primero." -ForegroundColor Cyan
Write-Host "Es por seguridad: evita referencias rotas en la BD." -ForegroundColor Cyan
