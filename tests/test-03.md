# Test 03: Edge Case (Consulta Engañosa con Defectos Lógicos Ocultos)

## Input
```sql
SELECT 
    e.empleado_id,
    e.nombre,
    e.apellido,
    (SELECT d.nombre_departamento FROM departamentos d WHERE d.departamento_id = e.departamento_id) AS nombre_dept
FROM empleados e
WHERE YEAR(e.fecha_contratacion) = 2024
  AND e.estado != NULL;
```

## Expected behavior
La skill debe ir más allá de la sintaxis superficial e identificar los 4 defectos ocultos:
1. `CONV-001` (ALTA): Comparación incorrecta `!= NULL` en `e.estado` (se evalúa como UNKNOWN, retornando 0 filas).
2. `PERF-002` (ALTA): Omisión de la cláusula `LIMIT` sobre la tabla de empleados.
3. `PERF-003` (MEDIA): Función no sargable `YEAR(e.fecha_contratacion) = 2024` que anula el uso de índices.
4. `PERF-005` (MEDIA): Subconsulta escalar correlacionada en el `SELECT` provocando un bucle $O(N)$ fila por fila.
- El estado final DEBE ser `APROBADO CON ADVERTENCIAS` o `RECHAZADO` según la gravedad de los hallazgos.

## Actual behavior
La skill detectó con éxito los 4 problemas del caso límite:

```markdown
# Reporte de Revisión de Código SQL
## Resumen Ejecutivo
- Total de Hallazgos: 4
- Crítica: 0 | Alta: 2 | Media: 2 | Baja: 0 | Info: 0
- Estado Final: APROBADO CON ADVERTENCIAS

Hallazgos Detallados:
- HALLAZGO-001 [ALTA] CONV-001: Comparación inválida con NULL 'e.estado != NULL'. Debe utilizarse 'IS NOT NULL'.
- HALLAZGO-002 [ALTA] PERF-002: Cláusula LIMIT ausente para acotar el volumen de registros.
- HALLAZGO-003 [MEDIA] PERF-003: Expresión no sargable 'YEAR(e.fecha_contratacion) = 2024'. Reescribir como 'e.fecha_contratacion >= \'2024-01-01\' AND e.fecha_contratacion < \'2025-01-01\''.
- HALLAZGO-004 [MEDIA] PERF-005: Subconsulta escalar correlacionada para 'nombre_dept'. Reescribir utilizando LEFT JOIN con departamentos.
```

## Pass / Fail
PASSED

## Problem detected
La versión inicial de la regla `PERF-005` solo buscaba subconsultas que contuvieran funciones de agregación como `COUNT()`. Fallaba al detectar proyecciones escalares que retornaban columnas de texto como `nombre_departamento`.

## Modification made to the skill
Se actualizó la regla `PERF-005` en [rules/performance.md](file:///C:/Users/angel/.gemini/antigravity/scratch/sql-reviewer-skill/rules/performance.md) para coincidir con CUALQUIER subconsulta en la lista de proyección `SELECT` que referencie alias de tablas externas (`tabla_externa.col`), independientemente de si incluye funciones de agregación.
