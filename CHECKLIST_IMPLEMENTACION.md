# ✅ CHECKLIST DE IMPLEMENTACIÓN

## 📋 Cambios en el Código (Ya Completados)

- [x] `lib/database/database_helper.dart`
  - [x] Versión de BD actualizada a 7
  - [x] Columna `server_id` agregada a tabla `compras`
  - [x] Migración v7 para `device_id` y `local_id`

- [x] `lib/repositories/compra_repository.dart`
  - [x] Método `insert()` mejorado
  - [x] Crea manualmente el mapa de compra
  - [x] Logs de debug agregados

- [x] `lib/services/sync_service.dart`
  - [x] Método `_subirCompras()` corregido
  - [x] Agrupa detalles dentro de compra
  - [x] Estructura JSON correcta

- [x] `api/sync/compras.php`
  - [x] Completamente reescrito
  - [x] Validación robusta
  - [x] Manejo de errores mejorado

- [x] `database/jcventas_db.sql`
  - [x] Columnas `device_id` y `local_id` agregadas

---

## 🔧 Pasos Que DEBES Ejecutar

### Paso 1: Limpiar Base de Datos Local
```powershell
# Opción A: Usar el script
cd "C:\Users\ZXXZ\AndroidStudioProjects\jcventas"
.\limpiar_bd_local.ps1

# Opción B: Manualmente
# Abre el Explorador de Archivos
# Ve a: C:\Users\[TU_USUARIO]\AppData\Local\
# Busca carpeta "com.example.jcventas" o similar
# Elimina el archivo "jcventas.db"
```

**Verificar:**
- [ ] Base de datos local eliminada

### Paso 2: Actualizar MySQL
Abre phpMyAdmin → SQL → Ejecuta:

```sql
USE jcventas;

ALTER TABLE compras 
ADD COLUMN IF NOT EXISTS device_id VARCHAR(255) NULL,
ADD COLUMN IF NOT EXISTS local_id INT NULL;

ALTER TABLE compras 
ADD UNIQUE KEY IF NOT EXISTS uk_device_local (device_id, local_id),
ADD INDEX IF NOT EXISTS idx_device_id (device_id);
```

**Verificar:**
- [ ] SQL ejecutado sin errores
- [ ] DESCRIBE compras muestra las nuevas columnas

### Paso 3: Compilar Flutter
```powershell
cd "C:\Users\ZXXZ\AndroidStudioProjects\jcventas"
flutter clean
flutter pub get
flutter build windows
```

O para desarrollo:
```powershell
flutter run -d windows
```

**Verificar:**
- [ ] Compilación exitosa
- [ ] No hay errores en la consola

### Paso 4: Probar la Funcionalidad

En la app Flutter:

1. [ ] Abre la pantalla de Configuración
2. [ ] Verifica que la IP del servidor WAMP es correcta
3. [ ] Ve a Compras
4. [ ] Crea una nueva compra:
   - [ ] Selecciona un proveedor (sincronizado)
   - [ ] Agrega un producto (sincronizado)
   - [ ] Ingresa cantidad y precio
   - [ ] Haz clic en "Crear Compra"

5. [ ] La compra desaparece del bottom sheet
6. [ ] Ves un mensaje verde: "Compra registrada exitosamente"
7. [ ] La compra aparece en la lista de compras
8. [ ] **CAMBIO DE PANTALLA**: Ve a otra pantalla y vuelve
9. [ ] [ ] La compra SIGUE VISIBLE en la pantalla

### Paso 5: Verificar en Base de Datos

En phpMyAdmin:

1. [ ] Ve a tabla `compras`
2. [ ] Verifica que la compra aparece
3. [ ] Verifica que tiene:
   - [ ] `id`: un número
   - [ ] `codigo`: COMP-xxxxx
   - [ ] `proveedor_id`: un número
   - [ ] `device_id`: el ID del dispositivo
   - [ ] `local_id`: un número
   - [ ] `total`: el total correcto

### Paso 6: Verificar Sincronización

En la app:

1. [ ] Ve a Sincronización
2. [ ] Haz clic en "Sincronizar Compras"
3. [ ] Ves mensaje: "Compras: X subidas"
4. [ ] En phpMyAdmin, la compra ahora tiene `server_id`
5. [ ] La compra desaparece de "pendientes"

---

## 🐛 Troubleshooting

### "La compra sigue desapareciendo"

1. Verifica los logs en Flutter:
   - Abre consola: `View → Debug Console`
   - Busca: `✅ Compra insertada`
   - Si NO lo ves = problema en insert()

2. Verifica la migración:
   - Busca en logs: `✅ Migración v7`
   - Si NO lo ves = base de datos no se actualizó

3. Solución:
   ```powershell
   flutter clean
   .\limpiar_bd_local.ps1
   flutter run -d windows
   ```

### "Error al crear compra: ..."

1. Copia el error exacto de la pantalla
2. Busca en los logs de Flutter
3. Verifica que:
   - [ ] Proveedor tiene `server_id`
   - [ ] Producto tiene `server_id`
   - [ ] Cantidad es un número válido
   - [ ] Precio es un número válido

### "No aparece en phpMyAdmin"

1. Verifica que apuntast a la BD correcta:
   ```sql
   SELECT DATABASE();
   ```
   Deberías ver: `jcventas`

2. Verifica que la tabla existe:
   ```sql
   SHOW TABLES LIKE 'compras';
   ```

3. Si la tabla no existe, ejecuta:
   ```sql
   USE jcventas;
   SOURCE database/jcventas_db.sql;
   ```

---

## 📞 Si Nada de Esto Funciona

Por favor comparte:

1. **Logs completos de Flutter**:
   ```powershell
   flutter run -d windows 2>&1 | Out-File -FilePath "logs.txt"
   ```
   Adjunta el archivo `logs.txt`

2. **Error exacto que ves en pantalla**:
   Toma una captura de pantalla

3. **Resultado de este SQL**:
   ```sql
   DESCRIBE compras;
   DESCRIBE compra_detalles;
   SELECT * FROM compras LIMIT 1;
   ```

4. **Verifica que WAMP está corriendo**:
   - Abre http://localhost/phpmyadmin
   - Deberías ver phpMyAdmin normalmente

---

**Fecha: 2026-03-06**
**Versión: 1.0**

