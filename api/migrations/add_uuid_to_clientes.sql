-- ============================================
-- MIGRACIÓN: Agregar UUID a tabla clientes
-- Fecha: 2026-02-22
-- Propósito: Evitar duplicados al sincronizar
-- ============================================

-- Agregar columna uuid a la tabla clientes
ALTER TABLE clientes ADD COLUMN uuid VARCHAR(36) UNIQUE NULL;

-- Crear índice para búsquedas rápidas por UUID
CREATE INDEX idx_clientes_uuid ON clientes(uuid);

-- Opcional: Generar UUIDs para clientes existentes que no tengan
-- Esto requiere un script PHP o manual update
-- UPDATE clientes SET uuid = UUID() WHERE uuid IS NULL;
