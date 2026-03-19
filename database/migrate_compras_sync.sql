-- ============================================================
-- MIGRACIÓN: Agregar columnas de sincronización a tabla compras
-- Descripción: Agrega device_id y local_id para rastrear cambios
--              desde dispositivos móviles/desktop
-- Fecha: 2026-03-06
-- ============================================================

USE jcventas;

-- Verificar si las columnas ya existen antes de crearlas
ALTER TABLE compras
ADD COLUMN IF NOT EXISTS device_id VARCHAR(255) NULL COMMENT 'ID del dispositivo que creo la compra',
ADD COLUMN IF NOT EXISTS local_id INT NULL COMMENT 'ID local del dispositivo';

-- Crear índice único si no existe
ALTER TABLE compras
ADD UNIQUE KEY IF NOT EXISTS uk_device_local (device_id, local_id);

-- Crear índice para device_id si no existe
ALTER TABLE compras
ADD INDEX IF NOT EXISTS idx_device_id (device_id);

-- También agregar las columnas a tabla ventas si falta
ALTER TABLE ventas
ADD COLUMN IF NOT EXISTS device_id VARCHAR(255) NULL COMMENT 'ID del dispositivo que creo la venta',
ADD COLUMN IF NOT EXISTS local_id INT NULL COMMENT 'ID local del dispositivo';

-- Crear índice único para ventas si no existe
ALTER TABLE ventas
ADD UNIQUE KEY IF NOT EXISTS uk_device_local_venta (device_id, local_id);

-- Crear índice para device_id en ventas si no existe
ALTER TABLE ventas
ADD INDEX IF NOT EXISTS idx_device_id_venta (device_id);

SELECT 'Migración completada exitosamente!' AS mensaje;

