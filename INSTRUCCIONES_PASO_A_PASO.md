# 🎯 INSTRUCCIONES PASO A PASO - Solución Compras

## 🚨 TU PROBLEMA
Las compras se crean pero desaparecen cuando cambias de pantalla y no se guardan en la base de datos.

## ✅ LO QUE HEMOS HECHO
Ya hemos corregido el código en:
- ✅ Flutter (lib/)
- ✅ API PHP (api/sync/compras.php)
- ✅ Base de datos SQL

Ahora solo necesitas seguir estos pasos.

---

## 📝 PASOS A SEGUIR

### PASO 1: Limpia tu Base de Datos Local (5 minutos)

La base de datos antigua está dañada. Necesita eliminarse para recrearse con la estructura correcta.

**Opción A: Usa el script (RECOMENDADO)**
1. Abre PowerShell
2. Copia y pega esto:
```powershell
cd "C:\Users\ZXXZ\AndroidStudioProjects\jcventas"
.\limpiar_bd_local.ps1
```
3. Presiona `S` cuando te pregunte si deseas continuar
4. Verás: ✅ Se eliminaron X archivo(s)

**Opción B: Manualmente**
1. Presiona `Win + R`
2. Escribe: `%APPDATA%`
3. Presiona Enter
4. Ve una carpeta atrás (clic en `..`)
5. Abre `Local`
6. Busca `com.example.jcventas` o `flutter_app`
7. Elimina el archivo `jcventas.db` (si existe)

**Verificación:**
```
✅ Si viste "Se eliminaron X archivo(s)" → OK
```

---

### PASO 2: Actualiza tu Base de Datos MySQL (5 minutos)

1. Abre http://localhost/phpmyadmin en tu navegador
2. Haz clic en la base de datos **jcventas** (izquierda)
3. Ve a la pestaña **SQL** (arriba)
4. Copia y pega TODO esto:

```sql
USE jcventas;

ALTER TABLE compras 
ADD COLUMN IF NOT EXISTS device_id VARCHAR(255) NULL,
ADD COLUMN IF NOT EXISTS local_id INT NULL;

ALTER TABLE compras 
ADD UNIQUE KEY IF NOT EXISTS uk_device_local (device_id, local_id),
ADD INDEX IF NOT EXISTS idx_device_id (device_id);
```

5. Haz clic en el botón **Continuar** (abajo derecha)
6. Deberías ver: ✅ Consulta ejecutada correctamente

**Verificación:**
1. Ve a la tabla **compras** (izquierda)
2. Haz clic en **Estructura**
3. Deberías ver estas columnas nuevas:
   - `device_id` VARCHAR(255)
   - `local_id` INT

```
✅ Si las ves → OK
```

---

### PASO 3: Compila la Aplicación (10 minutos)

1. Abre PowerShell (puedes usar la de Visual Studio Code)
2. Navega a tu proyecto:
```powershell
cd "C:\Users\ZXXZ\AndroidStudioProjects\jcventas"
```

3. Limpia todo:
```powershell
flutter clean
```

4. Descarga las dependencias:
```powershell
flutter pub get
```

5. Compila para Windows:
```powershell
flutter build windows
```

O si prefieres probar directamente:
```powershell
flutter run -d windows
```

**Verificación:**
Deberías ver al final:
```
✅ Build windows complete! (X minutes)
```

Si ves errores rojo, cópialo en el chat para ayudarte.

---

### PASO 4: Prueba la Solución (10 minutos)

Ahora comes la solución:

#### 4a. Abre la App en Windows
1. Abre la aplicación JC Ventas
2. Ve a **Configuración** (engranaje, arriba derecha)
3. Verifica que la **IP del servidor** sea: `localhost:8080`
4. Si no, cámbialo a eso

#### 4b. Crea una Compra
1. Haz clic en **Compras** (menú izquierdo)
2. Haz clic en el botón **+ Nueva Compra**
3. Llena los datos:
   - **Proveedor**: Selecciona uno (debe estar sincronizado)
   - **Fecha**: Debería estar hoy
   - Haz clic en **+ Producto**
   - **Producto**: Selecciona uno (debe estar sincronizado)
   - **Cantidad**: 5
   - **Precio Unitario**: 10.00
   - Haz clic en **Agregar**
4. El producto aparece abajo
5. Haz clic en **Crear Compra**

**Resultado esperado:**
```
✅ Compra registrada exitosamente
```

#### 4c. LA PRUEBA IMPORTANTE
1. La ventana de "Nueva Compra" se cierra
2. **La compra aparece en la lista**
3. Ahora haz clic en otra pantalla (por ejemplo, **Productos**)
4. **Vuelve a Compras**
5. **¿SIGUE AHÍ LA COMPRA?** 
   - SI → ✅ PROBLEMA RESUELTO
   - NO → ❌ Hay otro problema

---

### PASO 5: Verifica en la Base de Datos (5 minutos)

**SI LA COMPRA SIGUE VISIBLE después de cambiar de pantalla:**

1. Abre phpMyAdmin
2. Ve a **jcventas** → **compras**
3. Deberías ver tu compra con:
   - `codigo`: COM-xxxxx
   - `proveedor_id`: un número
   - `fecha`: hoy
   - `total`: el total que calculaste
   - `device_id`: un ID largo (abc-123-xyz-...)
   - `local_id`: 1 (o algún número)

```
✅ Si ves todos esos datos → PERFECTO
```

---

### PASO 6: Prueba la Sincronización (5 minutos)

1. En la app, ve a **Sincronización** (menú izquierda)
2. Verifica que dice "Conectado" (verde)
3. Haz clic en el botón **Compras** (en "Sincronizar por Módulo")
4. Espera un momento
5. Deberías ver: ✅ Compras: 1 subidas, 0 descargadas

**Si funciona:**
1. En phpMyAdmin, ve a la tabla `compras`
2. Haz clic en tu compra
3. Ahora debería tener un número en `server_id` (por ejemplo: 42)

```
✅ Si tiene server_id → SINCRONIZACIÓN FUNCIONA
```

---

## 🎉 ¡FELICIDADES!

Si llegaste hasta aquí y todo funciona, el problema está **100% RESUELTO**.

Las compras ahora:
- ✅ Se guardan en SQLite (BD local)
- ✅ Persisten cuando cambias de pantalla
- ✅ Se sincronizan al servidor WAMP
- ✅ Se guardan en MySQL

---

## ⚠️ ¿QUÉ HACER SI NO FUNCIONA?

### "La compra sigue desapareciendo"

1. Abre PowerShell en la carpeta del proyecto
2. Ejecuta:
```powershell
flutter clean
.\limpiar_bd_local.ps1
flutter run -d windows
```
3. Crea una compra de nuevo
4. Abre la consola de Flutter (View → Debug Console)
5. Busca un log que diga: `✅ Compra insertada con ID:`
6. Si lo ves = la BD está funcionando
7. Si NO lo ves = hay un error antes de guardar

**Envía estos datos:**
- Captura del error en la pantalla
- Los logs de la consola de Flutter
- El resultado de ejecutar esto en phpMyAdmin:
  ```sql
  DESCRIBE compras;
  ```

### "Error de sincronización"

1. Verifica que WAMP está corriendo (http://localhost)
2. Verifica que phpMyAdmin funciona (http://localhost/phpmyadmin)
3. En la app, ve a Configuración
4. Verifica la IP: debe ser `localhost:8080` (o tu IP de red)
5. Intenta sincronizar de nuevo

---

## 📞 NECESITAS AYUDA?

Por favor comparte:

1. **Pantalla del error** (captura)
2. **Logs de Flutter**:
   - Abre consola de Flutter
   - Presiona Ctrl+F
   - Busca: `❌` o `Error`
   - Copia eso

3. **Resultado de este SQL**:
   ```sql
   DESCRIBE compras;
   SELECT COUNT(*) FROM compras;
   ```

4. **Verifica que WAMP funciona**:
   - http://localhost/phpmyadmin debe abrirse
   - http://localhost:8080/jcventas-api/config/database.php debe mostrar JSON

---

**¡Vamos, que ya casi!** 💪

**Última actualización: 2026-03-06**

