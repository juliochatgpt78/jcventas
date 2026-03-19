-- ============================================
-- MIGRACIÓN: Agregar columnas faltantes a la tabla productos
-- Ejecutar esto en phpMyAdmin si la sincronización falla
-- ============================================

USE jcventas;

-- Agregar columna device_id si no existe
ALTER TABLE productos 
ADD COLUMN IF NOT EXISTS device_id VARCHAR(50) AFTER updated_at;

-- Agregar columna uuid si no existe  
ALTER TABLE productos
ADD COLUMN IF NOT EXISTS uuid VARCHAR(36) UNIQUE AFTER device_id;

-- Verificar que las columnas se agregaron
DESCRIBE productos;
