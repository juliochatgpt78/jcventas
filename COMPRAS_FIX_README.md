# 🔧 SOLUCIÓN: Compras no se guardan en la base de datos

## Problema Identificado
El problema ocurría en **dos lugares**:

1. **Base de datos MySQL**: La tabla `compras` **no tenía las columnas** `device_id` y `local_id` necesarias para rastrear los cambios desde dispositivos móviles/desktop

2. **Estructura de datos en Flutter**: El código estaba enviando **un registro por cada detalle** en lugar de agrupar todos los detalles dentro de cada compra

---

## ✅ Cambios Realizados

### 1️⃣ Base de Datos (MySQL)

Se agregaron dos columnas a la tabla `compras`:
- `device_id` - Identifica el dispositivo que creó la compra
- `local_id` - ID local del dispositivo

Ejecuta este script en tu servidor WAMP:

```sql
USE jcventas;

ALTER TABLE compras 
ADD COLUMN IF NOT EXISTS device_id VARCHAR(255) NULL,
ADD COLUMN IF NOT EXISTS local_id INT NULL;

ALTER TABLE compras 
ADD UNIQUE KEY IF NOT EXISTS uk_device_local (device_id, local_id);

ALTER TABLE compras 
ADD INDEX IF NOT EXISTS idx_device_id (device_id);
```

**O** usa el archivo de migración:
- Ubicación: `database/migrate_compras_sync.sql`
- Ejecutalo en phpMyAdmin o MySQL Workbench

### 2️⃣ API PHP (`sync/compras.php`)

✅ Actualizado completamente con:
- Mejor validación de datos
- Manejo robusto de errores
- Transacciones más seguras
- Respuestas más claras

### 3️⃣ Flutter (`lib/services/sync_service.dart`)

✅ Corregido el método `_subirCompras()`:
- **Antes**: Enviaba un registro JSON por cada detalle
- **Ahora**: Agrupa todos los detalles dentro de cada compra

---

## 📋 Pasos para Aplicar la Solución

### Paso 1: Actualizar la Base de Datos
1. Abre phpMyAdmin (http://localhost/phpmyadmin)
2. Selecciona la base de datos `jcventas`
3. Ve a la pestaña SQL
4. Copia y pega este script:

```sql
USE jcventas;

ALTER TABLE compras 
ADD COLUMN IF NOT EXISTS device_id VARCHAR(255) NULL COMMENT 'ID del dispositivo que creo la compra',
ADD COLUMN IF NOT EXISTS local_id INT NULL COMMENT 'ID local del dispositivo';

ALTER TABLE compras 
ADD UNIQUE KEY IF NOT EXISTS uk_device_local (device_id, local_id);

ALTER TABLE compras 
ADD INDEX IF NOT EXISTS idx_device_id (device_id);
```

5. Haz clic en "Ejecutar"

### Paso 2: Verificar la Actualización
Ejecuta esta consulta para verificar que las columnas se agregaron:

```sql
DESCRIBE compras;
```

Deberías ver dos nuevas columnas:
- `device_id` VARCHAR(255)
- `local_id` INT

### Paso 3: Compilar la Aplicación Flutter
Ejecuta en la terminal (en tu proyecto Flutter):

```powershell
flutter pub get
flutter clean
flutter build windows
```

O para ejecutar en desarrollo:
```powershell
flutter run -d windows
```

### Paso 4: Probar la Sincronización
1. Abre la app Flutter en Windows
2. Ve a **Compras** → Crear nueva compra
3. Llena los datos:
   - Código: `COM-001`
   - Proveedor: Selecciona uno (asegúrate que esté sincronizado primero)
   - Producto: Agrega al menos un producto (debe estar sincronizado)
   - Cantidad y precio
4. Guarda la compra
5. Ve a **Sincronización** y sincroniza "Compras"
6. Verifica en phpMyAdmin que la compra aparece en la tabla `compras`

---

## 🔍 Checklist de Validación

Antes de crear una compra, asegúrate de:

- ✅ Proveedores sincronizados (tienen `server_id`)
- ✅ Productos sincronizados (tienen `server_id`)
- ✅ Empleados sincronizados (si aplica)
- ✅ Conexión activa con el servidor WAMP
- ✅ Tabla `compras` actualizada con nuevas columnas

---

## 📊 Estructura de Datos (POST /sync/compras.php)

Ahora se envía así:

```json
{
  "device_id": "abc-123-xyz",
  "compras": [
    {
      "local_id": 1,
      "codigo": "COM-2024-001",
      "proveedor_id": 5,
      "fecha": "2026-03-06",
      "total": 250.00,
      "estado": "Pendiente",
      "notas": "Primera compra",
      "detalles": [
        {
          "producto_id": 10,
          "cantidad": 5,
          "precio": 50.00
        },
        {
          "producto_id": 11,
          "cantidad": 2,
          "precio": 0.00
        }
      ]
    }
  ]
}
```

---

## 🚨 Si Sigue Sin Funcionar

1. **Verifica logs del servidor**:
   - Abre `C:\wamp64\logs\php_error.log`
   - Abre `C:\wamp64\logs\apache_error.log`

2. **Prueba la API directamente**:
   - Usa Postman o Insomnia
   - Realiza un POST a: `http://localhost:8080/jcventas-api/sync/compras.php`

3. **Verifica conexión Flutter**:
   - En `Configuración`, comprueba la IP del servidor
   - Asegúrate que WAMP está corriendo

4. **Revisa los logs de Flutter**:
   - Abre la consola (Debug > Logcat o terminal)
   - Busca mensajes que comiencen con "❌" o "Error"

---

## 📝 Notas Importantes

- La sincronización se realiza automáticamente después de crear una compra
- Los detalles de compra solo se guardan si la compra se guardó correctamente
- Cada compra debe tener al menos un detalle
- El proveedor y productos deben estar sincronizados primero

---

**Actualizado: 2026-03-06**

