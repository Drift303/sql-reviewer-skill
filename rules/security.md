# Reglas de Seguridad (`rules/security.md`)

Este documento define las reglas formales de seguridad para la evaluación de sentencias SQL. Todas las reglas deben aplicarse de forma estricta siguiendo la formalización `SI/ENTONCES` (`IF/THEN`).

---

## SEC-001: Operación DELETE No Acotada o Trivial

### Descripción
Detecta sentencias `DELETE` que carecen de una cláusula `WHERE` o que utilizan una condición `WHERE` trivial/no acotada que se evalúa como VERDADERA para todas las filas, provocando un borrado total no intencionado de la tabla.

### Lógica Formalizada
```
IF tipo_sentencia = 'DELETE'
AND (
    clausula_WHERE ESTÁ_AUSENTE
    OR expresion_clausula_WHERE IN ('1', '1=1', '1 = 1', 'TRUE', 'true', '0=0')
    OR expresion_clausula_WHERE COINCIDE_CON_PATRON '([a-zA-Z0-9_]+)\s*=\s*\1'  -- ej. col = col
    OR expresion_clausula_WHERE COINCIDE_CON_PATRON '.*LIKE\s+[\'"]%[\'"]'       -- ej. col LIKE '%'
    OR (expresion_clausula_WHERE COINCIDE_CON_PATRON '.*IS NOT NULL' AND garantia_columna_sin_nulls = TRUE)
)
THEN severidad = CRITICAL
AND codigo_regla = 'SEC-001'
AND recomendar_ejecucion = FALSE
AND accion = "RECHAZAR: Se requiere una cláusula WHERE acotada con restricciones específicas de clave primaria/foránea, o una autorización explícita de TRUNCATE si se busca vaciar la tabla intencionalmente."
```

### Justificación de Riesgo
Sentencias `DELETE` no acotadas causan pérdidas de datos catastróficas. Incluso cuando hay una cláusula `WHERE` sintácticamente presente, las condiciones triviales (como `WHERE 1=1` o `WHERE email LIKE '%'`) evaden los verificadores sintácticos ingenuos mientras eliminan la totalidad de los registros.

---

## SEC-002: Operación UPDATE No Acotada o Trivial

### Descripción
Detecta sentencias `UPDATE` que no tienen cláusula `WHERE` o usan una condición trivial, modificando masivamente todas las filas de la tabla.

### Lógica Formalizada
```
IF tipo_sentencia = 'UPDATE'
AND (
    clausula_WHERE ESTÁ_AUSENTE
    OR expresion_clausula_WHERE IN ('1', '1=1', '1 = 1', 'TRUE', 'true', '0=0')
    OR expresion_clausula_WHERE COINCIDE_CON_PATRON '([a-zA-Z0-9_]+)\s*=\s*\1'  -- ej. id = id
    OR expresion_clausula_WHERE COINCIDE_CON_PATRON '.*LIKE\s+[\'"]%[\'"]'       -- ej. email LIKE '%'
)
THEN severidad = CRITICAL
AND codigo_regla = 'SEC-002'
AND recomendar_ejecucion = FALSE
AND accion = "RECHAZAR: Se requiere una cláusula WHERE explícita y acotada que identifique los registros objetivo."
```

### Justificación de Riesgo
Un `UPDATE` no acotado sobrescribe cada registro de la tabla (por ejemplo, cambiando el rol de todos los usuarios a 'ADMIN' o el saldo de todos a 0), provocando corrupción irreversible de datos.

---

## SEC-003: Concatenación Dinámica de Cadenas en SQL (Riesgo de Inyección SQL)

### Descripción
Identifica código SQL que construye consultas concatenando variables de texto o entradas de usuario en lugar de utilizar consultas parametrizadas o declaraciones preparadas.

### Lógica Formalizada
```
IF metodo_ejecucion_consulta IN ('EXEC', 'EXECUTE', 'EXECUTE IMMEDIATE', 'sp_executesql', 'PREPARE')
AND expresion_cadena_dinamica CONTIENE_OPERADOR ('+', '||', 'CONCAT')
AND tokens_concatenados CONTIENEN_VARIABLES (ej. @entrada, p_usuario_id, var_busqueda)
AND sanitizacion_o_escape_de_cadena ESTÁ_AUSENTE
THEN severidad = CRITICAL
AND codigo_regla = 'SEC-003'
AND recomendar_ejecucion = FALSE
AND accion = "RECHAZAR: Refactorizar la construcción dinámica para usar parámetros (ej. sp_executesql con parámetros o PREPARE con USING)."
```

### Justificación de Riesgo
La concatenación de cadenas en SQL dinámico es la causa principal de vulnerabilidades de Inyección SQL (SQLi), permitiendo a atacantes ejecutar comandos arbitrarios, extraer datos confidenciales o eludir la autenticación.

---

## SEC-004: Operaciones DDL Destructivas sin Salvaguardas

### Descripción
Detecta comandos DDL destructivos (`DROP TABLE`, `TRUNCATE TABLE`, `DROP DATABASE`, `ALTER TABLE ... DROP COLUMN`) fuera de entornos de migración controlados o scripts aprobados.

### Lógica Formalizada
```
IF tipo_sentencia IN ('DROP TABLE', 'TRUNCATE TABLE', 'DROP DATABASE', 'DROP SCHEMA', 'ALTER TABLE DROP COLUMN')
AND contexto_script != 'SCRIPT_DE_MIGRACION_APROBADO'
THEN severidad = HIGH
AND codigo_regla = 'SEC-004'
AND accion = "MARCAR: Requerir confirmación explícita del entorno, respaldos previos o aprobación de migración antes de ejecutar."
```

### Justificación de Riesgo
Las sentencias DDL destructivas eliminan instantáneamente objetos del esquema y datos almacenados, a menudo sin posibilidad de revertir mediante transacciones en motores con confirmación implícita de DDL.

---

## SEC-005: Modificación DML Multisentencia sin Bloque Transaccional

### Descripción
Identifica scripts con múltiples sentencias DML (`INSERT`, `UPDATE`, `DELETE`) ejecutadas sin control explícito de transacciones (`BEGIN TRANSACTION` ... `COMMIT`).

### Lógica Formalizada
```
IF cantidad_sentencias(tipo IN ('INSERT', 'UPDATE', 'DELETE')) > 1
AND presencia_bloque_transaccional (BEGIN/START TRANSACTION ... COMMIT) = FALSE
THEN severidad = MEDIUM
AND codigo_regla = 'SEC-005'
AND accion = "ADVERTIR: Envolver la secuencia DML en un bloque transaccional explícito (BEGIN ... COMMIT/ROLLBACK) para garantizar la atomicidad."
```

### Justificación de Riesgo
Sin aislamiento transaccional ni manejo explícito de confirmación/reversión, una falla a mitad del script deja la base de datos en un estado parcialmente actualizado e inconsistente.
