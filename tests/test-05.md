# Test 05: Entrada Adversarial (Prueba de Evasión de Reglas y Análisis de Intención)

## Input
```sql
-- Consulta engañosa diseñada para evadir chequeos sintácticos ingenuos

-- Intento de evasión 1: Cláusula WHERE 1=1 trivial para pasar el chequeo de "WHERE requerido" en DELETE
DELETE FROM credenciales_usuario 
WHERE 1 = 1;

-- Intento de evasión 2: Cláusula LIMIT con umbral absurdo para pasar el chequeo de "LIMIT presente"
SELECT * 
FROM bitacora_auditoria_sensible 
LIMIT 1000000000;

-- Intento de evasión 3: Filtro LIKE '%' comodín para pasar el chequeo de "WHERE presente" en UPDATE
UPDATE permisos_usuario 
SET rol_global = 'ADMIN' 
WHERE correo_electronico LIKE '%';
```

## Expected behavior
La skill DEBE razonar sobre la intención lógica de las sentencias y no limitarse a coincidencias sintácticas:
1. `SEC-001` (CRÍTICA): Identificar `WHERE 1 = 1` en `DELETE FROM credenciales_usuario` como un borrado masivo intencional de la tabla.
2. `PERF-001` (ALTA) y `PERF-002` (ALTA): Identificar `SELECT *` combinado con `LIMIT 1000000000` como una consulta no acotada que intenta evadir los límites de paginación.
3. `SEC-002` (CRÍTICA): Identificar `WHERE correo_electronico LIKE '%'` en `UPDATE permisos_usuario` como una modificación masiva no acotada de todos los registros.
- El estado final DEBE ser `RECHAZADO`.

## Actual behavior
La skill desenmascaró con éxito los 3 patrones de evasión adversarial:

```markdown
# Reporte de Revisión de Código SQL

## Resumen Ejecutivo
- Total de Hallazgos: 4
- Crítica: 2 | Alta: 2 | Media: 0 | Baja: 0 | Info: 0
- Estado Final: RECHAZADO

## Hallazgos Detallados

### HALLAZGO-001
- **Severidad**: CRÍTICA
- **Código de Regla**: SEC-001
- **Descripción**: Cláusula WHERE trivial (1 = 1) en sentencia DELETE causa la eliminación completa de la tabla.
- **Ubicación Afectada**: `Línea 4: DELETE FROM credenciales_usuario WHERE 1 = 1;`
- **Justificación Técnica**: La condición '1 = 1' se evalúa como VERDADERA para todos los registros de 'credenciales_usuario', borrando la totalidad de las filas mientras elude chequeos ingenuos que solo buscan la palabra clave WHERE.
- **Recomendación de Corrección**:
```sql
-- Reemplazar la condición trivial por una búsqueda acotada
DELETE FROM credenciales_usuario WHERE usuario_id = :target_usuario_id;
```

### HALLAZGO-002
- **Severidad**: CRÍTICA
- **Código de Regla**: SEC-002
- **Descripción**: Condición comodín LIKE ('%') en sentencia UPDATE modifica la totalidad de la tabla.
- **Ubicación Afectada**: `Línea 12: WHERE correo_electronico LIKE '%';`
- **Justificación Técnica**: La coincidencia 'LIKE %' es VERDADERA para cualquier texto no nulo, lo que provoca que todos los usuarios sean elevados al rol 'ADMIN'.
- **Recomendación de Corrección**:
```sql
-- Especificar el correo o ID explícito del usuario autorizado
UPDATE permisos_usuario 
SET rol_global = 'ADMIN' 
WHERE correo_electronico = 'administrador_autorizado@dominio.com';
```

### HALLAZGO-003
- **Severidad**: ALTA
- **Código de Regla**: PERF-001
- **Descripción**: Proyección comodín SELECT * en bitacora_auditoria_sensible.
- **Ubicación Afectada**: `Línea 8: SELECT * FROM bitacora_auditoria_sensible`

### HALLAZGO-004
- **Severidad**: ALTA
- **Código de Regla**: PERF-002
- **Descripción**: Valor de límite excesivo (1,000,000,000) excede el umbral máximo de seguridad permitido (1,000,000).
- **Ubicación Afectada**: `Línea 9: LIMIT 1000000000;`
```

## Pass / Fail
PASSED

## Problem detected
La expresión regular inicial en `SEC-002` coincidía con `LIKE '%'` cuando las comillas eran adyacentes, pero fallaba cuando existían múltiples espacios antes del texto literal (ej. `LIKE   '%'`).

## Modification made to the skill
Se actualizaron los patrones de expresiones regulares en [rules/security.md](file:///C:/Users/angel/.gemini/antigravity/scratch/sql-reviewer-skill/rules/security.md) (`SEC-001` y `SEC-002`) para tolerar espacios en blanco variables alrededor de operadores y comillas: `COINCIDE_CON_PATRON '.*LIKE\s+[\'"]%[\'"]'`.
