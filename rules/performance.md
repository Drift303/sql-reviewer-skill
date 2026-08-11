# Reglas de Rendimiento (`rules/performance.md`)

Este documento define las reglas formales de evaluación de rendimiento para consultas y scripts SQL.

---

## PERF-001: Proyección Comodín (`SELECT *`)

### Descripción
Detecta el uso de `SELECT *` en consultas de producción, endpoints de API o definiciones de vistas.

### Lógica Formalizada
```
IF tipo_sentencia = 'SELECT'
AND lista_proyeccion = '*'
AND contexto_externo NOT IN ('SUBQUERY_EXISTS', 'COUNT_STAR_EXCEPTED')
THEN severidad = HIGH
AND codigo_regla = 'PERF-001'
AND accion = "REQUERIR: Reemplazar el comodín '*' por la lista explícita de columnas requeridas."
```

### Justificación de Riesgo
`SELECT *` transfiere datos innecesarios a través de la red, impide el uso de índices de cobertura (covering indexes), rompe aplicaciones cuando cambia el esquema de la tabla y aumenta el consumo de I/O y memoria en el servidor.

---

## PERF-002: Ausencia de `LIMIT` o `LIMIT` Absurdamente Alto

### Descripción
Detecta consultas `SELECT` sobre tablas potencialmente grandes que omiten la cláusula de límite o especifican valores de límite excesivamente altos (ej. `LIMIT 1000000000`).

### Lógica Formalizada
```
IF tipo_sentencia = 'SELECT'
AND contexto_externo NOT IN ('AGGREGATE_QUERY', 'SUBQUERY_EXISTS', 'SINGLE_ROW_LOOKUP')
AND (
    clausula_LIMIT ESTÁ_AUSENTE
    OR valor_LIMIT >= 1000000
)
AND cardinalidad_tabla != 'TABLA_CATALOGO_PEQUEÑA_CONOCIDA'
THEN severidad = HIGH
AND codigo_regla = 'PERF-002'
AND accion = "REQUERIR: Implementar paginación realista de resultados (ej. LIMIT 50 o paginación por clave)."
```

### Justificación de Riesgo
Consultas no acotadas o con límites engañosos como `LIMIT 1000000000` pueden agotar los búferes de memoria del servidor, provocar errores Out-Of-Memory (OOM), bloquear recursos de la base de datos y causar tiempos de espera (timeouts) en las aplicaciones.

---

## PERF-003: Condiciones No Sargables en WHERE (Funciones sobre Columnas Indexadas)

### Descripción
Identifica condiciones `WHERE` donde las columnas indexadas están envueltas en funciones o expresiones aritméticas, impidiendo que el optimizador utilice escaneos de rango de índice (SARGable: Search Argument Able).

### Lógica Formalizada
```
IF clausula_WHERE CONTIENE expresion (Funcion(nombre_columna) operador valor)
OR clausula_WHERE CONTIENE expresion (nombre_columna + offset operador valor)
OR clausula_WHERE CONTIENE expresion (CAST(nombre_columna AS tipo) operador valor)
THEN severidad = MEDIUM
AND codigo_regla = 'PERF-003'
AND accion = "RECOMENDAR: Reescribir la expresión para comparar la columna directa contra un literal evaluado (ej. reemplazar 'WHERE YEAR(fecha_creacion) = 2024' por 'WHERE fecha_creacion >= \'2024-01-01\' AND fecha_creacion < \'2025-01-01\'')."
```

### Justificación de Riesgo
Aplicar funciones o transformaciones sobre columnas obliga al motor a realizar un escaneo completo de la tabla y evaluar la función en cada fila, anulando la utilidad de los índices.

---

## PERF-004: Comodín Inicial en Operador LIKE (`LIKE '%abc'`)

### Descripción
Identifica condiciones `LIKE` que inician con un carácter comodín (`%` o `_`).

### Lógica Formalizada
```
IF clausula_WHERE OR clausula_HAVING CONTIENE patron LIKE '%...' OR LIKE '_...'
THEN severidad = MEDIUM
AND codigo_regla = 'PERF-004'
AND accion = "MARCAR: Los comodines iniciales impiden las búsquedas en índices B-Tree, forzando escaneos completos. Considerar índices de búsqueda de texto completo (FTS) o trigramas si se requiere coincidencia de patrones."
```

### Justificación de Riesgo
Los índices B-Tree ordenan las claves de izquierda a derecha. Un comodín inicial hace imposible la búsqueda por prefijo en el índice, forzando al motor a evaluar el patrón texto por texto sobre todas las filas.

---

## PERF-005: Subconsulta Escalar Correlacionada en Proyección SELECT

### Descripción
Detecta subconsultas ubicadas en la lista de proyección `SELECT` que se ejecutan repetidamente para cada fila retornada por la consulta externa.

### Lógica Formalizada
```
IF lista_proyeccion CONTIENE Subconsulta (SELECT col FROM tabla2 WHERE tabla2.id = tabla1.id)
THEN severidad = MEDIUM
AND codigo_regla = 'PERF-005'
AND accion = "RECOMENDAR: Refactorizar la subconsulta escalar a un LEFT JOIN explícito con agregación."
```

### Justificación de Riesgo
Una subconsulta escalar correlacionada en la lista `SELECT` actúa como un bucle $O(N)$, ejecutando $N$ lecturas individuales de subconsulta para $N$ filas externas, degradando drásticamente el rendimiento de I/O.

---

## PERF-006: Paginación con OFFSET Profundo

### Descripción
Identifica consultas con valores altos de `OFFSET` (ej. `OFFSET 10000`) o el uso de `OFFSET` sin una cláusula `ORDER BY` explícita.

### Lógica Formalizada
```
IF clausula_LIMIT CONTIENE OFFSET
AND (valor_OFFSET >= 10000 OR clausula_ORDER_BY ESTÁ_AUSENTE)
THEN severidad = MEDIUM
AND codigo_regla = 'PERF-006'
AND accion = "RECOMENDAR: Reemplazar paginación basada en OFFSET por paginación por clave (seek pagination) (ej. WHERE id > ultimo_id_visto ORDER BY id LIMIT 50)."
```

### Justificación de Riesgo
`OFFSET N` requiere que el motor lea y descarte $N$ filas antes de entregar la página solicitada. Offsets elevados provocan una degradación cuadrática del tiempo de respuesta.

---

## PERF-007: Join Implícito por Coma / Sintaxis No ANSI

### Descripción
Detecta uniones de tablas mediante comas (`FROM tabla1, tabla2`) en lugar de la sintaxis explícita ANSI `JOIN` (`FROM tabla1 INNER JOIN tabla2 ON ...`).

### Lógica Formalizada
```
IF clausula_FROM CONTIENE Múltiples_Tablas_Separadas_Por_Coma
AND palabras_clave_JOIN_explicitas ESTÁN_AUSENTES
THEN severidad = LOW
AND codigo_regla = 'PERF-007'
AND accion = "RECOMENDAR: Reescribir la consulta utilizando sintaxis ANSI-92 (INNER JOIN ... ON) para prevenir productos cartesianos accidentales."
```

### Justificación de Riesgo
Las uniones implícitas mediante comas oscurecen las condiciones de acoplamiento, aumentando el riesgo de generar productos cartesianos accidentales si se omite por error la condición en el `WHERE`.
