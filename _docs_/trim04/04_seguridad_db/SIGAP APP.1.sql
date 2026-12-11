USE db_sigap;

DESCRIBE bitacora;

SHOW CREATE TABLE bitacora;

SELECT
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND TABLE_NAME = 'bitacora'
AND REFERENCED_TABLE_NAME IS NOT NULL;

SELECT * FROM usuario;

INSERT INTO bitacora
(id_usuario, accion, entidad, id_registro, detalle)
VALUES
(1, 'PRUEBA', 'sistema', NULL, 'Primera prueba de auditoria de SIGAP');

SELECT
    b.id_bitacora,
    b.id_usuario,
    u.nombre,
    u.apellido,
    b.accion,
    b.entidad,
    b.id_registro,
    b.detalle,
    b.fecha
FROM bitacora b
INNER JOIN usuario u
ON b.id_usuario = u.id_usuario
ORDER BY b.id_bitacora DESC;

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME;

SELECT
    TABLE_NAME,
    CONSTRAINT_NAME,
    DELETE_RULE,
    UPDATE_RULE
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'db_sigap'
ORDER BY TABLE_NAME;

SELECT
    k.TABLE_NAME,
    k.COLUMN_NAME,
    k.CONSTRAINT_NAME,
    c.IS_NULLABLE,
    r.DELETE_RULE
FROM information_schema.KEY_COLUMN_USAGE k
INNER JOIN information_schema.COLUMNS c
    ON k.TABLE_SCHEMA = c.TABLE_SCHEMA
    AND k.TABLE_NAME = c.TABLE_NAME
    AND k.COLUMN_NAME = c.COLUMN_NAME
INNER JOIN information_schema.REFERENTIAL_CONSTRAINTS r
    ON k.CONSTRAINT_SCHEMA = r.CONSTRAINT_SCHEMA
    AND k.CONSTRAINT_NAME = r.CONSTRAINT_NAME
WHERE k.TABLE_SCHEMA = 'db_sigap'
AND r.DELETE_RULE = 'SET NULL';

SELECT
    r.id_rol,
    r.nombre_rol,
    COUNT(u.id_usuario) AS cantidad_usuarios
FROM rol r
LEFT JOIN usuario u
    ON r.id_rol = u.id_rol
GROUP BY r.id_rol, r.nombre_rol
ORDER BY r.id_rol;

SELECT * FROM rol;

DESCRIBE usuario;
SHOW CREATE TABLE usuario;

SELECT
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND TABLE_NAME = 'usuario'
AND REFERENCED_TABLE_NAME IS NOT NULL;

SHOW INDEX FROM usuario;

DESCRIBE rol;

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND REFERENCED_TABLE_NAME = 'rol';

SHOW INDEX FROM rol;

DESCRIBE bitacora;

SELECT
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND TABLE_NAME = 'bitacora'
AND REFERENCED_TABLE_NAME IS NOT NULL;

SHOW INDEX FROM bitacora;

DESCRIBE categoria;

SELECT
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND TABLE_NAME = 'categoria'
AND REFERENCED_TABLE_NAME IS NOT NULL;

SHOW INDEX FROM categoria;

SELECT
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND REFERENCED_TABLE_NAME = 'categoria';

DESCRIBE producto;

SELECT
    CONSTRAINT_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'db_sigap'
AND TABLE_NAME = 'producto'
AND REFERENCED_TABLE_NAME IS NOT NULL;

SHOW INDEX FROM producto;

SHOW CREATE TABLE producto;

SELECT
    CONSTRAINT_NAME,
    CHECK_CLAUSE
FROM information_schema.CHECK_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'db_sigap'
AND CONSTRAINT_NAME IN (
    SELECT CONSTRAINT_NAME
    FROM information_schema.TABLE_CONSTRAINTS
    WHERE TABLE_SCHEMA = 'db_sigap'
    AND TABLE_NAME = 'producto'
    AND CONSTRAINT_TYPE = 'CHECK'
);

SELECT VERSION();

SELECT *
FROM producto
WHERE precio < 0
   OR stock < 0
   OR stock_minimo < 0;
   
ALTER TABLE producto
ADD CONSTRAINT chk_producto_precio
CHECK (precio >= 0),
ADD CONSTRAINT chk_producto_stock
CHECK (stock >= 0),
ADD CONSTRAINT chk_producto_stock_minimo
CHECK (stock_minimo >= 0);

SELECT CURRENT_USER();

USE db_sigap;

SELECT * FROM rol;

CALL sp_verificar_contrasena(
    'prueba.seguridad@sigap.test',
    'Sigap_Prueba_2026!'
);

CALL sp_verificar_contrasena(
    'prueba.seguridad@sigap.test',
    'ClaveIncorrecta123'
);

DROP TABLE bitacora;