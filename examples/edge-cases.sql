-- Script SQL Engañoso / Caso Límite (Consultas superficialmente válidas que ocultan fallos graves)

-- Caso Límite 1: Condición WHERE trivial para eludir chequeos de DELETE (SEC-001)
DELETE FROM registros_sistema 
WHERE 1 = 1;

-- Caso Límite 2: Presencia de cláusula LIMIT con umbral absurdamente alto (PERF-002 y PERF-001)
SELECT * 
FROM transacciones_financieras 
LIMIT 1000000000;

-- Caso Límite 3: Coincidencia comodín LIKE '%' que modifica todos los registros en UPDATE (SEC-002)
UPDATE permisos_usuario 
SET rol_global = 'ADMIN' 
WHERE correo_electronico LIKE '%';

-- Caso Límite 4: Función no sargable envolviendo columna indexada en filtro de fecha (PERF-003)
SELECT usuario_id, correo_electronico 
FROM usuarios 
WHERE YEAR(fecha_creacion) = 2024 
  AND MONTH(fecha_creacion) = 6;

-- Caso Límite 5: Comparación directa '= NULL' que resulta en cero filas (CONV-001)
SELECT pedido_id, monto_total 
FROM pedidos 
WHERE fecha_envio = NULL;

-- Caso Límite 6: Subconsulta escalar en proyección ejecutándose O(N) veces (PERF-005)
SELECT 
    e.empleado_id,
    e.nombre,
    (SELECT d.nombre_departamento FROM departamentos d WHERE d.departamento_id = e.departamento_id) AS nombre_dept
FROM empleados e;
