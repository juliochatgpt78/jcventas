-- ============================================================
-- BASE DE DATOS: jcventas_db
-- DESCRIPCION: Sistema de gestion de ventas, compras, empleados, productos y proveedores
-- MOTOR: MySQL / MariaDB (WAMP Server)
-- ============================================================

-- Eliminar base de datos si existe (opcional - usar con precaucion)
-- DROP DATABASE IF EXISTS jcventas_db;

-- Crear la base de datos
CREATE DATABASE IF NOT EXISTS jcventas_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE jcventas_db;

-- ============================================================
-- TABLA: PRODUCTOS
-- ============================================================
CREATE TABLE IF NOT EXISTS productos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    imagen VARCHAR(500) NULL COMMENT 'Ruta o URL de la imagen del producto',
    nombre VARCHAR(200) NOT NULL COMMENT 'Nombre del producto',
    um VARCHAR(20) DEFAULT 'UND' COMMENT 'Unidad de medida (UND, KG, LT, etc.)',
    precio_compra DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Precio de compra del producto',
    precio_venta DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Precio de venta al publico',
    stock INT DEFAULT 0 COMMENT 'Cantidad disponible en inventario',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_nombre (nombre),
    INDEX idx_stock (stock)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Catalogo de productos con inventario y precios';

-- ============================================================
-- TABLA: EMPLEADOS
-- ============================================================
CREATE TABLE IF NOT EXISTS empleados (
    id INT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(50) NOT NULL COMMENT 'Codigo unico de empleado',
    imagen VARCHAR(500) NULL COMMENT 'Ruta o URL de la foto del empleado',
    nombre VARCHAR(200) NOT NULL COMMENT 'Nombre completo del empleado',
    telefono VARCHAR(50) NULL COMMENT 'Numero de telefono',
    direccion VARCHAR(300) NULL COMMENT 'Direccion residencial',
    ubicacion VARCHAR(200) NULL COMMENT 'Ubicacion geografica o zona',
    cargo VARCHAR(100) NULL COMMENT 'Puesto o cargo del empleado',
    activo TINYINT(1) DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    UNIQUE KEY uk_codigo (codigo),
    INDEX idx_nombre (nombre),
    INDEX idx_activo (activo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Registro de empleados del sistema';

-- ============================================================
-- TABLA: CLIENTES
-- ============================================================
CREATE TABLE IF NOT EXISTS clientes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    server_id INT NULL COMMENT 'ID sincronizado con servidor remoto si aplica',
    uuid VARCHAR(36) UNIQUE NULL COMMENT 'UUID generado en el cliente para identificacion unica',
    nombre VARCHAR(200) NOT NULL COMMENT 'Nombre o razon social del cliente',
    telefono VARCHAR(50) NULL COMMENT 'Numero de contacto',
    email VARCHAR(150) NULL COMMENT 'Correo electronico',
    direccion VARCHAR(300) NULL COMMENT 'Direccion del cliente',
    documento VARCHAR(50) NULL COMMENT 'Numero de documento (DNI, RUC, etc.)',
    tipo_documento VARCHAR(20) NULL COMMENT 'Tipo: DNI, RUC, Pasaporte, etc.',
    estado VARCHAR(20) DEFAULT 'Activo' COMMENT 'Activo, Inactivo, Bloqueado',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_nombre (nombre),
    INDEX idx_documento (documento),
    INDEX idx_estado (estado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Catalogo de clientes registrados';

-- ============================================================
-- TABLA: PROVEEDORES
-- ============================================================
CREATE TABLE IF NOT EXISTS proveedores (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(200) NOT NULL COMMENT 'Nombre del proveedor o empresa',
    contacto VARCHAR(200) NULL COMMENT 'Nombre de la persona de contacto',
    telefono VARCHAR(50) NULL COMMENT 'Telefono del proveedor',
    email VARCHAR(150) NULL COMMENT 'Correo electronico de contacto',
    direccion VARCHAR(300) NULL COMMENT 'Direccion fiscal o de oficina',
    productos TEXT NULL COMMENT 'Descripcion de productos que suministra',
    estado VARCHAR(20) DEFAULT 'Activo' COMMENT 'Activo, Inactivo, Suspendido',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_nombre (nombre),
    INDEX idx_estado (estado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Proveedores y suministradores de productos';

-- ============================================================
-- TABLA: VENTAS (Cabecera)
-- ============================================================
CREATE TABLE IF NOT EXISTS ventas (
    id INT AUTO_INCREMENT PRIMARY KEY,
    fecha DATE NOT NULL COMMENT 'Fecha de la venta',
    empleado_id INT NULL COMMENT 'Empleado responsable de la venta',
    gastos DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Gastos operativos del dia',
    salario DECIMAL(10, 2) DEFAULT 0.00 COMMENT 'Salario pagado al empleado',
    total_ventas DECIMAL(12, 2) DEFAULT 0.00 COMMENT 'Total vendido en el dia',
    total_neto DECIMAL(12, 2) DEFAULT 0.00 COMMENT 'Total neto despues de gastos y salario',
    notas TEXT NULL COMMENT 'Observaciones o notas adicionales',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (empleado_id) REFERENCES empleados(id) ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_fecha (fecha),
    INDEX idx_empleado (empleado_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Registro de ventas diarias por empleado';

-- ============================================================
-- TABLA: VENTA_DETALLES (Lineas de venta)
-- ============================================================
CREATE TABLE IF NOT EXISTS venta_detalles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    venta_id INT NOT NULL COMMENT 'Referencia a la venta principal',
    producto_id INT NOT NULL COMMENT 'Producto vendido',
    stock_inicial INT NOT NULL COMMENT 'Stock al inicio del dia',
    stock_final INT NOT NULL COMMENT 'Stock al final del dia',
    cantidad_vendida INT NOT NULL COMMENT 'Cantidad real vendida',
    precio_venta DECIMAL(10, 2) NOT NULL COMMENT 'Precio de venta aplicado',
    subtotal DECIMAL(12, 2) NOT NULL COMMENT 'cantidad_vendida * precio_venta',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (venta_id) REFERENCES ventas(id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE RESTRICT ON UPDATE CASCADE,
    INDEX idx_venta (venta_id),
    INDEX idx_producto (producto_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Detalle de productos vendidos en cada venta';

-- ============================================================
-- TABLA: COMPRAS (Cabecera)
-- ============================================================
CREATE TABLE IF NOT EXISTS compras (
    id INT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(50) NOT NULL COMMENT 'Codigo unico de la orden de compra',
    proveedor_id INT NULL COMMENT 'Proveedor al que se realiza la compra',
    fecha DATE NOT NULL COMMENT 'Fecha de la compra',
    total DECIMAL(12, 2) DEFAULT 0.00 COMMENT 'Total de la orden de compra',
    estado VARCHAR(20) DEFAULT 'Pendiente' COMMENT 'Pendiente, Recibida, Cancelada',
    notas TEXT NULL COMMENT 'Observaciones de la compra',
    device_id VARCHAR(255) NULL COMMENT 'ID del dispositivo que creo la compra (para sincronización)',
    local_id INT NULL COMMENT 'ID local del dispositivo (para sincronización)',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    UNIQUE KEY uk_codigo (codigo),
    UNIQUE KEY uk_device_local (device_id, local_id),
    FOREIGN KEY (proveedor_id) REFERENCES proveedores(id) ON DELETE SET NULL ON UPDATE CASCADE,
    INDEX idx_codigo (codigo),
    INDEX idx_fecha (fecha),
    INDEX idx_proveedor (proveedor_id),
    INDEX idx_estado (estado),
    INDEX idx_device_id (device_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Ordenes de compra a proveedores';

-- ============================================================
-- TABLA: COMPRA_DETALLES (Lineas de compra)
-- ============================================================
CREATE TABLE IF NOT EXISTS compra_detalles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    compra_id INT NOT NULL COMMENT 'Referencia a la compra principal',
    producto_id INT NOT NULL COMMENT 'Producto adquirido',
    cantidad INT NOT NULL COMMENT 'Cantidad comprada',
    precio DECIMAL(10, 2) NOT NULL COMMENT 'Precio de compra unitario',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (compra_id) REFERENCES compras(id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE RESTRICT ON UPDATE CASCADE,
    INDEX idx_compra (compra_id),
    INDEX idx_producto (producto_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
COMMENT='Detalle de productos en cada orden de compra';

-- ============================================================
-- DATOS INICIALES DE PRUEBA (Opcional)
-- ============================================================

-- Insertar empleados de ejemplo
INSERT INTO empleados (codigo, nombre, telefono, cargo, activo) VALUES
('EMP001', 'Administrador', '999999999', 'Administrador', 1),
('EMP002', 'Juan Perez', '987654321', 'Vendedor', 1),
('EMP003', 'Maria Garcia', '912345678', 'Vendedor', 1);

-- Insertar categorias de productos iniciales (ejemplo)
INSERT INTO productos (nombre, um, precio_compra, precio_venta, stock) VALUES
('Producto de Ejemplo 1', 'UND', 10.00, 15.00, 100),
('Producto de Ejemplo 2', 'UND', 25.00, 35.00, 50),
('Producto de Ejemplo 3', 'KG', 8.50, 12.00, 200);

-- Insertar proveedores de ejemplo
INSERT INTO proveedores (nombre, contacto, telefono, email, estado) VALUES
('Proveedor Principal S.A.C.', 'Carlos Ruiz', '987123456', 'contacto@proveedor.com', 'Activo'),
('Distribuidora del Norte', 'Ana Torres', '912345678', 'ventas@distribuidora.com', 'Activo');

-- Insertar clientes de ejemplo
INSERT INTO clientes (nombre, telefono, email, direccion, estado) VALUES
('Cliente General', '999888777', 'cliente@email.com', 'Direccion default', 'Activo'),
('Empresa ABC S.A.C.', '955555555', 'contacto@abc.com', 'Av. Principal 123', 'Activo');

-- ============================================================
-- VISTAS UTILES (Opcional)
-- ============================================================

-- Vista de ventas resumidas por empleado y fecha
CREATE OR REPLACE VIEW vista_ventas_resumen AS
SELECT 
    v.id,
    v.fecha,
    e.nombre AS empleado_nombre,
    v.gastos,
    v.salario,
    v.total_ventas,
    v.total_neto,
    COUNT(vd.id) AS total_productos_vendidos,
    SUM(vd.cantidad_vendida) AS total_unidades_vendidas
FROM ventas v
LEFT JOIN empleados e ON v.empleado_id = e.id
LEFT JOIN venta_detalles vd ON v.id = vd.venta_id
GROUP BY v.id, v.fecha, e.nombre, v.gastos, v.salario, v.total_ventas, v.total_neto
ORDER BY v.fecha DESC;

-- Vista de inventario actual con valoracion
CREATE OR REPLACE VIEW vista_inventario_valorado AS
SELECT 
    p.id,
    p.nombre,
    p.um,
    p.stock,
    p.precio_compra,
    p.precio_venta,
    p.stock * p.precio_compra AS valor_inventario_costo,
    p.stock * p.precio_venta AS valor_inventario_venta,
    (p.precio_venta - p.precio_compra) AS margen_unitario,
    CASE 
        WHEN p.precio_compra > 0 THEN ((p.precio_venta - p.precio_compra) / p.precio_compra * 100)
        ELSE 0 
    END AS porcentaje_margen
FROM productos p;

-- ============================================================
-- FIN DEL SCRIPT
-- ============================================================
SELECT 'Base de datos jcventas_db creada exitosamente!' AS mensaje;
