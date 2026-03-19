-- ============================================
-- JC VENTAS - Base de datos MariaDB/MySQL
-- Para WAMP Server
-- ============================================

CREATE DATABASE IF NOT EXISTS jcventas CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE jcventas;

-- ============================================
-- TABLA: EMPLEADOS
-- ============================================
CREATE TABLE empleados (
    id INT PRIMARY KEY AUTO_INCREMENT,
    codigo VARCHAR(20) UNIQUE NOT NULL,
    imagen VARCHAR(255),
    nombre VARCHAR(100) NOT NULL,
    telefono VARCHAR(20),
    direccion TEXT,
    ubicacion VARCHAR(100),
    cargo VARCHAR(50),
    activo TINYINT NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    device_id VARCHAR(50),
    uuid VARCHAR(36) UNIQUE
) ENGINE=InnoDB;

-- ============================================
-- TABLA: PRODUCTOS
-- ============================================
CREATE TABLE productos (
    id INT PRIMARY KEY AUTO_INCREMENT,
    imagen VARCHAR(255),
    nombre VARCHAR(150) NOT NULL,
    um VARCHAR(10) DEFAULT 'UND',
    precio_compra DECIMAL(10,2) DEFAULT 0,
    precio_venta DECIMAL(10,2) DEFAULT 0,
    stock INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    device_id VARCHAR(50),
    uuid VARCHAR(36) UNIQUE
) ENGINE=InnoDB;

-- ============================================
-- TABLA: PROVEEDORES
-- ============================================
CREATE TABLE proveedores (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nombre VARCHAR(150) NOT NULL,
    contacto VARCHAR(100),
    telefono VARCHAR(20),
    email VARCHAR(100),
    direccion TEXT,
    productos TEXT,
    estado VARCHAR(20) DEFAULT 'Activo',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    device_id VARCHAR(50),
    uuid VARCHAR(36) UNIQUE
) ENGINE=InnoDB;

-- ============================================
-- TABLA: CLIENTES
-- ============================================
CREATE TABLE clientes (
    id INT PRIMARY KEY AUTO_INCREMENT,
    uuid VARCHAR(36) UNIQUE,
    nombre VARCHAR(150) NOT NULL,
    telefono VARCHAR(20),
    email VARCHAR(100),
    direccion TEXT,
    documento VARCHAR(20),
    tipo_documento VARCHAR(20),
    estado VARCHAR(20) DEFAULT 'Activo',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    device_id VARCHAR(50)
) ENGINE=InnoDB;

-- ============================================
-- TABLA: COMPRAS
-- ============================================
CREATE TABLE compras (
    id INT PRIMARY KEY AUTO_INCREMENT,
    codigo VARCHAR(20) UNIQUE NOT NULL,
    proveedor_id INT,
    fecha DATETIME NOT NULL,
    total DECIMAL(12,2) DEFAULT 0,
    estado VARCHAR(20) DEFAULT 'Pendiente',
    notas TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    device_id VARCHAR(50),
    uuid VARCHAR(36) UNIQUE,
    FOREIGN KEY (proveedor_id) REFERENCES proveedores(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================
-- TABLA: DETALLE DE COMPRAS
-- ============================================
CREATE TABLE compra_detalles (
    id INT PRIMARY KEY AUTO_INCREMENT,
    compra_id INT NOT NULL,
    producto_id INT NOT NULL,
    cantidad INT NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (compra_id) REFERENCES compras(id) ON DELETE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id)
) ENGINE=InnoDB;

-- ============================================
-- TABLA: VENTAS (CIERRES)
-- ============================================
CREATE TABLE ventas (
    id INT PRIMARY KEY AUTO_INCREMENT,
    fecha DATETIME NOT NULL,
    empleado_id INT,
    gastos DECIMAL(10,2) DEFAULT 0,
    salario DECIMAL(10,2) DEFAULT 0,
    total_ventas DECIMAL(12,2) DEFAULT 0,
    total_neto DECIMAL(12,2) DEFAULT 0,
    notas TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    device_id VARCHAR(50),
    uuid VARCHAR(36) UNIQUE,
    FOREIGN KEY (empleado_id) REFERENCES empleados(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================
-- TABLA: DETALLE DE VENTAS
-- ============================================
CREATE TABLE venta_detalles (
    id INT PRIMARY KEY AUTO_INCREMENT,
    venta_id INT NOT NULL,
    producto_id INT NOT NULL,
    stock_inicial INT NOT NULL,
    stock_final INT NOT NULL,
    cantidad_vendida INT NOT NULL,
    precio_venta DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (venta_id) REFERENCES ventas(id) ON DELETE CASCADE,
    FOREIGN KEY (producto_id) REFERENCES productos(id)
) ENGINE=InnoDB;

-- ============================================
-- TABLA: SINCRONIZACIÓN
-- ============================================
CREATE TABLE sync_referencias (
    id INT PRIMARY KEY AUTO_INCREMENT,
    tabla VARCHAR(30) NOT NULL,
    local_id INT NOT NULL,
    server_id INT,
    device_id VARCHAR(50),
    fecha_sync TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_tabla_local (tabla, local_id),
    INDEX idx_device (device_id)
) ENGINE=InnoDB;

-- ============================================
-- DATOS DE EJEMPLO (Opcional)
-- ============================================
-- Descomenta las siguientes líneas si quieres datos de prueba

/*
INSERT INTO empleados (codigo, nombre, telefono, cargo, activo) VALUES
('EMP-001', 'Juan Pérez', '555-0101', 'Vendedor', 1),
('EMP-002', 'María García', '555-0102', 'Vendedor', 1),
('EMP-003', 'Carlos López', '555-0103', 'Administrador', 1);

INSERT INTO productos (nombre, um, precio_compra, precio_venta, stock) VALUES
('Producto A', 'UND', 50.00, 100.00, 50),
('Producto B', 'UND', 80.00, 200.00, 30),
('Producto C', 'UND', 60.00, 150.00, 20);

INSERT INTO proveedores (nombre, contacto, telefono, email) VALUES
('Proveedor Principal', 'Juan Proveedor', '555-0201', 'proveedor@ejemplo.com'),
('Distribuidora ABC', 'María Distribuidora', '555-0202', 'abc@ejemplo.com');
*/
