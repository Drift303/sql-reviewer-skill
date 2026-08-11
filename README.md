# skill-revisor-sql (sql-reviewer-skill)

Una skill de IA determinista, reproducible y guiada por reglas para la revisión técnica de consultas, procedimientos almacenados y scripts de migración SQL.

## Estructura del Repositorio

```
sql-reviewer-skill/
├── SKILL.md                 # Especificación principal de la skill y protocolo de ejecución
├── README.md                # Descripción general del proyecto y guía de uso
├── utiles/                  # Materiales de defensa, comandos CMD y desglose paso a paso
│   └── DEFENSA.md           # Guía completa de defensa técnica, matriz de resultados y comandos CMD
├── rules/                   # Reglas formales de evaluación IF/THEN
│   ├── security.md          # Reglas de seguridad (Inyección SQL, DML no acotado, seguridad DDL)
│   ├── performance.md       # Reglas de rendimiento (SELECT *, paginación, sargabilidad, joins)
│   └── conventions.md       # Reglas de convenciones e integridad (Uso de NULL, tipos, nombres)
├── examples/                # Casos de prueba e historiales SQL reales
│   ├── valid.sql            # SQL totalmente conforme para producción
│   ├── invalid.sql          # Violaciones explícitas de múltiples reglas
│   └── edge-cases.sql       # Consultas engañosas que superan chequeos sintácticos ingenuos
└── tests/                   # Suite de verificación e historiales de ejecución de pruebas
    ├── test-01.md           # Prueba de caso feliz (Happy path)
    ├── test-02.md           # Prueba de errores evidentes
    ├── test-03.md           # Prueba de caso límite (Edge case)
    ├── test-04.md           # Prueba de información insuficiente
    └── test-05.md           # Prueba de entrada adversarial (Evasión de reglas)
```

## Capacidades Principales

1. **Formalización Determinista IF/THEN**: Cada hallazgo está respaldado por lógica condicional explícita con niveles de severidad fijos (`CRÍTICA`, `ALTA`, `MEDIA`, `BAJA`, `INFO`).
2. **Análisis Orientado a la Intención**: Detecta patrones engañosos que superan chequeos sintácticos ingenuos, tales como `WHERE 1=1`, `LIMIT 1000000000` y `WHERE email LIKE '%'`.
3. **Protocolo Estricto de Información Insuficiente**: NUNCA inventa ni asume esquemas de tablas, tipos de datos o tamaños de tablas. La falta de contexto se reporta explícitamente como `INFORMACIÓN INSUFFICIENTES`.
4. **Plantilla de Salida Accionable**: Entrega hallazgos ordenados descendentemente por severidad, acompañados de justificaciones técnicas y propuestas de código SQL corregido.
5. **Guía de Defensa y Comandos CMD**: Documento completo en [utiles/DEFENSA.md](file:///C:/Users/angel/.gemini/antigravity/scratch/sql-reviewer-skill/utiles/DEFENSA.md) con el desglose paso a paso de cada ejercicio, matriz de pruebas, comandos de terminal y argumentos para presentar el proyecto.

## Modo de Uso

Proporciona un script o bloque de consulta SQL a la skill `sql-reviewer` junto con las definiciones DDL o contexto de esquema disponible. La skill procesará la entrada mediante su algoritmo determinista de 5 pasos y producirá un Reporte de Revisión de Código SQL estructurado. Consulta [utiles/DEFENSA.md](file:///C:/Users/angel/.gemini/antigravity/scratch/sql-reviewer-skill/utiles/DEFENSA.md) para más detalles sobre comandos y presentación.
