# JC Ventas - Sistema de Sincronización Multi-Dispositivo

Sistema completo para sincronizar datos entre **App Windows**, **App Móvil (Android/iOS)** y **servidor WAMP/XAMPP**.

---

## 📋 Contenido

- [Instalación del Servidor](#instalación-del-servidor)
- [Configuración de Flutter](#configuración-de-flutter)
- [Uso de la Sincronización](#uso-de-la-sincronización)
- [Solución de Problemas](#solución-de-problemas)
- [Arquitectura](#arquitectura)

---

## 🚀 Instalación del Servidor

### 1. Copiar archivos PHP a WAMP

Copia toda la carpeta `api/` a tu servidor web:
```
C:\wamp64\www\jcventas-api\
   ├── config/
   │   └── database.php
   ├── sync/
   │   ├── empleados.php
   │   ├── productos.php
   │   ├── clientes.php
   │   ├── proveedores.php
   │   ├── compras.php
   │   └── ventas.php
   └── database.sql
```

### 2. Crear Base de Datos MySQL

1. Abre **phpMyAdmin**: `http://localhost/phpmyadmin`
2. Crea la base de datos `jcventas` (o importa el SQL)
3. Ejecuta el script `api/database.sql`

Esto creará las tablas:
- `empleados`
- `productos`
- `clientes`
- `proveedores`
- `ventas` y `venta_detalles`
- `compras`
- `sync_referencias` (para tracking)

### 3. Configurar contraseña de MySQL (si aplica)

Si tu WAMP tiene contraseña para root, edita `api/config/database.php`:
```php
private $password = "tu_contraseña";  // Cambiar si es necesario
```

### 4. Obtener IP del servidor

En tu PC con WAMP, abre **cmd** y ejecuta:
```cmd
ipconfig
```

Busca la línea:
```
Dirección IPv4: 192.168.1.50  ← Esta es la IP que usarás
```

---

## ⚙️ Configuración de Flutter

### 1. Configurar IP del servidor

Edita `lib/services/api_service.dart`:

```dart
// PARA MÓVIL (físico en WiFi):
static const String baseUrl = 'http://192.168.1.50/jcventas-api';
//                    ↑ Usa tu IP del paso anterior

// PARA EMULADOR ANDROID:
// static const String baseUrl = 'http://10.0.2.2/jcventas-api';

// PARA WINDOWS (misma PC):
// static const String baseUrl = 'http://localhost/jcventas-api';
```

### 2. Agregar la pantalla de sincronización

En tu `main.dart` o menú de navegación:

```dart
import 'screens/sync_screen.dart';

// En tu Navigator o menú:
ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SyncScreen()),
    );
  },
  child: const Text('Sincronizar'),
),
```

### 3. Ejecutar flutter pub get

```bash
flutter pub get
```

---

## 📱 Uso de la Sincronización

### Sincronizar TODO (todos los módulos)

Desde la **SyncScreen**, presiona el botón azul:
```
[Sincronizar TODO]
```

Esto sincronizará en orden:
1. ✅ Empleados
2. ✅ Productos
3. ✅ Clientes
4. ✅ Proveedores
5. ✅ Compras
6. ✅ Ventas

### Sincronizar un solo módulo

Presiona el botón del módulo específico:
- `Empleados` (naranja)
- `Productos` (verde)
- `Clientes` (azul)
- `Proveedores` (morado)
- `Compras` (turquesa)
- `Ventas` (rojo)

### Sincronización desde código

```dart
import 'services/services.dart';

// Sincronizar todo
final resultado = await SyncService.instance.sincronizarTodo();
print('Subidos: ${resultado.totalSubidos}');
print('Descargados: ${resultado.totalDescargados}');

// Sincronizar solo empleados
await SyncService.instance.sincronizarEmpleados();

// Sincronizar solo productos
await SyncService.instance.sincronizarProductos();

// Verificar conexión
final conectado = await ApiService.verificarConexion();
```

---

## 🔄 ¿Cómo funciona?

### Flujo de sincronización:

```
┌─────────────┐     HTTP POST      ┌─────────────┐
│  App Local  │ ───────────────────► │  Servidor   │
│  (SQLite)   │    Subir datos       │  (MySQL)    │
│             │                      │             │
│             │ ◄─────────────────── │             │
│             │    HTTP GET          │             │
│             │    Descargar datos   │             │
└─────────────┘                      └─────────────┘
```

### Reglas de sincronización:

| Módulo | Identificador único | Comportamiento |
|--------|---------------------|----------------|
| **Empleados** | Código (EMP-001) | Si existe: actualiza. Si no: crea. |
| **Productos** | Nombre | Si existe: actualiza precio/stock. Si no: crea. |
| **Clientes** | Documento (RUC/Cédula) | Si existe: omite. Si no: crea. |
| **Proveedores** | Email | Si existe: actualiza. Si no: crea. |
| **Compras** | Device ID + ID local | Siempre crea nueva (histórico). |
| **Ventas** | Device ID + ID local | Si existe: actualiza. Si no: crea. |

---

## 🛠️ Solución de Problemas

### "Sin conexión" / No conecta

1. **Verificar WAMP esté iniciado**
   - El ícono de WAMP debe estar **verde**
   - Probar en navegador: `http://localhost/jcventas-api/sync/ventas.php`

2. **Verificar IP correcta**
   - Desde tu móvil, abre navegador y prueba: `http://192.168.1.50` (tu IP)
   - Si no carga, revisa que estén en la misma red WiFi

3. **Firewall de Windows**
   - Abre "Windows Defender Firewall"
   - Permitir aplicación: `Apache HTTP Server` o `mysqld`
   - O desactivar temporalmente para probar

4. **WAMP en modo online**
   - Click en ícono WAMP → "Put Online"

### "Error 500" en PHP

1. Habilitar errores en `config/database.php`:
```php
error_reporting(E_ALL);
ini_set('display_errors', 1);
```

2. Verificar logs de Apache:
```
C:\wamp64\logs\apache_error.log
```

### Datos no aparecen en otro dispositivo

1. Verificar que ambos usen el **mismo servidor**
2. Verificar que el **device_id** sea diferente en cada dispositivo
3. Sincronizar primero el dispositivo A, luego el B

---

## 🏗️ Arquitectura

### Estructura de archivos:

```
jcventas/
├── api/                          # Servidor PHP
│   ├── config/database.php       # Conexión MySQL
│   └── sync/
│       ├── empleados.php         # CRUD empleados
│       ├── productos.php         # CRUD productos
│       ├── clientes.php          # CRUD clientes
│       ├── proveedores.php       # CRUD proveedores
│       ├── compras.php           # CRUD compras
│       └── ventas.php            # CRUD ventas
│
├── lib/
│   ├── services/
│   │   ├── api_service.dart      # Cliente HTTP
│   │   ├── sync_service.dart     # Lógica de sync
│   │   └── services.dart         # Exportaciones
│   │
│   ├── screens/
│   │   └── sync_screen.dart      # UI de sincronización
│   │
│   ├── database/
│   │   └── database_helper.dart  # SQLite local + métodos sync
│   │
│   └── models/                   # Tus modelos existentes
│
└── pubspec.yaml                  # + http: ^1.2.0
```

### Compilar para Windows

Para tener la app de escritorio:

```bash
flutter build windows --release
```

La app estará en:
```
build/windows/x64/runner/Release/jcventas.exe
```

---

## 📊 Endpoints API

### Empleados
```
POST /sync/empleados.php
GET  /sync/empleados.php
```

### Productos
```
POST /sync/productos.php
GET  /sync/productos.php
```

### Clientes
```
POST /sync/clientes.php
GET  /sync/clientes.php
```

### Proveedores
```
POST /sync/proveedores.php
GET  /sync/proveedores.php
```

### Compras
```
POST /sync/compras.php
GET  /sync/compras.php?device_id=X
```

### Ventas
```
POST /sync/ventas.php
GET  /sync/ventas.php?device_id=X&desde=2024-02-01
```

---

## 🔒 Seguridad (Opcional)

Para producción, agrega autenticación:

### 1. En PHP (`config/database.php`):
Agregar validación de API key

### 2. En Flutter (`api_service.dart`):
```dart
headers: {
  'Content-Type': 'application/json',
  'X-API-Key': 'tu_clave_secreta',
}
```

### 3. Usar HTTPS:
- Configurar SSL en WAMP
- Cambiar URLs a `https://`

---

## 💡 Mejores Prácticas

1. **Sincronizar antes de salir**: Siempre sincroniza antes de cerrar la app
2. **Verificar conexión**: La SyncScreen muestra si hay conexión antes de intentar
3. **Sincronización ordenada**: Empleados → Productos → Transacciones (ventas/compras)
4. **Resolución de conflictos**: El sistema prioriza los datos más recientes
5. **Backup**: El servidor MySQL actúa como backup central

---

## 🆘 Soporte

Si tienes problemas:

1. Revisa la consola de Flutter para errores detallados
2. Activa `debugPrint` en `api_service.dart`
3. Verifica logs de Apache en WAMP
4. Prueba los endpoints directamente en navegador

---

## 📝 Resumen de Comandos

```bash
# Instalar dependencias
flutter pub get

# Ejecutar en modo debug
flutter run

# Compilar para Windows
flutter build windows

# Compilar para Android
flutter build apk --release
```

---

**¡Listo!** Tu sistema de ventas ahora sincroniza entre móvil y Windows automáticamente.
