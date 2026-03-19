# JC VENTAS API - Instrucciones de Instalación

## Requisitos

- WAMP Server instalado y funcionando
- PHP 7.4 o superior
- MariaDB/MySQL 5.7 o superior
- Extensiones PDO y PDO_MySQL habilitadas

## Instalación

### 1. Copiar archivos API

Copia la carpeta `api/` al directorio `www` de tu instalación WAMP:

```
C:\wamp64\www\jcventas\api\
```

### 2. Crear la base de datos

1. Abre phpMyAdmin (http://localhost/phpmyadmin)
2. Ve a la pestaña "SQL"
3. Copia y pega el contenido de `api/database.sql`
4. Haz clic en "Continuar" o "Go"

La base de datos `jcventas` se creará automáticamente con todas las tablas.

### 3. Configurar la conexión (Opcional)

Si tu WAMP tiene contraseña para root, edita `api/config.php`:

```php
define('DB_USER', 'root');
define('DB_PASS', 'tu_contraseña');  // Cambiar si es necesario
```

### 4. Verificar instalación

Abre tu navegador y visita:

```
http://localhost/jcventas/api/
```

Deberías ver una página con información de la API y los endpoints disponibles.

### 5. Verificar conexión con base de datos

```
http://localhost/jcventas/api/verificar.php
```

Debería devolver un JSON con:
```json
{
  "success": true,
  "data": {
    "api_version": "1.0.0",
    "database": "jcventas",
    "test_connection": true
  }
}
```

## Endpoints de la API

### Empleados
- `GET /api/empleados.php` - Listar empleados
- `GET /api/empleados.php?id=1` - Obtener empleado específico
- `POST /api/empleados.php` - Crear empleado
- `PUT /api/empleados.php` - Actualizar empleado
- `DELETE /api/empleados.php?id=1` - Desactivar empleado

### Productos
- `GET /api/productos.php` - Listar productos
- `GET /api/productos.php?stock_bajo=1` - Productos con stock bajo
- `POST /api/productos.php` - Crear producto
- `PUT /api/productos.php` - Actualizar producto
- `DELETE /api/productos.php?id=1` - Eliminar producto

### Clientes
- `GET /api/clientes.php` - Listar clientes
- `POST /api/clientes.php` - Crear cliente
- `PUT /api/clientes.php` - Actualizar cliente
- `DELETE /api/clientes.php?id=1` - Desactivar cliente

### Proveedores
- `GET /api/proveedores.php` - Listar proveedores
- `POST /api/proveedores.php` - Crear proveedor
- `PUT /api/proveedores.php` - Actualizar proveedor
- `DELETE /api/proveedores.php?id=1` - Desactivar proveedor

### Ventas
- `GET /api/ventas.php` - Listar ventas
- `GET /api/ventas.php?empleado_id=1&fecha_desde=2024-01-01` - Filtrar ventas
- `POST /api/ventas.php` - Crear venta con detalles

### Compras
- `GET /api/compras.php` - Listar compras
- `POST /api/compras.php` - Crear compra con detalles
- `PUT /api/compras.php` - Actualizar estado de compra

## Ejemplos de uso

### Crear un empleado (POST)
```bash
curl -X POST http://localhost/jcventas/api/empleados.php \
  -H "Content-Type: application/json" \
  -H "X-Device-ID: device-123" \
  -d '{
    "codigo": "EMP-001",
    "nombre": "Juan Pérez",
    "telefono": "555-0101",
    "cargo": "Vendedor"
  }'
```

### Crear una venta (POST)
```bash
curl -X POST http://localhost/jcventas/api/ventas.php \
  -H "Content-Type: application/json" \
  -H "X-Device-ID: device-123" \
  -d '{
    "fecha": "2024-03-06 14:30:00",
    "empleado_id": 1,
    "gastos": 50.00,
    "salario": 200.00,
    "total_ventas": 1500.00,
    "total_neto": 1250.00,
    "notas": "Venta del día",
    "detalles": [
      {
        "producto_id": 1,
        "stock_inicial": 50,
        "stock_final": 45,
        "cantidad_vendida": 5,
        "precio_venta": 100.00,
        "subtotal": 500.00
      }
    ]
  }'
```

## Estructura de la Base de Datos

### Tablas principales:
- **empleados** - Personal de la empresa
- **productos** - Inventario con stock y precios
- **clientes** - Base de datos de clientes
- **proveedores** - Proveedores y contactos
- **ventas** - Cierres de venta (encabezado)
- **venta_detalles** - Productos vendidos en cada cierre
- **compras** - Compras a proveedores (encabezado)
- **compra_detalles** - Productos de cada compra
- **sync_referencias** - Registro de sincronización

## Solución de Problemas

### Error de conexión a base de datos
1. Verificar que WAMP esté iniciado (icono verde en bandeja)
2. Verificar credenciales en `config.php`
3. Verificar que la base de datos `jcventas` exista en phpMyAdmin

### Error CORS
La API incluye headers CORS para desarrollo. En producción, configura los orígenes permitidos en `config.php`.

### Errores 404
Verificar que los archivos estén en:
```
C:\wamp64\www\jcventas\api\
```

Y acceder mediante:
```
http://localhost/jcventas/api/
```

## Seguridad (Producción)

Para producción, considera:

1. Cambiar `DEBUG_MODE` a `false` en `config.php`
2. Configurar autenticación (tokens JWT o API keys)
3. Restringir CORS a dominios específicos
4. Usar HTTPS
5. Implementar rate limiting
6. Sanitizar todas las entradas de usuario

## Soporte

Para reportar problemas o solicitar características, contacta al equipo de desarrollo.
