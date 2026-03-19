-- ============================================
-- JCVENTAS - Base de Datos Completa
-- MySQL / MariaDB para WAMP Server
-- ============================================

-- Crear base de datos
CREATE DATABASE IF NOT EXISTS jcventas 
    CHARACTER SET utf8mb4 
    COLLATE utf8mb4_unicode_ci;

USE jcventas;

-- ============================================
-- TABLA: PRODUCTOS
-- ============================================
DROP TABLE IF EXISTS productos;
CREATE TABLE productos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(200) NOT NULL,
    imagen VARCHAR(500) DEFAULT NULL,
    um VARCHAR(20) DEFAULT 'UND',
    precio_compra DECIMAL(10,2) DEFAULT 0.00,
    precio_venta DECIMAL(10,2) DEFAULT 0.00,
    stock INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TABLA: EMPLEADOS
-- ============================================
DROP TABLE IF EXISTS empleados;
CREATE TABLE empleados (
    id INT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(50) NOT NULL UNIQUE,
    nombre VARCHAR(200) NOT NULL,
    imagen VARCHAR(500) DEFAULT NULL,
    telefono VARCHAR(50) DEFAULT NULL,
    direccion VARCHAR(300) DEFAULT NULL,
    ubicacion VARCHAR(200) DEFAULT NULL,
    cargo VARCHAR(100) DEFAULT NULL,
    activo TINYINT(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_activo (activo),
    INDEX idx_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TABLA: CLIENTES
-- ============================================
DROP TABLE IF EXISTS clientes;
CREATE TABLE clientes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    uuid VARCHAR(36) UNIQUE NULL,
    nombre VARCHAR(200) NOT NULL,
    telefono VARCHAR(50) DEFAULT NULL,
    email VARCHAR(150) DEFAULT NULL,
    direccion VARCHAR(300) DEFAULT NULL,
    documento VARCHAR(50) DEFAULT NULL,
    tipo_documento VARCHAR(20) DEFAULT NULL,
    estado VARCHAR(20) DEFAULT 'Activo',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_nombre (nombre),
    INDEX idx_documento (documento)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TABLA: PROVEEDORES
-- ============================================
DROP TABLE IF EXISTS proveedores;
CREATE TABLE proveedores (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(200) NOT NULL,
    contacto VARCHAR(200) DEFAULT NULL,
    telefono VARCHAR(50) DEFAULT NULL,
    email VARCHAR(150) DEFAULT NULL,
    direccion VARCHAR(300) DEFAULT NULL,
    productos TEXT DEFAULT NULL,
    estado VARCHAR(20) DEFAULT 'Activo',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_nombre (nombre),
    INDEX idx_estado (estado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TABLA: VENTAS (Cabecera)
-- ============================================
DROP TABLE IF EXISTS ventas;
CREATE TABLE ventas (
    id INT AUTO_INCREMENT PRIMARY KEY,
    fecha DATE NOT NULL,
    empleado_id INT DEFAULT NULL,
    gastos DECIMAL(10,2) DEFAULT 0.00,
    salario DECIMAL(10,2) DEFAULT 0.00,
    total_ventas DECIMAL(12,2) DEFAULT 0.00,
    total_neto DECIMAL(12,2) DEFAULT 0.00,
    notas TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_fecha (fecha),
    INDEX idx_empleado (empleado_id),
    FOREIGN KEY (empleado_id) REFERENCES empleados(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TABLA: VENTA_DETALLES
-- ============================================
DROP TABLE IF EXISTS venta_detalles;
CREATE TABLE venta_detalles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    venta_id INT NOT NULL,
    producto_id INT NOT NULL,
    stock_inicial INT NOT NULL,
    stock_final INT NOT NULL,
    cantidad_vendida INT NOT NULL,
    precio_venta DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(12,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_venta (venta_id),
    INDEX idx_producto (producto_id),
    FOREIGN KEY (venta_id) REFERENCES ventas(id) ON DELETE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TABLA: COMPRAS (Cabecera)
-- ============================================
DROP TABLE IF EXISTS compras;
CREATE TABLE compras (
    id INT AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(50) NOT NULL UNIQUE,
    proveedor_id INT DEFAULT NULL,
    fecha DATE NOT NULL,
    total DECIMAL(12,2) DEFAULT 0.00,
    estado VARCHAR(20) DEFAULT 'Pendiente',
    notas TEXT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_codigo (codigo),
    INDEX idx_fecha (fecha),
    INDEX idx_proveedor (proveedor_id),
    FOREIGN KEY (proveedor_id) REFERENCES proveedores(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- TABLA: COMPRA_DETALLES
-- ============================================
DROP TABLE IF EXISTS compra_detalles;
CREATE TABLE compra_detalles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    compra_id INT NOT NULL,
    producto_id INT NOT NULL,
    cantidad INT NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_compra (compra_id),
    INDEX idx_producto (producto_id),
    FOREIGN KEY (compra_id) REFERENCES compras(id) ON DELETE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================
-- DATOS DE PRUEBA
-- ============================================

-- Empleados de ejemplo
INSERT INTO empleados (codigo, nombre, telefono, cargo, activo) VALUES
('EMP001', 'Administrador', '999999999', 'Administrador', 1),
('EMP002', 'Juan Pérez', '987654321', 'Vendedor', 1),
('EMP003', 'María García', '912345678', 'Vendedor', 1);

-- Productos de ejemplo
INSERT INTO productos (nombre, um, precio_compra, precio_venta, stock) VALUES
('Coca Cola 500ml', 'UND', 2.50, 3.50, 100),
('Pepsi 500ml', 'UND', 2.50, 3.50, 80),
('Galletas Oreo', 'UND', 1.80, 2.50, 150),
('Arroz 1kg', 'UND', 3.00, 4.50, 200),
('Azúcar 1kg', 'UND', 2.80, 4.00, 180);

-- Clientes de ejemplo
INSERT INTO clientes (nombre, telefono, email, direccion, estado) VALUES
('Cliente General', '999888777', 'cliente@email.com', 'Dirección default', 'Activo'),
('Empresa ABC S.A.C.', '955555555', 'contacto@abc.com', 'Av. Principal 123', 'Activo'),
('José López', '987123456', 'jose@email.com', 'Calle Lima 456', 'Activo');

-- Proveedores de ejemplo
INSERT INTO proveedores (nombre, contacto, telefono, email, estado) VALUES
('Distribuidora ABC', 'Carlos Ruiz', '987123456', 'ventas@abc.com', 'Activo'),
('Proveedores del Norte', 'Ana Torres', '912345678', 'contacto@pdn.com', 'Activo'),
('Importaciones XYZ', 'Luis Martínez', '956789123', 'import@xyz.com', 'Activo');

SELECT 'Base de datos jcventas creada exitosamente!' AS mensaje;
