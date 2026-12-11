/* ************************************************************************************* */
/* ------------------------------ AUTOMATIZACIÓN DE BBDD ------------------------------- */
/* ---------------------------- VIEWS, TRIGGERS, PROCEDURES ---------------------------- */
/* ----------------- VISTAS, DISPARADORES, PROCEDIMIENTOS ALMACENADOS ------------------ */
/* ------------------------------------------------------------------------------------- */
/* ************************************************************************************* */
/* ------------------------------------------------------------------------------------- */
/* 1. VIEWS                                                                              */
/* 1.1. Crear Vista : ........... CREATE VIEW _ AS SELECT _ FROM _ WHERE _               */
/* 1.2. Usar Vista : ............ SELECT _ FROM _                                        */
/* 1.3. Modificar Vista : ....... ALTER VIEW _ AS SELECT _ FROM _ WHERE _                */
/* 1.4. Eliminar Vista : ........ DROP VIEW _                                            */
/* 2. TRIGGERS                                                                           */
/* 2.1. Trigger Insertar : ...... CREATE TRIGGER _ BEFORE/AFTER INSERT ON _ BEGIN/END    */
/* 2.2. Trigger Actualizar : .... CREATE TRIGGER _ BEFORE/AFTER UPDATE ON _ BEGIN/END    */
/* 2.3. Trigger Eliminar : ...... CREATE TRIGGER _ BEFORE/AFTER DELETE ON _ BEGIN/END    */
/* 2.4. Eliminar Trigger : ...... DROP TRIGGER _                                         */
/* 3. PROCEDURES                                                                         */
/* 3.1. Crear Procedure : ....... DELIMITER, CREATE PROCEDURE _ BEFORE/AFTER, BEGIN/END  */
/* 3.2. Usar Procedure  : ....... CALL _                                                 */
/* 3.3. Eliminar Procedure : .... DROP PROCEDURE _                                       */
/* 4. TRIGGERS Y PROCEDURES                                                              */
/* 4.1. Crear Usuario: .......... DELIMITER, CREATE PROCEDURE _ BEFORE/AFTER, BEGIN/END  */
/* ------------------------------------------------------------------------------------- */
/* BIBLIOGRAFÍA                                                                          */
/* ------------------------------------------------------------------------------------- */
/* ************************************************************************************* */
/* EN CONSOLA: XAMPP / SHELL / cd mysql/bin / mysql -h localhost -u root -p / ENTER      */
/* ************************************************************************************* */
/*                                                                                       */
/* NOTAS PARA USAR ESTE ARCHIVO (base de datos db_sigap v4)                              */
/* - Primero: USE db_sigap; cargar 01_db_SIGAP_v4.sql y 03_db_dml_datos.sql.             */
/* - Ejecutar ESTE archivo DESPUES de cargar los datos: los triggers de stock insertan   */
/*   movimientos de inventario automaticamente; si ya existieran cuando se cargan los    */
/*   datos de prueba, cada detalle_venta generaria un movimiento duplicado.              */
/* - Ejecutar 04_db_dml_una_tabla_SIGAP.sql ANTES de este archivo: sus INSERT            */
/*   "incorrectos" esperan los errores de las tablas, no los de los triggers.            */
/* - Ejecutar por bloques (una seccion a la vez). Para ejecutarlo todo de corrido,       */
/*   se pueden quitar los comentarios de prueba que fallan a proposito (marcados).       */
/* - SIGAP no guarda totales ni stock en columnas (3FN): se calculan con vistas          */
/*   (v_venta_total, v_producto_stock). Por eso no hay triggers que "sumen" totales.     */
/* - Los datos se auditan en la tabla bitacora (no se crean tablas de registro nuevas).  */
/* - Las contrasenas se guardan con SHA2(...,256) (demostrativo; en produccion bcrypt).  */
/* - Este archivo es identico en 02_procedures.sql y 03_triggers.sql, igual que los      */
/*   originales: cada uno puede ejecutarse por separado.                                 */
/* ************************************************************************************* */

USE db_sigap;


/* ************************************************************************************* */
/* ------------------------------------------------------------------------------------- */
/* ------------------------------------- 1. VIEWS -------------------------------------- */
/* --------------------------------------- VISTAS -------------------------------------- */
/* ------------------------------------------------------------------------------------- */
/* ************************************************************************************* */

-- ------------------------------------------------------------------------------------- --
-- 1.1. Crear Vista. ------------------------------------------------------------------- --
--      CREATE VIEW _ AS SELECT _ FROM _ WHERE _ : ------------------------------------- --
-- ------------------------------------------------------------------------------------- --
## Consultar los Usuarios
CREATE VIEW VW_USUARIOS AS
SELECT
	R.id_rol,
	R.nombre AS nombre_rol,
    U.id_usuario,
    U.nombre AS nombres_user,
    U.apellido AS apellidos_user,
    U.correo AS correo_user
FROM rol AS R
INNER JOIN usuario AS U
ON R.id_rol = U.id_rol;

-- ------------------------------------------------------------------------------------- --
## Consultar Usuario Registrado (la vista NO expone la contrasena)
CREATE VIEW VW_CREDENTIAL AS
SELECT
	R.id_rol,
    R.nombre AS nombre_rol,
    U.id_usuario,
    U.nombre AS nombres_user,
    U.apellido AS apellidos_user,
    U.correo AS correo_user,
    U.telefono AS telefono_user,
    U.fecha_registro,
    U.estado
FROM rol AS R
INNER JOIN usuario AS U
ON R.id_rol = U.id_rol;


-- ------------------------------------------------------------------------------------- --
## Stock, precio de venta y subtotal (el stock sale de v_producto_stock)
CREATE VIEW VW_INVENTARIO_STOCK AS
SELECT
C.nombre AS categoria,
P.id_producto AS codigo,
P.nombre AS nombre,
S.stock AS stock,
P.precio AS precio_venta,
S.stock * P.precio AS subtotal_stock
FROM categoria AS C
INNER JOIN producto AS P
ON C.id_categoria = P.id_categoria
INNER JOIN v_producto_stock AS S
ON P.id_producto = S.id_producto
WHERE P.eliminado_en IS NULL
ORDER BY C.nombre ASC;

-- ------------------------------------------------------------------------------------- --
## Inventario de ventas (solo ventas Pendiente, En proceso, Enviada o Entregada)
CREATE VIEW VW_INVENTARIO_VENTAS AS
SELECT
C.nombre AS categoria,
P.id_producto AS codigo,
P.nombre AS nombre,
IFNULL(SUM(CASE WHEN V.id_venta IS NOT NULL THEN DV.cantidad ELSE 0 END),0) AS cant_venta,
P.precio AS precio_venta,
IFNULL(SUM(CASE WHEN V.id_venta IS NOT NULL THEN DV.cantidad * DV.precio_unitario ELSE 0 END),0) AS subtotal_ventas
FROM categoria AS C
INNER JOIN producto AS P
ON C.id_categoria = P.id_categoria
LEFT JOIN detalle_venta AS DV
ON P.id_producto = DV.id_producto
LEFT JOIN venta AS V
ON DV.id_venta = V.id_venta
AND V.estado IN ('Pendiente','En proceso','Enviada','Entregada')
AND V.eliminado_en IS NULL
WHERE P.eliminado_en IS NULL
GROUP BY C.nombre, P.id_producto, P.nombre, P.precio
ORDER BY P.id_producto;

-- ------------------------------------------------------------------------------------- --
## Inventario de compras (productos pedidos a proveedores, pedido no Cancelado)
CREATE VIEW VW_INVENTARIO_COMPRAS AS
SELECT
C.nombre AS categoria,
P.id_producto AS codigo,
P.nombre AS nombre,
IFNULL(SUM(CASE WHEN E.id_pedido IS NOT NULL THEN DP.cantidad ELSE 0 END),0) AS cant_compra,
IFNULL(ROUND(
	SUM(CASE WHEN E.id_pedido IS NOT NULL THEN DP.cantidad * DP.precio_unitario END) /
	NULLIF(SUM(CASE WHEN E.id_pedido IS NOT NULL AND DP.precio_unitario IS NOT NULL THEN DP.cantidad END),0)
,2),0) AS precio_compra,
IFNULL(SUM(CASE WHEN E.id_pedido IS NOT NULL THEN DP.cantidad * DP.precio_unitario END),0) AS subtotal_compras
FROM categoria AS C
INNER JOIN producto AS P
ON C.id_categoria = P.id_categoria
LEFT JOIN detalle_pedido AS DP
ON P.id_producto = DP.id_producto
LEFT JOIN v_pedido_estado_actual AS E
ON DP.id_pedido = E.id_pedido
AND E.estado_actual <> 'Cancelado'
WHERE P.eliminado_en IS NULL
GROUP BY C.nombre, P.id_producto, P.nombre
ORDER BY P.id_producto;

-- ------------------------------------------------------------------------------------- --
CREATE VIEW VW_INVENTARIO_PARCIAL AS
SELECT STOCK.categoria, STOCK.codigo, STOCK.nombre, STOCK.stock, STOCK.precio_venta,
STOCK.subtotal_stock, VENTAS.cant_venta, VENTAS.subtotal_ventas, COMPRAS.cant_compra,
COMPRAS.precio_compra, COMPRAS.subtotal_compras,
(STOCK.subtotal_stock + VENTAS.subtotal_ventas) - COMPRAS.subtotal_compras AS gan_bruta,
VENTAS.subtotal_ventas - COMPRAS.subtotal_compras AS gan_neta
FROM VW_INVENTARIO_STOCK AS STOCK
LEFT JOIN VW_INVENTARIO_VENTAS AS VENTAS
ON STOCK.codigo = VENTAS.codigo
LEFT JOIN VW_INVENTARIO_COMPRAS AS COMPRAS
ON STOCK.codigo = COMPRAS.codigo
ORDER BY STOCK.codigo;

-- ------------------------------------------------------------------------------------- --
CREATE VIEW VW_TOTALES AS
SELECT
SUM(subtotal_stock) AS total_stock,
SUM(subtotal_ventas) AS total_ventas,
SUM(subtotal_compras) AS total_compras,
SUM(gan_bruta) AS total_gan_bruta,
SUM(gan_neta) AS total_gan_neta
FROM VW_INVENTARIO_PARCIAL;

-- ------------------------------------------------------------------------------------- --
CREATE VIEW VW_TOTALES_INVENTARIO AS
SELECT SUM(subtotal_stock) AS total_stock
FROM VW_INVENTARIO_STOCK;

-- ------------------------------------------------------------------------------------- --
## Productos de la categoría 1 (Panela en bloque)
CREATE VIEW VW_PRODUCTOS_BLOQUE AS
SELECT C.nombre AS nombre_categoria, P.nombre AS nombre_producto, P.precio AS precio_producto
FROM categoria AS C
INNER JOIN producto AS P
ON C.id_categoria = P.id_categoria
WHERE C.id_categoria = 1
AND P.eliminado_en IS NULL;

-- ------------------------------------------------------------------------------------- --
## Productos de la categoría 4 (Panela saborizada)
CREATE VIEW VW_PRODUCTOS_SABORIZADOS
(categoria, nombre, precio) AS
SELECT C.nombre, P.nombre, P.precio
FROM categoria AS C
INNER JOIN producto AS P
ON C.id_categoria = P.id_categoria
WHERE C.id_categoria = 4
AND P.eliminado_en IS NULL;

-- ------------------------------------------------------------------------------------- --
## Productos de la categoría 3 (Panela granulada)
CREATE VIEW VW_PRODUCTOS_GRANULADOS AS
SELECT
	C.nombre AS categoria,
	P.nombre AS producto,
	P.precio AS precio
FROM categoria AS C
INNER JOIN producto AS P
ON C.id_categoria = P.id_categoria
WHERE C.id_categoria = 3
AND P.eliminado_en IS NULL;

-- Las vistas se actualizan solas cuando cambian los datos de las tablas base:
UPDATE producto SET
	precio = precio + 200
WHERE nombre = 'Panela con jengibre 500 g';

-- ------------------------------------------------------------------------------------- --
-- 1.2. Usar Vista. -------------------------------------------------------------------- --
--      SELECT _ FROM _ : -------------------------------------------------------------- --
-- ------------------------------------------------------------------------------------- --
SELECT * FROM VW_CREDENTIAL;
SELECT * FROM VW_USUARIOS;
SELECT * FROM VW_INVENTARIO_STOCK;
SELECT * FROM VW_INVENTARIO_VENTAS;
SELECT * FROM VW_INVENTARIO_COMPRAS;
SELECT * FROM VW_INVENTARIO_PARCIAL;
SELECT * FROM VW_TOTALES;
SELECT * FROM VW_PRODUCTOS_BLOQUE;
SELECT * FROM VW_PRODUCTOS_SABORIZADOS;
SELECT * FROM VW_PRODUCTOS_GRANULADOS;

-- ------------------------------------------------------------------------------------- --
-- 1.3. Modificar Vista. --------------------------------------------------------------- --
--      ALTER VIEW _ AS SELECT _ FROM _ WHERE _ : -------------------------------------- --
-- ------------------------------------------------------------------------------------- --
ALTER VIEW VW_PRODUCTOS_SABORIZADOS
(categoria, nombre, precio) AS
SELECT C.nombre, P.nombre, P.precio
FROM categoria AS C
INNER JOIN producto AS P
ON C.id_categoria = P.id_categoria
WHERE C.id_categoria = 2
AND P.eliminado_en IS NULL;

-- ------------------------------------------------------------------------------------- --
-- 1.4. Eliminar Vista. ---------------------------------------------------------------- --
--      DROP VIEW : -------------------------------------------------------------------- --
-- ------------------------------------------------------------------------------------- --
DROP VIEW VW_CREDENTIAL;
DROP VIEW VW_USUARIOS;
DROP VIEW VW_INVENTARIO_STOCK;
DROP VIEW VW_INVENTARIO_VENTAS;
DROP VIEW VW_INVENTARIO_COMPRAS;
DROP VIEW VW_INVENTARIO_PARCIAL;
DROP VIEW VW_TOTALES;
DROP VIEW VW_TOTALES_INVENTARIO;
DROP VIEW VW_PRODUCTOS_BLOQUE;
DROP VIEW VW_PRODUCTOS_SABORIZADOS;
DROP VIEW VW_PRODUCTOS_GRANULADOS;


/* ************************************************************************************* */
/* ------------------------------------ 2. TRIGGERS ------------------------------------ */
/* ------------------------------------ DISPARADORES ----------------------------------- */
/* ************************************************************************************* */

-- ------------------------------------------------------------------------------------- --
-- 2.1. Trigger Insertar. -------------------------------------------------------------- --
--      CREATE TRIGGER _ BEFORE/AFTER INSERT ON _ BEGIN/END : -------------------------- --
-- ------------------------------------------------------------------------------------- --

-- -------------------------------------------------------------------------------------
## AFTER/INSERT Después de Insertar usuario - Registrar en la bitácora
DROP TRIGGER IF EXISTS usuario_ai;

DELIMITER $$
CREATE TRIGGER usuario_ai
	AFTER INSERT ON usuario
	FOR EACH ROW
BEGIN
	INSERT INTO bitacora (id_usuario, accion, entidad, id_registro, detalle)
	VALUES (NEW.id_usuario, 'CREAR', 'usuario', NEW.id_usuario,
	        CONCAT('Registro de usuario ', NEW.correo));
END;$$
DELIMITER ;

-- -------------------------------------------------------------------------------------
## Lista de productos vendidos (BEFORE INSERT): impedir vender más de lo que hay en stock
##   Solo se valida cuando la venta es real (no cotización, carrito ni cancelada).
DROP TRIGGER IF EXISTS detalle_venta_stock_bi;

DELIMITER $$
CREATE TRIGGER detalle_venta_stock_bi
	BEFORE INSERT ON detalle_venta
	FOR EACH ROW
BEGIN
	DECLARE v_estado VARCHAR(20);
	DECLARE v_stock INT;
	SELECT estado INTO v_estado FROM venta WHERE id_venta = NEW.id_venta;
	SELECT IFNULL(SUM(cantidad),0) INTO v_stock
	FROM movimiento_inventario WHERE id_producto = NEW.id_producto;
	IF v_estado NOT IN ('Cotizacion','En carrito','Cancelada') AND v_stock < NEW.cantidad THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Stock insuficiente para registrar la venta';
	END IF;
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
## Lista de productos vendidos (AFTER INSERT): descontar el stock con un movimiento
##   Es AFTER porque movimiento_inventario tiene una FK hacia detalle_venta: la fila
##   del detalle debe existir antes de registrar el movimiento.
DROP TRIGGER IF EXISTS detalle_venta_stock_ai;

DELIMITER $$
CREATE TRIGGER detalle_venta_stock_ai
	AFTER INSERT ON detalle_venta
	FOR EACH ROW
BEGIN
	DECLARE v_estado VARCHAR(20);
	DECLARE v_usuario INT UNSIGNED;
	SELECT estado, IFNULL(id_vendedor, id_cliente) INTO v_estado, v_usuario
	FROM venta WHERE id_venta = NEW.id_venta;
	IF v_estado NOT IN ('Cotizacion','En carrito','Cancelada') THEN
		INSERT INTO movimiento_inventario
		(id_producto, id_usuario, id_detalle_venta, tipo, cantidad, observacion)
		VALUES
		(NEW.id_producto, v_usuario, NEW.id_detalle_venta, 'Salida por venta',
		 -NEW.cantidad, 'Salida automatica por venta');
	END IF;
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
## Fase de pedido "Llegada" (AFTER INSERT): sumar al stock los productos del pedido
DROP TRIGGER IF EXISTS fase_pedido_llegada_ai;

DELIMITER $$
CREATE TRIGGER fase_pedido_llegada_ai
	AFTER INSERT ON fase_pedido
	FOR EACH ROW
BEGIN
	IF NEW.estado = 'Llegada' THEN
		INSERT INTO movimiento_inventario
		(id_producto, id_usuario, id_detalle_pedido, tipo, cantidad, observacion)
		SELECT DP.id_producto, NEW.id_usuario, DP.id_detalle_pedido,
		       'Entrada por pedido', DP.cantidad, 'Entrada automatica por llegada del pedido'
		FROM detalle_pedido AS DP
		WHERE DP.id_pedido = NEW.id_pedido;
	END IF;
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
## Puntuación (BEFORE INSERT): solo se puede puntuar una venta Entregada
DROP TRIGGER IF EXISTS puntuacion_venta_bi;

DELIMITER $$
CREATE TRIGGER puntuacion_venta_bi
	BEFORE INSERT ON puntuacion
	FOR EACH ROW
BEGIN
	DECLARE v_estado VARCHAR(20);
	SELECT estado INTO v_estado FROM venta WHERE id_venta = NEW.id_venta;
	IF v_estado <> 'Entregada' THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Solo se puede puntuar una venta en estado Entregada';
	END IF;
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
## Registrar en la bitácora cada producto nuevo
DROP TRIGGER IF EXISTS producto_ai;

DELIMITER $$
CREATE TRIGGER producto_ai
	AFTER INSERT ON producto
	FOR EACH ROW
BEGIN
	INSERT INTO bitacora (id_usuario, accion, entidad, id_registro, detalle) VALUES
	(NULL, 'CREAR', 'producto', NEW.id_producto,
	 CONCAT('Producto registrado: ', NEW.nombre, ' - precio ', NEW.precio));
END;$$
DELIMITER ;

INSERT INTO producto (id_categoria, nombre, descripcion, precio, stock_minimo) VALUES
(1, 'Panela cuadrada x 24', 'Panela en bloque, caja de 24 unidades', 22000.00, 10);

-- Comprobar: debe aparecer la fila CREAR del producto.
SELECT * FROM bitacora WHERE entidad = 'producto' ORDER BY id_bitacora DESC LIMIT 1;

-- ------------------------------------------------------------------------------------- --
-- 2.2. Trigger Actualizar. ------------------------------------------------------------ --
--      CREATE TRIGGER _ BEFORE/AFTER UPDATE ON _ BEGIN/END : -------------------------- --
-- ------------------------------------------------------------------------------------- --

-- -------------------------------------------------------------------------------------
## Crear el trigger con condicional (BEFORE UPDATE): conserva el precio anterior si el
## precio nuevo es negativo o mayor a 100000
DROP TRIGGER IF EXISTS revisa_precio_bu;

DELIMITER $$
CREATE TRIGGER revisa_precio_bu
BEFORE UPDATE ON producto FOR EACH ROW
BEGIN
	IF (NEW.precio < 0) THEN
		SET NEW.precio = OLD.precio;
	ELSEIF (NEW.precio > 100000) THEN
		SET NEW.precio = OLD.precio;
	END IF;
END;$$
DELIMITER ;
-- -------------------------------------------------------------------------------------
## Actualizar el precio de un producto (normal)
-- -------------------------------------------------------------------------------------
UPDATE producto SET precio = 4800 WHERE id_producto = 1;
-- -------------------------------------------------------------------------------------
## Actualizar el precio de un producto (Si sobrepasa los 100000 -> Trigger)
-- -------------------------------------------------------------------------------------
UPDATE producto SET precio = 850000 WHERE id_producto = 1;
-- -------------------------------------------------------------------------------------
## Actualizar el precio de un producto (Si es negativo -> Trigger)
##   La tabla además tiene el CHECK ck_producto_precio como segunda defensa; según el
##   motor puede responder primero el CHECK con el error 3819 (también rechaza el cambio).
-- -------------------------------------------------------------------------------------
UPDATE producto SET precio = -85 WHERE id_producto = 1;

-- -------------------------------------------------------------------------------------
-- ACTUALIZAR PRECIO DE PRODUCTOS Y UTILIZAR TRIGGER PARA ALMACENAR EN LA BITACORA
-- -------------------------------------------------------------------------------------
## No se crea una tabla 'productos_actualizados': SIGAP ya tiene la tabla bitacora
-- -------------------------------------------------------------------------------------
## Crear un Trigger: (AFTER, para registrar solo el precio que quedó guardado)
-- -------------------------------------------------------------------------------------
DROP TRIGGER IF EXISTS producto_precio_au;

CREATE TRIGGER producto_precio_au AFTER UPDATE ON producto
FOR EACH ROW INSERT INTO bitacora (id_usuario, accion, entidad, id_registro, detalle)
SELECT NULL, 'EDITAR', 'producto', NEW.id_producto,
       CONCAT('precio ', OLD.precio, ' -> ', NEW.precio, ' por ', CURRENT_USER())
FROM DUAL
WHERE OLD.precio <> NEW.precio;
-- -------------------------------------------------------------------------------------
## UPDATE: Actualizar el precio (4800 a 5000) del producto 1 y comprobar
-- -------------------------------------------------------------------------------------
UPDATE producto SET
precio = precio + 200
WHERE id_producto = 1;

SELECT * FROM bitacora WHERE accion = 'EDITAR' ORDER BY id_bitacora DESC LIMIT 1;

-- -------------------------------------------------------------------------------------
## Cambio de estado de una venta (AFTER UPDATE): cancelar devuelve el stock y confirmar
## una cotización o un carrito lo descuenta
-- -------------------------------------------------------------------------------------
DROP TRIGGER IF EXISTS venta_estado_au;

DELIMITER $$
CREATE TRIGGER venta_estado_au
	AFTER UPDATE ON venta
	FOR EACH ROW
BEGIN
	DECLARE v_usuario INT UNSIGNED;
	SET v_usuario = IFNULL(NEW.id_vendedor, NEW.id_cliente);
	IF NEW.estado = 'Cancelada' AND OLD.estado NOT IN ('Cotizacion','En carrito','Cancelada') THEN
		INSERT INTO movimiento_inventario
		(id_producto, id_usuario, id_detalle_venta, tipo, cantidad, observacion)
		SELECT DV.id_producto, v_usuario, DV.id_detalle_venta, 'Reversion por cancelacion',
		       DV.cantidad, 'Reversion automatica por cancelacion de la venta'
		FROM detalle_venta AS DV
		WHERE DV.id_venta = NEW.id_venta;
	ELSEIF OLD.estado IN ('Cotizacion','En carrito')
	   AND NEW.estado IN ('Pendiente','En proceso','Enviada','Entregada') THEN
		INSERT INTO movimiento_inventario
		(id_producto, id_usuario, id_detalle_venta, tipo, cantidad, observacion)
		SELECT DV.id_producto, v_usuario, DV.id_detalle_venta, 'Salida por venta',
		       -DV.cantidad, 'Salida automatica al confirmar la venta'
		FROM detalle_venta AS DV
		WHERE DV.id_venta = NEW.id_venta;
	END IF;
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
-- 2.3. Trigger Eliminar. -------------------------------------------------------------- --
--      CREATE TRIGGER _ BEFORE/AFTER DELETE ON _ BEGIN/END : -------------------------- --
-- ------------------------------------------------------------------------------------- --

-- -------------------------------------------------------------------------------------
-- ELIMINAR UN REGISTRO DE PRODUCTOS Y UTILIZAR TRIGGER PARA ALMACENAR EN LA BITACORA
-- -------------------------------------------------------------------------------------
## No se crea una tabla 'productos_eliminados': el registro queda en bitacora
-- -------------------------------------------------------------------------------------
## Crear un Trigger: (AFTER DELETE)
-- -------------------------------------------------------------------------------------
DROP TRIGGER IF EXISTS producto_ad;

CREATE TRIGGER producto_ad AFTER DELETE ON producto
FOR EACH ROW INSERT INTO bitacora (
	id_usuario, accion, entidad, id_registro, detalle
) VALUES (
	NULL, 'ELIMINAR', 'producto', OLD.id_producto, CONCAT('Producto eliminado: ', OLD.nombre)
);
-- -------------------------------------------------------------------------------------
## DELETE: Eliminar un Registro de la Tabla producto y comprobar
##   (solo se pueden borrar productos sin ventas, pedidos ni movimientos: FK RESTRICT)
-- -------------------------------------------------------------------------------------
DELETE FROM producto WHERE nombre = 'Panela cuadrada x 24';

SELECT * FROM bitacora WHERE accion = 'ELIMINAR' ORDER BY id_bitacora DESC LIMIT 1;

-- ------------------------------------------------------------------------------------- --
-- 2.4. Eliminar Trigger. -------------------------------------------------------------- --
--      DROP TRIGGER _ : --------------------------------------------------------------- --
-- ------------------------------------------------------------------------------------- --
##  ELIMINAR UN TRIGGER
-- -------------------------------------------------------------------------------------
DROP TRIGGER producto_ai;
-- -------------------------------------------------------------------------------------
-- MODIFICAR UN TRIGGER
-- -------------------------------------------------------------------------------------
## MySQL no tiene ALTER TRIGGER: se elimina y se vuelve a crear con el cambio.
## Modificar el Trigger producto_ad para guardar también el precio y la cuenta de MySQL
-- -------------------------------------------------------------------------------------
DROP TRIGGER IF EXISTS producto_ad;
CREATE TRIGGER producto_ad AFTER DELETE ON producto
FOR EACH ROW INSERT INTO bitacora (
	id_usuario, accion, entidad, id_registro, detalle
) VALUES (
	NULL, 'ELIMINAR', 'producto', OLD.id_producto,
	CONCAT('Producto eliminado: ', OLD.nombre, ' - precio ', OLD.precio, ' por ', CURRENT_USER())
);
-- -------------------------------------------------------------------------------------
## DELETE: Eliminar un Registro de la Tabla producto y comprobar
-- -------------------------------------------------------------------------------------
INSERT INTO producto (id_categoria, nombre, descripcion, precio, stock_minimo) VALUES
(1, 'Panela cuadrada x 36', 'Panela en bloque, caja de 36 unidades', 33000.00, 10);

DELETE FROM producto WHERE nombre = 'Panela cuadrada x 36';

SELECT * FROM bitacora WHERE accion = 'ELIMINAR' ORDER BY id_bitacora DESC LIMIT 1;
-- -------------------------------------------------------------------------------------
-- COMPROBAR LOS TRIGGERS DE STOCK, PUNTUACION Y ESTADO DE VENTA
-- -------------------------------------------------------------------------------------
## Vender 2 unidades del producto 1 en la venta 3 (Pendiente): baja el stock en 2
INSERT INTO detalle_venta (id_venta, id_producto, cantidad, precio_unitario)
VALUES (3, 1, 2, 4500.00);

SELECT * FROM v_producto_stock WHERE id_producto = 1;

## Vender 5 unidades del producto 9 (stock 0) -> Trigger (error: Stock insuficiente)
INSERT INTO detalle_venta (id_venta, id_producto, cantidad, precio_unitario)
VALUES (3, 9, 5, 8500.00);

## Cancelar la venta 3: se devuelven las unidades (Reversion por cancelacion)
UPDATE venta SET estado = 'Cancelada' WHERE id_venta = 3;

SELECT * FROM movimiento_inventario WHERE id_detalle_venta IN
(SELECT id_detalle_venta FROM detalle_venta WHERE id_venta = 3);

## Confirmar la cotización 4: pasa a Pendiente y descuenta el stock
UPDATE venta SET estado = 'Pendiente' WHERE id_venta = 4;

## Puntuar una venta que no está Entregada (venta 2) -> Trigger (error)
INSERT INTO puntuacion (id_venta, valor_estrellas, comentario)
VALUES (2, 4, 'Prueba');

## Registrar la llegada del pedido 2: entran sus productos al stock
INSERT INTO fase_pedido (id_pedido, id_usuario, estado)
VALUES (2, 1, 'Llegada');

SELECT * FROM v_producto_stock;


/* ************************************************************************************* */
/* ----------------------------------- 3. PROCEDURES ----------------------------------- */
/* ------------------------------ PROCEDIMIENTOS ALMACENADOS --------------------------- */
/* ************************************************************************************* */

-- ------------------------------------------------------------------------------------- --
-- 3.1. Crear un Procedure. ------------------------------------------------------------ --
--      DELIMITER, CREATE PROCEDURE _ BEFORE/AFTER, BEGIN/END : ------------------------ --
-- ------------------------------------------------------------------------------------- --

-- ------------------------------------------------------------------------------------- --
## Crear Usuario (la contraseña se guarda como hash SHA2 de 256 bits)
DELIMITER $$
CREATE PROCEDURE pa_registrar_usuario(
	IN p_id_rol TINYINT UNSIGNED,
	IN p_nombre VARCHAR(60),
	IN p_apellido VARCHAR(60),
	IN p_correo VARCHAR(100),
	IN p_telefono VARCHAR(20),
	IN p_contrasena VARCHAR(100),
	IN p_acepta_datos TINYINT
)
BEGIN
	INSERT INTO usuario
	(id_rol, nombre, apellido, correo, contrasena, telefono, acepta_datos, fecha_acepta_datos)
	VALUES
	(p_id_rol, p_nombre, p_apellido, p_correo, SHA2(p_contrasena, 256), p_telefono,
	 p_acepta_datos, IF(p_acepta_datos = 1, NOW(), NULL));
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
## Pedidos Entregados (el pedido llegó: su última fase es 'Llegada')
DELIMITER $$
CREATE PROCEDURE pa_pedidos_entregados()
BEGIN
	SELECT P.*, E.estado_actual
	FROM pedido AS P
	INNER JOIN v_pedido_estado_actual AS E
	ON P.id_pedido = E.id_pedido
	WHERE E.estado_actual = 'Llegada';
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
DELIMITER $$
CREATE PROCEDURE pa_pedidos_entregados_param(
	IN p_estado_pedido VARCHAR(30)
)
BEGIN
	SELECT P.*, E.estado_actual
	FROM pedido AS P
	INNER JOIN v_pedido_estado_actual AS E
	ON P.id_pedido = E.id_pedido
	WHERE E.estado_actual = p_estado_pedido;
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
DELIMITER $$
CREATE PROCEDURE pa_actualizar_usuario(
	IN p_id_usuario INT UNSIGNED,
	IN p_id_rol TINYINT UNSIGNED,
	IN p_nombre VARCHAR(60),
	IN p_apellido VARCHAR(60),
	IN p_correo VARCHAR(100),
	IN p_telefono VARCHAR(20)
)
BEGIN
	UPDATE usuario SET
		id_rol = p_id_rol,
		nombre = p_nombre,
		apellido = p_apellido,
		correo = p_correo,
		telefono = p_telefono
	WHERE id_usuario = p_id_usuario;
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
## Total de una venta con IVA. SIGAP no guarda el total (3FN): lo calcula v_venta_total
DROP PROCEDURE IF EXISTS pa_total_venta;

DELIMITER $$
CREATE PROCEDURE pa_total_venta(
	IN p_id_venta INT UNSIGNED
)
BEGIN
	declare precio DECIMAL(12,2);
	SELECT total INTO precio
	FROM v_venta_total
	WHERE id_venta = p_id_venta;
	SELECT p_id_venta AS id_venta,
	       precio AS total_sin_iva,
	       ROUND(precio * 0.19, 2) AS iva,
	       precio + ROUND(precio * 0.19, 2) AS total_con_iva;
END;$$
DELIMITER ;

CALL pa_total_venta(1);

-- -------------------------------------------------------------------------------------
## Crear el Procedimiento Almacenado muestra_clientes()
-- -------------------------------------------------------------------------------------
CREATE PROCEDURE muestra_clientes()
SELECT U.id_usuario, U.nombre, U.apellido, U.correo, U.direccion
FROM usuario AS U
INNER JOIN rol AS R
ON U.id_rol = R.id_rol
WHERE R.nombre = 'Cliente' AND U.direccion LIKE '%Bogota%';
-- -------------------------------------------------------------------------------------
## Llamar el Procedimiento Almacenado muestra_clientes()
-- -------------------------------------------------------------------------------------
CALL muestra_clientes();
-- -------------------------------------------------------------------------------------
-- PROCEDIMIENTO ALMACENADO QUE ACTUALICE EL PRECIO DE UN PRODUCTO (CON PARÁMETROS)
-- -------------------------------------------------------------------------------------
## Crear el Procedimiento Almacenado actualiza_productos()
-- -------------------------------------------------------------------------------------
CREATE PROCEDURE actualiza_productos(n_precio DECIMAL(12,2), codigo INT UNSIGNED)
UPDATE producto SET precio = n_precio
WHERE id_producto = codigo;
-- -------------------------------------------------------------------------------------
## Llamar el Procedimiento Almacenado actualiza_productos()
-- -------------------------------------------------------------------------------------
CALL actualiza_productos(6000, 3);
-- -------------------------------------------------------------------------------------
-- PROCEDIMIENTO ALMACENADO CALCULE LOS AÑOS QUE LLEVA REGISTRADO UN USUARIO
-- -------------------------------------------------------------------------------------
## Crear el Procedimiento Almacenado calcula_antiguedad()
-- -------------------------------------------------------------------------------------
DELIMITER $$
CREATE PROCEDURE calcula_antiguedad(p_id_usuario INT UNSIGNED)
BEGIN
	DECLARE fecha_ingreso DATETIME;
	DECLARE anios INT;
	SELECT fecha_registro INTO fecha_ingreso
	FROM usuario WHERE id_usuario = p_id_usuario;
	SET anios = TIMESTAMPDIFF(YEAR, fecha_ingreso, NOW());
	SELECT anios AS anios_registrado;
END;$$
DELIMITER ;


-- -------------------------------------------------------------------------------------

-- ------------------------------------------------------------------------------------- --
-- 3.2. Usar un Procedure. ------------------------------------------------------------- --
--      CALL _ : ----------------------------------------------------------------------- --
-- ------------------------------------------------------------------------------------- --

-- ------------------------------------------------------------------------------------- --
## Registrar Usuario (rol 4 = Cliente)
CALL pa_registrar_usuario
(4, 'Ezequiel', 'Pantoja', 'ezequiel@sigap.test', '3001230001', 'Demo_SIGAP_2026!', 1);
CALL pa_registrar_usuario
(4, 'Camilo', 'Céspedes', 'camilo@sigap.test', '3001230002', 'Demo_SIGAP_2026!', 1);
-- ------------------------------------------------------------------------------------- --
## Consultar los pedidos que ya llegaron
CALL pa_pedidos_entregados();

-- ------------------------------------------------------------------------------------- --
## Consultar los pedidos según su estado actual
CALL pa_pedidos_entregados_param('Despachado');

-- ------------------------------------------------------------------------------------- --
## Actualizar un Usuario (el correo y el teléfono de Ezequiel)
CALL pa_actualizar_usuario
(9, 4, 'Ezequiel', 'Pantoja', 'ezequiel.pantoja@sigap.test', '3001239999');

-- ------------------------------------------------------------------------------------- --
## Calcular Antigüedad de un usuario
CALL calcula_antiguedad(1);

-- ------------------------------------------------------------------------------------- --
-- 3.3. Eliminar un Procedure. --------------------------------------------------------- --
--      DROP PROCEDURE _ : ------------------------------------------------------------- --
-- ------------------------------------------------------------------------------------- --
DROP PROCEDURE pa_pedidos_entregados;
DROP PROCEDURE pa_pedidos_entregados_param;
DROP PROCEDURE pa_registrar_usuario;


/* ************************************************************************************* */
/* ----------------------------------- 4. TRIGGERS Y ----------------------------------- */
/* ------------------------------------- PROCEDURES ------------------------------------ */
/* ************************************************************************************* */

-- ------------------------------------------------------------------------------------- --

## Registrar Administrador (el trigger usuario_ai registra solo la creación en bitacora)
DELIMITER $$
CREATE PROCEDURE pa_registrar_admin(
	IN p_nombre VARCHAR(60),
	IN p_apellido VARCHAR(60),
	IN p_correo VARCHAR(100),
	IN p_telefono VARCHAR(20),
	IN p_direccion VARCHAR(150),
	IN p_contrasena VARCHAR(100)
)
BEGIN
	INSERT INTO usuario
	(id_rol, nombre, apellido, correo, contrasena, telefono, direccion,
	 acepta_datos, fecha_acepta_datos)
	VALUES
	(1, p_nombre, p_apellido, p_correo, SHA2(p_contrasena, 256), p_telefono, p_direccion,
	 1, NOW());
END;$$
DELIMITER ;

-- ------------------------------------------------------------------------------------- --
CALL pa_registrar_admin
('Albeiro', 'Ramos', 'albeiro.admin@sigap.test', '3001230003', 'Bodega principal SIGAP, Bogota', 'Demo_SIGAP_2026!');

-- Comprobar: el usuario nuevo (rol 1) y su registro en bitacora creado por el trigger.
SELECT id_usuario, id_rol, correo, LEFT(contrasena, 12) AS inicio_hash FROM usuario ORDER BY id_usuario DESC LIMIT 1;
SELECT * FROM bitacora WHERE entidad = 'usuario' ORDER BY id_bitacora DESC LIMIT 1;

/* ************************************************************************************* */
/* ------------------------------------------------------------------------------------- */
/* ----------------------------------- BIBLIOGRAFÍA ------------------------------------ */
/* ------------------------------------------------------------------------------------- */
/* ************************************************************************************* */

-- ------------------------------------------------------------------------------------- --
-- Tutoriales de Programación ya. (s.f.). MySQL ya. Recuperado el 15 de Mayo de 2022,    --
--      de https://www.tutorialesprogramacionya.com/mysqlya/                             --
-- ------------------------------------------------------------------------------------- --
-- Pildoras Informáticas. (16 de Julio de 2015). Curso SQL.                              --
--      Recuperado el 16 de Abril de 2022, de [Archivo de Vídeo]                         --
--      https://www.youtube.com/playlist?list=PLU8oAlHdN5Bmx-LChV4K3MbHrpZKefNwn         --
--      página web                                                                       --
-- ------------------------------------------------------------------------------------- --
