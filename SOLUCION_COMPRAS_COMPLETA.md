# 🔧 SOLUCIÓN COMPLETA: Compras no se guardan

## 📋 Resumen de Problemas y Soluciones

### Problema 1: Tabla SQLite incompleta
**Síntoma**: Las compras desaparecen al salir de la pantalla
**Causa**: La tabla `compras` en SQLite no tenía la columna `server_id`
**Solución**: ✅ Agregada columna `server_id` a la tabla SQLite

### Problema 2: Base de datos MySQL sin columnas de sincronización
**Síntoma**: Las compras no llegaban al servidor WAMP
**Causa**: La tabla `compras` en MySQL no tenía `device_id` y `local_id`
**Solución**: ✅ Agregadas columnas `device_id` y `local_id` a tabla MySQL

### Problema 3: Estructura de datos incorrecta en API
**Síntoma**: El API recibía múltiples registros en lugar de una estructura de compra + detalles
**Causa**: Flutter estaba enviando un registro JSON por cada línea detalle
**Solución**: ✅ Corregido `_subirCompras()` para agrupar detalles dentro de cada compra

### Problema 4: Método insert() usando toMap() incorrectamente
**Síntoma**: Posibles errores silenciosos al guardar
**Causa**: El `toMap()` podría incluir campos que SQLite no reconoce
**Solución**: ✅ Mejorado `insert()` para crear manualmente el mapa con solo campos válidos

---

## 🚀 Pasos Para Aplicar la Solución

### PASO 1: Limpiar Base de Datos Local (IMPORTANTE)
Como la estructura de SQLite cambió, necesitas eliminar la base de datos vieja:

```powershell
# Navega a la carpeta del proyecto
cd "C:\Users\ZXXZ\AndroidStudioProjects\jcventas"

# Elimina la BD antigua (la app la recreará automáticamente)
Remove-Item -Path "$env:APPDATA\..\Local\com.example.jcventas\jcventas.db" -ErrorAction SilentlyContinue

# O en Windows, busca esta ruta:
# C:\Users\[TU_USER]\AppData\Local\com.example.jcventas\
```

**O simplemente:**
1. Desinstala la app
2. Ejecuta `flutter clean`
3. Vuelve a compilar

### PASO 2: Actualizar Base de Datos MySQL
Abre **phpMyAdmin** (http://localhost/phpmyadmin) y ejecuta este SQL:

```sql
USE jcventas;

-- Agregar columnas de sincronización a compras
ALTER TABLE compras 
ADD COLUMN IF NOT EXISTS device_id VARCHAR(255) NULL,
ADD COLUMN IF NOT EXISTS local_id INT NULL;

-- Crear índices
ALTER TABLE compras 
ADD UNIQUE KEY IF NOT EXISTS uk_device_local (device_id, local_id),
ADD INDEX IF NOT EXISTS idx_device_id (device_id);
```

**Verifica que se agregaron:**
```sql
DESCRIBE compras;
```

Deberías ver las nuevas columnas en la lista.

### PASO 3: Compilar la Aplicación
En PowerShell:

```powershell
cd "C:\Users\ZXXZ\AndroidStudioProjects\jcventas"
flutter clean
flutter pub get
flutter build windows
```

O para probar en desarrollo:
```powershell
flutter run -d windows
```

### PASO 4: Verificar Que Funciona

1. **Abre la app en Windows**
2. **Ve a Configuración → Verifica la IP del servidor WAMP**
3. **Ve a Compras → Crea una nueva compra:**
   - Selecciona un proveedor (debe estar sincronizado)
   - Agrega productos (deben estar sincronizados)
   - Llena cantidad y precio
   - Presiona "Crear Compra"

4. **Cierra el bottom sheet**
5. **Abre phpMyAdmin y verifica:**
   - Ve a la tabla `compras`
   - Deberías ver la compra que acabas de crear
   - Verifica que tiene `device_id` y `local_id` completos

---

## 📁 Cambios Realizados en el Código

### 1. `lib/database/database_helper.dart`
- ✅ Versión de BD actualizada de 6 → 7
- ✅ Agregada columna `server_id` a tabla `compras` en `_createDB`
- ✅ Agregada migración v7 en `_upgradeDB` para:
  - Agregar `device_id` a `compras`
  - Agregar `local_id` a `compras`
  - Agregar `device_id` a `ventas`
  - Agregar `local_id` a `ventas`

### 2. `lib/repositories/compra_repository.dart`
- ✅ Mejorado método `insert()`:
  - Ahora crea manualmente el mapa con campos válidos
  - Incluye `server_id` explícitamente
  - Agrega logs de debug para ver qué se guarda
  - Mejor manejo de errores

### 3. `lib/services/sync_service.dart`
- ✅ Corregido `_subirCompras()`:
  - Agrupa todos los detalles dentro de cada compra
  - Envía la estructura correcta al API
  - Mejor validación y logs

### 4. `api/sync/compras.php`
- ✅ Completamente reescrito:
  - Mejor validación de datos
  - Manejo robusto de errores
  - Transacciones más seguras
  - Respuestas más claras

### 5. `database/jcventas_db.sql`
- ✅ Agregadas columnas a tabla `compras`:
  - `device_id VARCHAR(255)`
  - `local_id INT`
  - Índices para sincronización

---

## 🔍 Cómo Verificar que Todo Funciona

### En la Aplicación Flutter:
- Abre la consola (View → Debug → Show Debug Console)
- Busca logs que comiencen con `✅` después de crear una compra
- Deberías ver algo como:
  ```
  ✅ Compra insertada con ID: 1, código: COMP-12345
  ✅ Detalle insertado con ID: 1
  ```

### En phpMyAdmin:
- Ve a tabla `compras`
- Busca la compra que creaste
- Verifica que tiene:
  - `codigo`: algo como `COMP-12345`
  - `proveedor_id`: un número
  - `fecha`: la fecha actual
  - `total`: el total
  - `estado`: Recibida
  - `device_id`: el ID único de tu dispositivo
  - `local_id`: un número

### En la Pantalla de Sincronización:
- Ve a **Sincronización**
- Haz clic en **Compras**
- Deberías ver un mensaje que diga cuántas compras se subieron
- Las compras desaparecerán de "pendientes" cuando tengan `server_id`

---

## ⚠️ Si Sigue Sin Funcionar

### Paso de Diagnóstico 1: Revisar Logs
Abre PowerShell y ejecuta:
```powershell
flutter run -d windows 2>&1 | Tee-Object -FilePath "debug.log"
```

Busca errores que comiencen con `❌` o `Error`.

### Paso de Diagnóstico 2: Verificar Tabla SQLite
Instala SQLite Browser: https://sqlitebrowser.org/

1. Abre el archivo `jcventas.db` (está en `AppData\Local`)
2. Ve a la tabla `compras`
3. Verifica que tenga las columnas:
   - `id`
   - `server_id`
   - `codigo`
   - `proveedor_id`
   - `fecha`
   - `total`
   - `estado`
   - `notas`

### Paso de Diagnóstico 3: Probar API Directamente
Usa Postman o Insomnia:

**URL**: `http://localhost:8080/jcventas-api/sync/compras.php`
**Método**: POST
**Body** (JSON):
```json
{
  "device_id": "test-device-123",
  "compras": [
    {
      "local_id": 1,
      "codigo": "TEST-COM-001",
      "proveedor_id": 1,
      "fecha": "2026-03-06",
      "total": 100.00,
      "estado": "Pendiente",
      "notas": "Test",
      "detalles": [
        {
          "producto_id": 1,
          "cantidad": 2,
          "precio": 50.00
        }
      ]
    }
  ]
}
```

**Respuesta esperada**:
```json
{
  "success": true,
  "mensaje": "Sincronización completada: 1 nuevas, ...",
  "resultados": [
    {
      "local_id": 1,
      "server_id": 123,
      "codigo": "TEST-COM-001",
      "status": "inserted"
    }
  ]
}
```

---

## 📞 Pasos de Soporte

Si después de todo esto sigue sin funcionar:

1. **Ejecuta los pasos 1-4 exactamente como está**
2. **Verifica en phpMyAdmin que se agregaron las columnas**
3. **Elimina completamente la BD local (paso 1)**
4. **Abre la consola de Flutter y busca `✅ Migración v7`**
5. Si vez ese log = la migración funcionó
6. **Intenta crear una compra y busca logs `✅ Compra insertada`**

---

**Actualizado: 2026-03-06**
**Versión: 1.0**

