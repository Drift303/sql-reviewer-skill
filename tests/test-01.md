# Test 01: Caso Feliz (SQL de Producción Totalmente Conforme)

## Input
```sql
BEGIN TRANSACTION;

UPDATE cuentas_usuario AS u
SET u.estado_cuenta = 'SUSPENDIDA',
    u.fecha_actualizacion = NOW()
WHERE u.usuario_id = 45210
  AND u.es_eliminado = FALSE;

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
```

## Expected behavior
La skill debe evaluar la entrada sin generar ningún hallazgo de severidad `CRÍTICA` ni `ALTA`:
- Reconocer el bloque transaccional en modificaciones DML (`SEC-005` satisfecho).
- Validar el filtro acotado por clave primaria en el `UPDATE` (`SEC-002` satisfecho).
- Confirmar la lista explícita de proyección sin el comodín `SELECT *` (`PERF-001` satisfecho).
- Verificar que el filtro de fecha sea sargable sin envolver la columna en funciones (`PERF-003` satisfecho).
- Verificar la paginación acotada `LIMIT 50` (`PERF-002` satisfecho).
- Confirmar la comparación correcta con `IS NULL` (`CONV-001` satisfecho).
- Reportar el estado del Resumen Ejecutivo como: `APROBADO` con cero falsos positivos.

## Actual behavior
La skill evaluó todas las declaraciones. No se identificó ninguna violación de seguridad, rendimiento ni convenciones.

```markdown
# Reporte de Revisión de Código SQL
## Resumen Ejecutivo
- Total de Hallazgos: 0
- Crítica: 0 | Alta: 0 | Media: 0 | Baja: 0 | Info: 0
- Estado Final: APROBADO
```

## Pass / Fail
PASSED

## Problem detected
Ninguno. La skill distinguió correctamente los patrones de SQL conformes para producción sin generar falsos positivos.

## Modification made to the skill
Ninguna modificación requerida para el Test 01.
