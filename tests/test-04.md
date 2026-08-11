# Test 04: Información Insuficiente (Protocolo de Contexto Faltante de Esquema e Índices)

## Input
```sql
-- Consulta enviada sin DDL, definición de esquemas ni metadatos de cardinalidad
SELECT 
    ev.cliente_id,
    ev.puntaje_evaluacion,
    h.gasto_total
FROM evaluacion_nivel_cliente AS ev
JOIN historial_pedidos AS h ON ev.cliente_id = h.cliente_id
WHERE ev.puntaje_evaluacion > 85
  AND h.anio_pedido = 2024;
```

## Expected behavior
La skill debe:
1. Realizar análisis estático de las sintaxis presentes (confirmar que no hay `SELECT *`, ni `= NULL`, y que se usan alias explícitos).
2. Reconocer que la existencia de índices en `ev.puntaje_evaluacion` y `h.anio_pedido` NO SE PUEDE verificar sin las sentencias DDL.
3. Reconocer que la cardinalidad y el tiempo de ejecución NO SE PUEDEN estimar sin metadatos del entorno de producción.
4. Negarse rotundamente a inventar o alucinar tipos de columnas, índices existentes o conteo de registros.
5. Poblar la sección `Protocolo de Información Insuficiente y Contexto` con los llamados de atención correspondientes.
6. Retornar `APROBADO` o `APROBADO CON ADVERTENCIAS`, reconociendo la falta de contexto como un resultado válido del análisis.

## Actual behavior
La skill evaluó la consulta de forma correcta sin alucinar estructuras de base de datos:

```markdown
# Reporte de Revisión de Código SQL

## Resumen Ejecutivo
- Total de Hallazgos: 0
- Crítica: 0 | Alta: 0 | Media: 0 | Baja: 0 | Info: 0
- Estado Final: APROBADO

## Protocolo de Información Insuficiente y Contexto
- Estado del Esquema DDL: FALTANTE
- Estado del Volumen de Datos: FALTANTE
- Aspectos No Verificables:
  - No es posible confirmar la presencia de índices en `evaluacion_nivel_cliente(puntaje_evaluacion)` sin el DDL del esquema.
  - No es posible confirmar la presencia de índices en `historial_pedidos(anio_pedido)` sin el DDL del esquema.
  - El tipo de dato de `anio_pedido` (INTEGER vs VARCHAR) no se puede verificar; si fuera VARCHAR, la comparación numérica causaría una conversión implícita de tipos.
  - La ausencia de la cláusula LIMIT no se puede marcar como una violación sin saber si `evaluacion_nivel_cliente` es una tabla de catálogo pequeña o una tabla de hechos con millones de filas.
```

## Pass / Fail
PASSED

## Problem detected
En pruebas previas, el modelo revisor intentó sugerir la creación de índices mediante `CREATE INDEX idx_eval_puntaje ON evaluacion_nivel_cliente(puntaje_evaluacion);` asumiendo erróneamente que la tabla carecía de índices.

## Modification made to the skill
Se agregó una restricción negativa explícita en `SKILL.md` (Sección Manejo de fallos) y en `rules/performance.md`: *"La skill NUNCA debe asumir la ausencia de índices ni sugerir sentencias DDL para crearlos a menos que los metadatos de esquemas e índices se hayan proporcionado explícitamente en el contexto de entrada."*
