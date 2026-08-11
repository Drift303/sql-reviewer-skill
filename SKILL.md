---
name: sql-reviewer
description: Revisor técnico determinista y reproducible para sentencias y scripts SQL. Aplica reglas estrictas IF/THEN, niveles de severidad fijos, análisis de intención y un protocolo explícito de información insuficiente.
---

# Especificación de la Skill: SQL Reviewer

## Propósito (Purpose)
La skill `sql-reviewer` proporciona una revisión técnica determinista, reproducible y basada en reglas para consultas, procedimientos almacenados y scripts de migración en SQL. Evalúa el código SQL analizando seguridad, rendimiento, integridad de datos y estándares sintácticos mediante condiciones lógicas estrictas (`SI/ENTONCES` o `IF/THEN`), niveles de severidad fijos y un análisis profundo de la intención (distinguiendo el cumplimiento superficial de la seguridad práctica en producción).

## Cuándo activar (When to activate)
Activar esta skill cuando:
- El usuario proporcione consultas, scripts, declaraciones DDL o DML en SQL y solicite una revisión de código, auditoría, optimización de rendimiento o evaluación de seguridad.
- Se envíen definiciones de procedimientos almacenados, funciones o vistas para inspección técnica.
- Se presenten archivos de migración de base de datos o scripts de modificación de esquema antes de un despliegue.
- Verificaciones automáticas de CI/CD o hooks de pre-commit requieran validar la calidad y seguridad de sentencias SQL.

## Cuándo NO activar (When NOT to activate)
NO activar esta skill cuando:
- El usuario realice preguntas teóricas generales sobre bases de datos relacionales o arquitectura conceptual (ej. "¿Qué es la Tercera Forma Normal (3NF)?").
- La tarea requiera ejecutar comandos DDL/DML directamente sobre una base de datos en vivo.
- La entrada consista en lenguajes de consulta NoSQL (ej. MongoDB MQL, Cassandra CQL, Neo4j Cypher), a menos que el usuario solicite explícitamente adaptarlos a SQL estándar.
- El usuario pida generar consultas desde cero sin proporcionar ningún código SQL previo para revisar.

## Entradas (Inputs)
1. **Artefacto SQL Objetivo** (Obligatorio): Texto con código SQL en sintaxis ANSI o sintaxis específica de algún motor (PostgreSQL, MySQL, SQL Server, Oracle, SQLite).
2. **Contexto del Esquema de Base de Datos** (Opcional pero Recomendado): Definiciones DDL, esquemas de tablas, tipos de datos, claves primarias/foráneas e índices existentes.
3. **Contexto de Datos y Entorno de Ejecución** (Opcional): Cardinalidad estimada de tablas, frecuencia de ejecución, versión del motor SQL y restricciones del dominio de negocio.

## Procedimiento (Procedure)
Al activarse, el motor de ejecución DEBE seguir estrictamente el siguiente algoritmo de evaluación paso a paso:

```
PASO 1: Normalización Léxica y Sintáctica
        ├── Eliminar comentarios (salvo flags explícitos de pistas/hints)
        ├── Tokenizar declaraciones en componentes del AST (SELECT, FROM, WHERE, JOIN, GROUP BY, ORDER BY, LIMIT/OFFSET, DDL)
        └── Mapear sintaxis propietarias de motores hacia sus equivalentes estructurales estándar.

PASO 2: Auditoría de Contexto
        ├── Verificar si se proporcionó el Contexto del Esquema (DDL, tipos, índices).
        ├── Verificar si se proporcionó Contexto de Volumen/Cardinalidad.
        └── SI falta contexto de esquema o volumen:
            └── Marcar reglas afectadas como INCONCLUYENTE_POR_FALTA_DE_CONTEXTO sin detener el análisis general.

PASO 3: Evaluación Determinista de Intención y Patrones (Coincidencia de Reglas)
        ├── Evaluar reglas de rules/security.md
        ├── Evaluar reglas de rules/performance.md
        └── Evaluar reglas de rules/conventions.md

PASO 4: Clasificación por Severidad y Resolución de Conflictos
        ├── Filtrar hallazgos y resolver prioridades entre reglas (Seguridad > Rendimiento > Convenciones).
        └── Ordenar hallazgos de forma estrictamente descendente según su severidad:
            CRÍTICA (CRITICAL) > ALTA (HIGH) > MEDIA (MEDIUM) > BAJA (LOW) > INFO

PASO 5: Síntesis del Reporte y Documentación de Contexto Faltante
        ├── Generar los hallazgos estructurados conforme a la Plantilla de Salida Esperada.
        └── Generar la sección "Protocolo de Información Insuficiente y Contexto" si hubo vacíos contextuales.
```

## Reglas (Rules)
Toda la lógica de evaluación está regida por reglas formales `SI/ENTONCES` detalladas en los archivos modulares:
- [rules/security.md](file:///C:/Users/angel/.gemini/antigravity/scratch/sql-reviewer-skill/rules/security.md)
- [rules/performance.md](file:///C:/Users/angel/.gemini/antigravity/scratch/sql-reviewer-skill/rules/performance.md)
- [rules/conventions.md](file:///C:/Users/angel/.gemini/antigravity/scratch/sql-reviewer-skill/rules/conventions.md)

### Resumen Formalizado de Reglas Principales

#### Reglas de Seguridad (`rules/security.md`)
- **SEC-001 (DELETE No Acotado o Trivial)**
  ```
  IF tipo_sentencia = 'DELETE'
  AND (clausula_WHERE ESTÁ_AUSENTE OR clausula_WHERE ES_TRIVIAL [ej. '1=1', 'TRUE', 'col=col', 'col LIKE %'])
  THEN severidad = CRITICAL
  AND accion = RECHAZAR_EJECUCION
  ```
- **SEC-002 (UPDATE No Acotado o Trivial)**
  ```
  IF tipo_sentencia = 'UPDATE'
  AND (clausula_WHERE ESTÁ_AUSENTE OR clausula_WHERE ES_TRIVIAL [ej. '1=1', 'TRUE', 'col LIKE %'])
  THEN severidad = CRITICAL
  AND accion = RECHAZAR_EJECUCION
  ```
- **SEC-003 (Inyección SQL por Concatenación Dinámica)**
  ```
  IF construccion_consulta INCLUYE Concatenacion_Dinamica_De_Cadenas
  AND fuentes_de_entrada CONTIENEN Entradas_De_Usuario OR Variables_No_Sanitizadas
  THEN severidad = CRITICAL
  AND accion = REQUERIR_PARAMETRIZACION
  ```
- **SEC-004 (DDL Destructivo sin Mecanismos de Seguridad)**
  ```
  IF tipo_sentencia IN ('DROP TABLE', 'TRUNCATE TABLE', 'DROP DATABASE', 'ALTER TABLE DROP COLUMN')
  AND contexto_entorno != 'MIGRACION_APROBADA_O_ENTORNO_DE_PRUEBAS'
  THEN severidad = HIGH
  AND accion = MARCAR_OPERACION_DESTRUCTIVA
  ```
- **SEC-005 (Modificación Multisentencia sin Bloque de Transacción)**
  ```
  IF cantidad_sentencias_DML > 1
  AND bloque_transaccional (BEGIN/COMMIT) ESTÁ_AUSENTE
  THEN severidad = MEDIUM
  AND accion = RECOMENDAR_BLOQUE_DE_TRANSACCION
  ```

#### Reglas de Rendimiento (`rules/performance.md`)
- **PERF-001 (Proyección Comodín `SELECT *`)**
  ```
  IF tipo_sentencia = 'SELECT'
  AND lista_proyeccion = '*'
  AND contexto_externo != 'SUBQUERY_EXISTS'
  THEN severidad = HIGH
  AND accion = REQUERIR_LISTA_EXPLICITA_DE_COLUMNAS
  ```
- **PERF-002 (Ausencia de `LIMIT` o `LIMIT` Absurdamente Alto)**
  ```
  IF tipo_sentencia = 'SELECT'
  AND (clausula_LIMIT ESTÁ_AUSENTE OR valor_LIMIT >= 1000000)
  AND cardinalidad_tabla = DESCONOCIDA OR cardinalidad_tabla = ALTA
  THEN severidad = HIGH
  AND accion = REQUERIR_PAGINACION_ACOTADA
  ```
- **PERF-003 (Condiciones No Sargables en Cláusula WHERE)**
  ```
  IF clausula_WHERE ENVOLVER_Columna_Indexed EN Funcion_Escalar OR Operador_Aritmetico
  THEN severidad = MEDIUM
  AND accion = RECOMENDAR_REESCRITURA_SARGABLE
  ```
- **PERF-004 (Uso de Comodín Inicial en Operador LIKE)**
  ```
  IF clausula_WHERE CONTIENE patron LIKE '%texto' OR LIKE '_texto'
  THEN severidad = MEDIUM
  AND accion = MARCAR_RIESGO_DE_ESCÁNEO_COMPLETO_DE_TABLA
  ```
- **PERF-005 (Subconsulta Escalar Correlacionada en Proyección SELECT)**
  ```
  IF lista_proyeccion CONTIENE Subconsulta
  AND subconsulta_REFERENCIA TABLA_EXTERNA
  THEN severidad = MEDIUM
  AND accion = RECOMENDAR_REESCRITURA_CON_JOIN
  ```
- **PERF-006 (Paginación con OFFSET Profundo)**
  ```
  IF clausula_LIMIT CONTIENE OFFSET
  AND (valor_OFFSET >= 10000 OR clausula_ORDER_BY ESTÁ_AUSENTE)
  THEN severidad = MEDIUM
  AND accion = RECOMENDAR_PAGINACION_POR_CLAVE
  ```
- **PERF-007 (Join Implícito / Sintaxis No ANSI)**
  ```
  IF clausula_FROM CONTIENE Múltiples_Tablas_Separadas_Por_Coma
  AND sintaxis_JOIN_explicita ESTÁ_AUSENTE
  THEN severidad = LOW
  AND accion = RECOMENDAR_ANSI_JOIN_EXPLICITO
  ```

#### Reglas de Convenciones e Integridad (`rules/conventions.md`)
- **CONV-001 (Comparación Directa con NULL)**
  ```
  IF expresion CONTIENE ('= NULL', '!= NULL', '<> NULL')
  THEN severidad = HIGH
  AND accion = REEMPLAZAR_POR_IS_NULL_O_IS_NOT_NULL
  ```
- **CONV-002 (Elección Inapropiada de Tipos de Datos)**
  ```
  IF definicion_columna_DDL USA VARCHAR/TEXT PARA ('Fecha', 'Timestamp', 'Booleano', 'Monto_Numerico')
  THEN severidad = MEDIUM
  AND accion = RECOMENDAR_TIPO_DE_DATO_NATIVO
  ```
- **CONV-003 (Nombres Poco Descriptivos o Palabras Reservadas Sin Escapar)**
  ```
  IF nombre_identificador IN ('t1', 'temp', 'data', 'select', 'user', 'date', 'table')
  THEN severidad = LOW
  AND accion = RECOMENDAR_NOMBRE_DESCRIPTIVO
  ```
- **CONV-004 (Referencias Ambiguas a Columnas en Joins)**
  ```
  IF cantidad_tablas > 1
  AND columna_en_proyeccion_o_where CARECE_DE_PREFIJO_DE_TABLA
  THEN severidad = MEDIUM
  AND accion = REQUERIR_NOMBRES_DE_COLUMNA_CALIFICADOS
  ```

## Niveles de severidad (Severity levels)
Cada hallazgo DEBE ser categorizado exactamente en uno de cinco niveles fijos de severidad:

1. **CRÍTICA (CRITICAL)**: Alta probabilidad de pérdida catastrófica de datos, vulnerabilidad grave de seguridad (Inyección SQL) o caída total del servicio de base de datos. Bloquea de inmediato el despliegue a producción.
2. **ALTA (HIGH)**: Degradación severa del rendimiento (ej. escaneo completo en tablas masivas, agotamiento de memoria) o fallos lógicos graves (ej. comparaciones `= NULL`). Corrección obligatoria antes de ejecutar en producción.
3. **MEDIA (MEDIUM)**: Ineficiencias moderadas, consultas no sargables, falta de transacciones en cambios multisentencia o antipatrones en el diseño del esquema. Se recomienda encarecidamente su corrección.
4. **BAJA (LOW)**: Violaciones menores de estilo, sintaxis implícita, alias poco descriptivos o detalles de mantenibilidad.
5. **INFO**: Notas de asesoramiento, observaciones contextuales o llamadas de atención sobre información faltante.

## Salida esperada (Expected output)
La salida de la skill DEBE seguir estrictamente la siguiente plantilla en markdown. Los hallazgos DEBEN ordenarse descendentemente por severidad (`CRÍTICA` -> `ALTA` -> `MEDIA` -> `BAJA` -> `INFO`).

```markdown
# Reporte de Revisión de Código SQL

## Resumen Ejecutivo
- **Total de Hallazgos**: [Cantidad]
- **Crítica**: [Cantidad] | **Alta**: [Cantidad] | **Media**: [Cantidad] | **Baja**: [Cantidad] | **Info**: [Cantidad]
- **Estado Final**: [APROBADO / APROBADO CON ADVERTENCIAS / RECHAZADO]

## Hallazgos Detallados

### [ID de Hallazgo, ej. HALLAZGO-001]
- **Severidad**: [CRÍTICA / ALTA / MEDIA / BAJA / INFO]
- **Código de Regla**: [ID de Regla, ej. SEC-001]
- **Descripción**: [Resumen conciso de la regla violada]
- **Ubicación Afectada**: `Línea [X]: [Fragmento de Código]`
- **Justificación Técnica**: [Explicación técnica detallada del riesgo o impacto]
- **Recomendación de Corrección**:
```sql
-- Código SQL corregido y conforme a las reglas
```

---

## Protocolo de Información Insuficiente y Contexto
- **Estado del Esquema DDL**: [PROPORCIONADO / FALTANTE]
- **Estado del Volumen de Datos**: [PROPORCIONADO / FALTANTE]
- **Aspectos No Verificables**:
  - [Aspecto 1, ej. No es posible verificar la existencia de índices en la tabla `pedidos` sin las sentencias DDL]
  - [Aspecto 2, ej. El tiempo de ejecución exacto depende de la cardinalidad real de la tabla]
```

## Validación (Validation)
Para validar una revisión realizada por la skill:
1. Cada hallazgo reportado DEBE hacer referencia a un código de regla explícito de la carpeta `rules/`.
2. Todo bloque de código en las recomendaciones DEBE ser SQL sintácticamente válido.
3. Cada hallazgo DEBE incluir los campos `Justificación Técnica` y `Recomendación de Corrección` completos y sin vacíos.
4. Si no existen hallazgos de severidad `CRÍTICA` ni `ALTA`, el estado final DEBE ser `APROBADO` o `APROBADO CON ADVERTENCIAS`. Si existe al menos un hallazgo de severidad `CRÍTICA`, el estado DEBE ser `RECHAZADO`.

## Manejo de fallos (Failure handling)
1. **Falta de Esquema o Contexto de Datos**:
   - La skill NUNCA debe inventar ni alucinar nombres de columnas, tipos de datos, índices o volúmenes de registros.
   - Si faltan las definiciones del esquema, la skill omitirá afirmaciones sobre existencia de índices y registrará la limitación bajo la sección `Protocolo de Información Insuficiente y Contexto`.
   - Reportar contexto faltante es un resultado VÁLIDO, ESPERADO y EXITOSO de la evaluación, NUNCA un fallo de ejecución.

2. **Ambigüedad en la Intención**:
   - Si un patrón de consulta pudiera ser intencional (ej. una limpieza deliberada de tabla en un script de pruebas), la skill evaluará bajo el escenario de peor riesgo en producción (`CRÍTICA`), señalando explícitamente en la justificación: *"Si se trata de un script intencional de limpieza en pruebas, envolver en una transacción explícita y agregar salvaguardas."*

3. **Errores de Sintaxis en el SQL de Entrada**:
   - Si el SQL recibido no puede ser parseado o contiene errores sintácticos básicos, la skill emitirá un hallazgo `CRÍTICA` con el `Código de Regla: SINTAXIS-001`, resaltando la línea defectuosa y deteniendo la evaluación hasta recibir código SQL válido.
