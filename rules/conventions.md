# Reglas de Convenciones e Integridad (`rules/conventions.md`)

Este documento define las reglas formales para convenciones sintácticas en SQL, manejo de valores `NULL`, selección de tipos de datos e identificadores ambiguos.

---

## CONV-001: Comparación Directa Incorrecta con NULL

### Descripción
Detecta operadores de comparación (`=`, `!=`, `<>`) utilizados con literales `NULL` en lugar de `IS NULL` o `IS NOT NULL`.

### Lógica Formalizada
```
IF expresion CONTIENE patron ('= NULL', '!= NULL', '<> NULL', '= null', '!= null', '<> null')
THEN severidad = HIGH
AND codigo_regla = 'CONV-001'
AND accion = "REQUERIR: Reemplazar los operadores de comparación directa por 'IS NULL' o 'IS NOT NULL'. En la lógica trivaluada de SQL, '= NULL' se evalúa como UNKNOWN, haciendo que no coincida ninguna fila."
```

### Justificación de Riesgo
En el estándar ANSI SQL, `NULL` representa un valor desconocido. Expresiones como `WHERE col = NULL` se evalúan como `UNKNOWN` (que se resuelve como `FALSE` en los predicados `WHERE`), retornando cero filas y ocultando datos silenciosamente.

---

## CONV-002: Elección Inapropiada de Tipos de Datos en DDL

### Descripción
Detecta definiciones de esquemas (DDL) que emplean tipos de datos ineficientes o inadecuados para conceptos del dominio (ej. almacenar fechas como cadenas, banderas booleanas como texto o texto sin límite para códigos de longitud fija).

### Lógica Formalizada
```
IF definicion_columna_DDL CONTIENE nombre_columna_semantico IN ('fecha', 'created_at', 'updated_at', 'fecha_nacimiento', 'timestamp')
AND tipo_de_dato IN ('VARCHAR', 'CHAR', 'TEXT', 'NVARCHAR')
THEN severidad = MEDIUM
AND codigo_regla = 'CONV-002'

OR IF definicion_columna_DDL CONTIENE nombre_columna_semantico IN ('es_activo', 'es_eliminado', 'tiene_acceso', 'flag', 'activo')
AND tipo_de_dato IN ('VARCHAR', 'INT', 'INTEGER')
THEN severidad = MEDIUM
AND codigo_regla = 'CONV-002'

AND accion = "RECOMENDAR: Usar tipos nativos del dominio (ej. DATE, TIMESTAMPTZ, BOOLEAN, ENUM) para garantizar integridad y optimizar el almacenamiento."
```

### Justificación de Riesgo
Almacenar fechas o booleanos como cadenas genéricas invalida comparaciones temporales, impide optimizaciones en índices, permite formatos corruptos (ej. `'2024-02-31'`) y desperdicia espacio en disco y memoria.

---

## CONV-003: Convenciones de Nombre Deficientes y Palabras Reservadas Sin Escapar

### Descripción
Identifica alias de tablas/columnas poco descriptivos (ej. `t1`, `a`, `temp`, `data`) o palabras reservadas de SQL usadas sin escapar como identificadores de objetos (ej. `select`, `user`, `date`, `order`).

### Lógica Formalizada
```
IF nombre_identificador IN ('t1', 't2', 'a', 'b', 'temp', 'tmp', 'data', 'tabla1', 'col1')
OR nombre_identificador EN_PALABRAS_RESERVADAS ('select', 'table', 'user', 'date', 'order', 'group', 'where', 'from')
THEN severidad = LOW
AND codigo_regla = 'CONV-003'
AND accion = "RECOMENDAR: Renombrar identificadores a términos descriptivos del dominio o escapar palabras reservadas mediante comillas/backticks según el motor."
```

### Justificación de Riesgo
Los nombres poco descriptivos reducen la legibilidad y mantenibilidad del código. Usar palabras reservadas sin escapar causa errores de análisis sintáctico entre diferentes motores SQL.

---

## CONV-004: Referencias Ambiguas a Columnas en Joins Multitabla

### Descripción
Identifica referencias a columnas en consultas multitabla que omiten los prefijos o alias de las tablas correspondientes.

### Lógica Formalizada
```
IF cantidad_de_tablas_en_consulta > 1
AND (columna_en_proyeccion CARECE_DE_PREFIJO OR columna_en_where CARECE_DE_PREFIJO)
AND nombre_columna NO_ES '*'
THEN severidad = MEDIUM
AND codigo_regla = 'CONV-004'
AND accion = "REQUERIR: Calificar todas las columnas con su respectiva tabla o alias (ej. u.id en lugar de solo id)."
```

### Justificación de Riesgo
Las columnas no calificadas en consultas multitabla causan errores de ambigüedad cuando dos tablas comparten nombres de columnas (ej. `id`, `created_at`, `estado`), rompiendo consultas cuando el esquema evoluciona.
