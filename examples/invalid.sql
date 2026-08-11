-- Script SQL No Conforme (Contiene múltiples violaciones severas)

-- Violación 1: SEC-001 (DELETE no acotado sin cláusula WHERE)
DELETE FROM pedidos_clientes;

-- Violación 2: PERF-001 (SELECT *) y PERF-002 (Ausencia de LIMIT)
SELECT * FROM bitacora_auditoria;

-- Violación 3: SEC-003 (Inyección SQL por concatenación dinámica de cadenas)
CREATE PROCEDURE ObtenerCuentaUsuario (@LlaveUsuario VARCHAR(100))
AS
BEGIN
    DECLARE @ConsultaSql NVARCHAR(MAX);
    SET @ConsultaSql = 'SELECT * FROM usuarios WHERE llave_usuario = ''' + @LlaveUsuario + '''';
    EXECUTE sp_executesql @ConsultaSql;
END;

-- Violación 4: CONV-001 (Comparación directa con NULL) y SEC-002 (UPDATE no acotado)
UPDATE perfiles_usuario 
SET nivel_cuenta = 'ESTANDAR' 
WHERE codigo_referido = NULL;

-- Violación 5: SEC-004 (DDL destructivo sin salvaguardas de seguridad)
DROP TABLE registros_financieros_historicos;

-- Violación 6: SEC-005 (Múltiples modificaciones DML sin bloque de transacción)
UPDATE inventario SET cantidad_stock = cantidad_stock - 5 WHERE articulo_id = 88;
INSERT INTO registro_ventas VALUES (88, 5, '2024-05-10');
