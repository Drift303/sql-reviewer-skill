-- Script SQL de Producción Conforme a las Reglas (Caso Feliz)
-- Motor Objetivo: PostgreSQL / ANSI SQL Estándar

BEGIN TRANSACTION;

-- Actualización parametrizada y acotada con columnas calificadas
UPDATE cuentas_usuario AS u
SET u.estado_cuenta = 'SUSPENDIDA',
    u.fecha_actualizacion = NOW()
WHERE u.usuario_id = 45210
  AND u.es_eliminado = FALSE;

-- Inserción acotada con lista explícita de columnas
INSERT INTO bitacora_auditoria (
    nombre_entidad,
    entidad_id,
    tipo_accion,
    realizado_por_usuario_id,
    fecha_creacion
) VALUES (
    'cuentas_usuario',
    45210,
    'SUSPENSION_DE_CUENTA',
    1002,
    NOW()
);

COMMIT;

-- Consulta de Producción: Filtro de fecha sargable, columnas calificadas, paginación explícita
SELECT 
    p.pedido_id,
    p.fecha_pedido,
    p.monto_total,
    c.cliente_id,
    c.nombre_empresa
FROM pedidos AS p
INNER JOIN clientes AS c ON p.cliente_id = c.cliente_id
WHERE p.fecha_pedido >= '2024-01-01 00:00:00'
  AND p.fecha_pedido < '2025-01-01 00:00:00'
  AND p.estado_pedido = 'COMPLETADO'
  AND p.fecha_cancelacion IS NULL
ORDER BY p.fecha_pedido DESC
LIMIT 50 OFFSET 0;
