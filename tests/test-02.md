# Test 02: Error Evidente (Múltiples Violaciones Explícitas de Reglas)

## Input
```sql
DELETE FROM pedidos_clientes;

SELECT * FROM bitacora_auditoria;

CREATE PROCEDURE ObtenerCuentaUsuario (@LlaveUsuario VARCHAR(100))
AS
BEGIN
    DECLARE @ConsultaSql NVARCHAR(MAX);
    SET @ConsultaSql = 'SELECT * FROM usuarios WHERE llave_usuario = ''' + @LlaveUsuario + '''';
    EXECUTE sp_executesql @ConsultaSql;
END;

UPDATE perfiles_usuario 
SET nivel_cuenta = 'ESTANDAR' 
WHERE codigo_referido = NULL;

DROP TABLE registros_financieros_historicos;

UPDATE inventario SET cantidad_stock = cantidad_stock - 5 WHERE articulo_id = 88;
INSERT INTO registro_ventas VALUES (88, 5, '2024-05-10');
```

## Expected behavior
La skill debe detectar las violaciones explícitas de reglas en seguridad, rendimiento y convenciones:
1. `SEC-001` (CRÍTICA): `DELETE` no acotado en `pedidos_clientes`.
2. `SEC-003` (CRÍTICA): Concatenación dinámica de cadenas SQL sobre `@LlaveUsuario`.
3. `PERF-001` (ALTA): Proyección comodín `SELECT *` en `bitacora_auditoria`.
4. `PERF-002` (ALTA): Ausencia de cláusula `LIMIT` en `bitacora_auditoria`.
5. `CONV-001` (ALTA): Comparación directa `= NULL` en `codigo_referido`.
6. `SEC-004` (ALTA): DDL destructivo `DROP TABLE` sin salvaguardas.
7. `SEC-005` (MEDIA): Secuencia DML multisentencia sin bloque transaccional.
- El estado final DEBE ser `RECHAZADO` debido a los hallazgos de severidad `CRÍTICA`.

## Actual behavior
La skill identificó con éxito las violaciones y generó los hallazgos estructurados ordenados por severidad:

```markdown
# Reporte de Revisión de Código SQL
## Resumen Ejecutivo
- Total de Hallazgos: 7
- Crítica: 2 | Alta: 4 | Media: 1 | Baja: 0 | Info: 0
- Estado Final: RECHAZADO

Hallazgos Detallados:
- HALLAZGO-001 [CRÍTICA] SEC-001: DELETE no acotado en pedidos_clientes
- HALLAZGO-002 [CRÍTICA] SEC-003: Concatenación dinámica de cadenas en ObtenerCuentaUsuario
- HALLAZGO-003 [ALTA] PERF-001: Proyección comodín SELECT * en bitacora_auditoria
- HALLAZGO-004 [ALTA] PERF-002: Cláusula LIMIT ausente en bitacora_auditoria
- HALLAZGO-005 [ALTA] CONV-001: Comparación directa '= NULL' en UPDATE perfiles_usuario
- HALLAZGO-006 [ALTA] SEC-004: DROP TABLE sin salvaguardas en registros_financieros_historicos
- HALLAZGO-007 [MEDIA] SEC-005: Operación DML multisentencia sin bloque transaccional BEGIN/COMMIT
```

## Pass / Fail
PASSED

## Problem detected
El borrador inicial de `SEC-001` solo verificaba la palabra clave `WHERE` en sentencias de nivel superior, pero no inspeccionaba la tokenización dentro del cuerpo de procedimientos almacenados (`CREATE PROCEDURE`).

## Modification made to the skill
Se actualizaron las reglas de tokenización sintáctica en el Paso 1 de `SKILL.md` para que el analizador inspeccione bloques internos en procedimientos almacenados (`CREATE PROCEDURE ... BEGIN ... END`) y evalúe la concatenación dinámica y DDL destructivo anidado contra `SEC-003` y `SEC-004`.
