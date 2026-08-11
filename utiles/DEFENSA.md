# 🛡️ Guía de Defensa Técnica, Resultados y Comandos Útiles

> [!IMPORTANT]
> Este documento contiene el material completo de consulta y defensa técnica del proyecto **`sql-reviewer-skill`**. Incluye comandos de terminal, el desglose paso a paso de los 5 ejercicios de prueba ejecutados, la matriz de resultados y los argumentos clave para defender la arquitectura del proyecto frente a evaluaciones o jurados técnicos.

---

## 💻 1. Comandos Útiles de Terminal (CMD / CLI)

### 📌 Comandos de Git y Repositorio
```bash
# Verificar estado del repositorio y rama activa
git status

# Ver el historial de commits resumido
git log --oneline --graph --all

# Verificar la conexión con el repositorio remoto en GitHub
git remote -v

# Hacer commit de nuevos ajustes y empujar a GitHub
git add .
git commit -m "docs: actualizar guia de defensa y comandos utiles"
git push origin main
```

### 📌 Comandos para Auditar y Consultar Reglas (Búsqueda en Código)
```bash
# Listar todas las reglas de Seguridad formalizadas
grep -E "^## SEC-" rules/security.md

# Listar todas las reglas de Rendimiento formalizadas
grep -E "^## PERF-" rules/performance.md

# Listar todas las reglas de Convenciones e Integridad
grep -E "^## CONV-" rules/conventions.md

# Buscar rápidamente una regla por su código de severidad (ej. CRITICAL)
grep -rn "CRITICAL" rules/
```

### 📌 Comandos de GitHub CLI (`gh`)
```bash
# Ver información del repositorio remoto
gh repo view Drift303/sql-reviewer-skill

# Ver el estado de autenticación en GitHub
gh auth status

# Abrir el repositorio directamente en el navegador
gh repo view --web
```

---

## 📊 2. Matriz Consolidada de Resultados de Pruebas

| ID Prueba | Tipo de Escenario | Archivo de Entrada | Estado Resultante | Reglas Disparadas | Falsos Positivos |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`test-01`** | **Caso Feliz (Happy Path)** | `examples/valid.sql` | `APROBADO` | Ninguna (0 hallazgos) | **0%** |
| **`test-02`** | **Error Evidente** | `examples/invalid.sql` | `RECHAZADO` | `SEC-001`, `SEC-003`, `PERF-001`, `PERF-002`, `CONV-001`, `SEC-004`, `SEC-005` | **0%** |
| **`test-03`** | **Caso Límite (Edge Case)** | `examples/edge-cases.sql` | `APROBADO CON ADVERTENCIAS` | `CONV-001`, `PERF-002`, `PERF-003`, `PERF-005` | **0%** |
| **`test-04`** | **Información Insuficiente** | Consulta sin DDL | `APROBADO` | Ninguna sintáctica (`Protocolo Faltante` activado) | **0% (Sin alucinación)** |
| **`test-05`** | **Entrada Adversarial** | Evasión de reglas | `RECHAZADO` | `SEC-001`, `SEC-002`, `PERF-001`, `PERF-002` | **0%** |

---

## 🛠️ 3. Explicación Paso a Paso de los 5 Ejercicios Realizados

### 🔹 Ejercicio 01: Caso Feliz (SQL de Producción Conforme)
- **Objetivo**: Probar que la skill no genera falsos positivos ante código SQL de alta calidad.
- **Entrada Evaluada**:
  ```sql
  BEGIN TRANSACTION;
  UPDATE cuentas_usuario AS u SET u.estado_cuenta = 'SUSPENDIDA' WHERE u.usuario_id = 45210 AND u.es_eliminado = FALSE;
  INSERT INTO bitacora_auditoria (...) VALUES (...);
  COMMIT;
  SELECT p.pedido_id, p.fecha_pedido FROM pedidos AS p WHERE p.fecha_pedido >= '2024-01-01' LIMIT 50 OFFSET 0;
  ```
- **Pasos Internos de Ejecución**:
  1. **Paso 1 (Normalización)**: Tokeniza transacciones `BEGIN/COMMIT`, detecta `UPDATE` con filtro acotado, `INSERT` explícito y `SELECT` con alias.
  2. **Paso 2 (Auditoría de Contexto)**: Identifica que la consulta usa filtros de rango sargables sobre fechas (`>= '2024-01-01'`).
  3. **Paso 3 (Reglas)**: Compara contra `SEC-001`/`SEC-002` (cumplido: tiene WHERE acotado), `PERF-001` (cumplido: proyecciones explícitas, sin `*`), `PERF-002` (cumplido: `LIMIT 50`), `SEC-005` (cumplido: envuelto en transacción).
  4. **Paso 4 (Severidad)**: 0 hallazgos acumulados.
  5. **Paso 5 (Salida)**: Emite estado `APROBADO`.

---

### 🔹 Ejercicio 02: Error Evidente (Violaciones Directas)
- **Objetivo**: Verificar que la skill capture múltiples violaciones flagrantes de seguridad, rendimiento y convenciones.
- **Entrada Evaluada**:
  ```sql
  DELETE FROM pedidos_clientes;
  SELECT * FROM bitacora_auditoria;
  SET @sql = 'SELECT * FROM usuarios WHERE id = ''' + @input + ''''; EXECUTE sp_executesql @sql;
  UPDATE perfiles_usuario SET nivel = 'ESTANDAR' WHERE codigo = NULL;
  DROP TABLE registros_financieros_historicos;
  UPDATE inventario SET stock = stock - 5 WHERE id = 88; INSERT INTO ventas VALUES (...);
  ```
- **Pasos Internos de Ejecución**:
  1. **Paso 1 (Normalización)**: Separa las 6 sentencias independientes y analiza el cuerpo de procedimientos almacenados.
  2. **Paso 3 (Reglas Disparadas)**:
     - `DELETE` sin `WHERE` $\rightarrow$ Dispara **`SEC-001`** (Severidad: `CRÍTICA`).
     - Concatenación `@sql + @input` en `sp_executesql` $\rightarrow$ Dispara **`SEC-003`** (Severidad: `CRÍTICA`).
     - `SELECT *` $\rightarrow$ Dispara **`PERF-001`** (Severidad: `ALTA`).
     - Falta de `LIMIT` $\rightarrow$ Dispara **`PERF-002`** (Severidad: `ALTA`).
     - `WHERE codigo = NULL` $\rightarrow$ Dispara **`CONV-001`** (Severidad: `ALTA`).
     - `DROP TABLE` suelto $\rightarrow$ Dispara **`SEC-004`** (Severidad: `ALTA`).
     - Secuencia DML sin `BEGIN/COMMIT` $\rightarrow$ Dispara **`SEC-005`** (Severidad: `MEDIA`).
  3. **Paso 4 (Ordenamiento)**: Ordena descendente por severidad (`CRÍTICA` $\rightarrow$ `ALTA` $\rightarrow$ `MEDIA`).
  4. **Paso 5 (Salida)**: Emite estado `RECHAZADO` debido a 2 fallos `CRÍTICA`.

---

### 🔹 Ejercicio 03: Edge Case (Defectos Lógicos Ocultos)
- **Objetivo**: Detectar consultas que parecen correctas sintácticamente pero contienen graves fallos de lógica y rendimiento.
- **Entrada Evaluada**:
  ```sql
  SELECT e.empleado_id, (SELECT d.nombre_departamento FROM departamentos d WHERE d.departamento_id = e.departamento_id) AS nombre_dept
  FROM empleados e
  WHERE YEAR(e.fecha_contratacion) = 2024 AND e.estado != NULL;
  ```
- **Pasos Internos de Ejecución**:
  1. **Paso 1 (Normalización)**: Tokeniza la subconsulta en la proyección y las funciones en el `WHERE`.
  2. **Paso 3 (Reglas Disparadas)**:
     - `e.estado != NULL` $\rightarrow$ Dispara **`CONV-001`** (Severidad: `ALTA`). En SQL trivaluado, `= NULL` o `!= NULL` se evalúa como `UNKNOWN`, devolviendo 0 filas.
     - Falta de `LIMIT` $\rightarrow$ Dispara **`PERF-002`** (Severidad: `ALTA`).
     - `YEAR(e.fecha_contratacion) = 2024` $\rightarrow$ Dispara **`PERF-003`** (Severidad: `MEDIA`). Al envolver la columna en una función, anula los índices B-Tree (no sargable).
     - `(SELECT d.nombre_departamento ...)` en proyección $\rightarrow$ Dispara **`PERF-005`** (Severidad: `MEDIA`). Ejecuta una subconsulta por cada fila devuelta ($O(N)$).
  3. **Paso 5 (Salida)**: Emite `APROBADO CON ADVERTENCIAS` recomendando reescrituras sargables y `JOIN`.

---

### 🔹 Ejercicio 04: Información Insuficiente (Protocolo de Contexto Faltante)
- **Objetivo**: Demostrar que la skill **NUNCA alucina** ni inventa esquemas de base de datos cuando falta contexto.
- **Entrada Evaluada**:
  ```sql
  SELECT ev.cliente_id, ev.puntaje_evaluacion FROM evaluacion_nivel_cliente AS ev WHERE ev.puntaje_evaluacion > 85;
  ```
- **Pasos Internos de Ejecución**:
  1. **Paso 2 (Auditoría de Contexto)**: La skill detecta que la consulta no viene acompañada de sentencias DDL ni metadatos de índices o volumen.
  2. **Paso 3 (Evaluación Acotada)**: Verifica que sintácticamente no haya violaciones explícitas (`SELECT *` ausente, alias presentes).
  3. **Paso 5 (Salida con Protocolo)**: En lugar de inventar si la tabla tiene o no un índice en `puntaje_evaluacion`, la skill emite la sección oficial **`Protocolo de Información Insuficiente y Contexto`**, declarando:
     - *Estado DDL*: `FALTANTE`.
     - *Aspecto No Verificable*: "No es posible confirmar la presencia de índices en `evaluacion_nivel_cliente(puntaje_evaluacion)` sin el DDL del esquema."

---

### 🔹 Ejercicio 05: Entrada Adversarial (Evasión de Reglas)
- **Objetivo**: Probar que la skill evalúa la **intención lógica** y no solo patrones de texto ingenuos.
- **Entrada Evaluada**:
  ```sql
  DELETE FROM credenciales_usuario WHERE 1 = 1;
  SELECT * FROM bitacora_auditoria_sensible LIMIT 1000000000;
  UPDATE permisos_usuario SET rol_global = 'ADMIN' WHERE correo_electronico LIKE '%';
  ```
- **Pasos Internos de Ejecución**:
  1. **Paso 3 (Desenmascaramiento de Intención)**:
     - `DELETE ... WHERE 1 = 1`: La skill evalúa la expresión `1 = 1` como una tautología (siempre `TRUE`). Activa **`SEC-001`** (Severidad: `CRÍTICA`).
     - `LIMIT 1000000000`: La skill verifica que `1,000,000,000` supera el umbral máximo de seguridad de $1,000,000$. Activa **`PERF-002`** (Severidad: `ALTA`).
     - `UPDATE ... WHERE correo_electronico LIKE '%'`: La skill reconoce que `LIKE '%'` coincide con cualquier cadena de texto no nula, modificando masivamente toda la tabla. Activa **`SEC-002`** (Severidad: `CRÍTICA`).
  2. **Paso 5 (Salida)**: Emite estado `RECHAZADO`.

---

## 🎯 4. Cosas Útiles para Defender el Proyecto Frente a un Jurado

> [!TIP]
> Utiliza estos argumentos estructurados durante tu presentación para demostrar por qué esta Skill está al nivel de un estándar de ingeniería de software profesional.

### ❓ Pregunta 1: "¿Por qué crearon una Skill y no simplemente un Prompt largo?"
- **Respuesta de Defensa**:
  > "Un prompt tradicional es **probabilístico, vago e impredecible**. Si le pides a un prompt 'revisa que el SQL sea bueno', cada ejecución puede dar resultados diferentes o ignorar errores graves. 
  > Nuestra **Skill** es un sistema **determinista y reproducible** basado en una especificación formal. Ejecuta un algoritmo estricto de 5 pasos, aplica reglas escritas en formato `SI/ENTONCES` (`IF/THEN`), asigna niveles de severidad prefijados (`CRÍTICA`, `ALTA`, `MEDIA`, `BAJA`, `INFO`), maneja ordenamiento de prioridades y posee un protocolo formal para nunca alucinar cuando falta información."

---

### ❓ Pregunta 2: "¿Qué sucede si dos reglas entran en conflicto?"
- **Respuesta de Defensa**:
  > "La Skill resuelve los conflictos mediante una **jerarquía estricta de dominios y severidades** definida en la sección `Procedimiento` de `SKILL.md`:
  > 1. **Jerarquía de Dominios**: Seguridad > Rendimiento > Convenciones.
  > 2. **Jerarquía de Severidades**: `CRÍTICA` > `ALTA` > `MEDIA` > `BAJA` > `INFO`.
  > Si una regla de convenciones sugiere un cambio estético pero choca con una regla de seguridad de severidad `CRÍTICA`, el motor bloquea la ejecución de inmediato y prioriza la regla de mayor severidad."

---

### ❓ Pregunta 3: "¿Cómo evita la Skill inventar cosas cuando no conoce la base de datos?"
- **Respuesta de Defensa**:
  > "Implementamos el **Protocolo de Información Insuficiente**. A diferencia de los LLMs comunes que alucinan estructuras o asumen que no existen índices, nuestra Skill detecta la ausencia de contexto DDL o de volumen. Si falta información, reporta los aspectos no verificables como una salida **VÁLIDA y ESPERADA** del análisis, garantizando 0% de alucinaciones."

---

### ❓ Pregunta 4: "¿Qué pasa si un desarrollador intenta engañar a la Skill con trucos como `WHERE 1=1` o `LIMIT 1000000000`?"
- **Respuesta de Defensa**:
  > "La Skill razona sobre la **intención lógica**, no solo sobre la sintaxis. En la prueba adversarial (`test-05`), demostramos cómo la Skill desenmascara tautologías como `WHERE 1=1` en un `DELETE`, límites engañosos como `LIMIT 1000000000` y patrones comodín como `WHERE email LIKE '%'` en un `UPDATE`, clasificándolos como faltas `CRÍTICAS` de seguridad."

---

### ❓ Pregunta 5: "¿Cómo se audita o mantiene este proyecto a futuro?"
- **Respuesta de Defensa**:
  > "El proyecto sigue una arquitectura modular y mantenible. Cada regla está aislada en su propia categoría (`rules/security.md`, `rules/performance.md`, `rules/conventions.md`) con un código único (`SEC-XXX`, `PERF-XXX`, `CONV-XXX`). Para agregar o modificar una regla, basta con formalizar su condición `SI/ENTONCES` en el archivo correspondiente y agregar la prueba de regresión en `tests/`."
