-- ============================================================
-- 03_db_dml_datos.sql
-- Proyecto: SIGAP
-- Motor: MySQL 8.0+ / InnoDB
--
-- Contiene datos iniciales y datos de prueba relacionados para
-- las 20 tablas definidas en 01_db_SIGAP_v4.sql.
--
-- IMPORTANTE:
-- 1. Ejecutar primero el archivo de creación de la BD (01_db_SIGAP_v4.sql).
-- 2. Este archivo está pensado para ejecutarse UNA SOLA VEZ sobre
--    una base de datos recién creada. Si ya existen estos IDs,
--    pueden producirse errores de clave duplicada.
-- 3. Las contraseñas son hashes SHA-256 DEMOSTRATIVOS. Para un
--    sistema real, reemplazarlos por hashes bcrypt/Argon2 creados
--    desde la aplicación. No usar este mecanismo como autenticación
--    de producción.
-- 4. Los datos son ficticios y solo sirven para pruebas académicas.
-- 5. La tabla rol NO se carga aquí: 01_db_SIGAP_v4.sql ya inserta los 5 roles
--    (1 Administrador, 2 Vendedor, 3 Empleado, 4 Cliente, 5 Proveedor).
-- 6. Los estados, tipos y métodos de pago ya no son tablas de catálogo:
--    son columnas ENUM, por eso se escriben como texto ('Entregada', 'Pagado'...).
-- 7. El stock ya no es una columna: se calcula con la vista v_producto_stock
--    a partir de movimiento_inventario (por eso se cargan ajustes de
--    inventario inicial).
-- ============================================================

USE db_sigap;

START TRANSACTION;

-- ============================================================
-- 1. MODULO DE USUARIOS Y SEGURIDAD
-- ============================================================

-- Roles: cargados por 01_db_SIGAP_v4.sql (no se vuelven a insertar).

INSERT INTO usuario
(id_usuario, id_rol, nombre, apellido, correo, contrasena, telefono,
 direccion, direccion_entrega, idioma, fuente, tamano_fuente, estado,
 codigo_recuperacion, codigo_expira_en, acepta_datos, fecha_acepta_datos,
 fecha_registro, eliminado_en)
VALUES
(1, 1, 'Laura', 'Gomez', 'admin@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000001', NULL, NULL, 'es', 'Predeterminada', 14, 'Activo', NULL, NULL, 1, '2026-01-05 08:00:00', '2026-01-05 08:00:00', NULL),
(2, 2, 'Carlos', 'Martinez', 'carlos.vendedor@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000002', 'Carrera 7 # 12-35, Bogota', NULL, 'es', 'Predeterminada', 14, 'Activo', NULL, NULL, 1, '2026-01-06 08:15:00', '2026-01-06 08:15:00', NULL),
(3, 2, 'Diana', 'Rodriguez', 'diana.vendedora@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000003', NULL, NULL, 'es', 'Predeterminada', 14, 'Activo', NULL, NULL, 1, '2026-01-06 08:30:00', '2026-01-06 08:30:00', NULL),
(4, 3, 'Andres', 'Lopez', 'andres.empleado@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000004', NULL, NULL, 'es', 'Predeterminada', 14, 'Activo', NULL, NULL, 1, '2026-01-07 09:00:00', '2026-01-07 09:00:00', NULL),
(5, 5, 'Panela', 'del Valle', 'proveedor.valle@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000005', NULL, NULL, 'es', 'Predeterminada', 14, 'Activo', NULL, NULL, 1, '2026-01-08 10:00:00', '2026-01-08 10:00:00', NULL),
(6, 5, 'Suministros', 'Andinos', 'proveedor.andino@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000006', NULL, NULL, 'es', 'Predeterminada', 14, 'Activo', NULL, NULL, 1, '2026-01-08 10:30:00', '2026-01-08 10:30:00', NULL),
(7, 4, 'Maria', 'Perez', 'maria.cliente@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000007', 'Calle 10 # 15-20, Bogota', 'Calle 10 # 15-20, Bogota', 'es', 'Predeterminada', 14, 'Activo', NULL, NULL, 1, '2026-01-10 11:00:00', '2026-01-10 11:00:00', NULL),
(8, 4, 'Jorge', 'Ramirez', 'jorge.cliente@sigap.test', SHA2('Demo_SIGAP_2026!', 256), '3000000008', 'Calle 25 # 8-15, Bogota', 'Calle 25 # 8-15, Bogota', 'es', 'Predeterminada', 14, 'Activo', SHA2('CODIGO-DEMO-963258', 256), '2026-02-02 10:30:00', 1, '2026-01-11 11:30:00', '2026-01-11 11:30:00', NULL);

INSERT INTO sesion
(id_sesion, id_usuario, token_hash, dispositivo, fecha_inicio, ultima_actividad, expira_en, fecha_cierre)
VALUES
(1, 1, SHA2('TOKEN-DEMO-ADMIN-001', 256), 'Web', '2026-02-12 08:00:00', '2026-02-12 08:50:00', '2026-02-12 09:20:00', '2026-02-12 08:55:00'),
(2, 2, SHA2('TOKEN-DEMO-VENDEDOR-002', 256), 'Web', '2026-02-10 10:00:00', '2026-02-10 10:25:00', '2026-02-10 10:55:00', '2026-02-10 10:25:00'),
(3, 7, SHA2('TOKEN-DEMO-CLIENTE-003', 256), 'Movil', '2026-02-10 10:10:00', '2026-02-10 10:30:00', '2026-02-10 11:00:00', NULL);

INSERT INTO bitacora
(id_bitacora, id_usuario, accion, entidad, id_registro, detalle, fecha)
VALUES
(1, 1, 'INSERTAR', 'usuario', 7, 'Registro de cliente de prueba', '2026-01-10 11:00:00'),
(2, 2, 'CREAR', 'venta', 1, 'Creacion de venta de prueba', '2026-02-10 10:15:00'),
(3, 1, 'ACTUALIZAR', 'producto', 1, 'Actualizacion de informacion del producto', '2026-02-11 08:30:00');

-- ============================================================
-- 2. MODULO DE PRODUCTOS
-- ============================================================

INSERT INTO categoria (id_categoria, nombre, descripcion) VALUES
(1, 'Panela en bloque', 'Panela tradicional moldeada en diferentes presentaciones'),
(2, 'Panela pulverizada', 'Panela molida de textura fina'),
(3, 'Panela granulada', 'Panela en granulos para disolver y preparar bebidas'),
(4, 'Panela saborizada', 'Panela con ingredientes o sabores adicionales'),
(5, 'Derivados de panela', 'Productos elaborados a partir de panela');

-- El estado es un ENUM ('Activo','Inactivo','Agotado','Descontinuado').
-- El producto 9 queda reemplazado por el producto 1 (id_producto_reemplazo).
INSERT INTO producto
(id_producto, id_categoria, id_producto_reemplazo, nombre, descripcion, precio,
 promocion, imagen_url, estado, stock_minimo, fecha_reemplazo, eliminado_en)
VALUES
(1, 1, NULL, 'Panela redonda tradicional 500 g', 'Panela de cana de azucar en bloque redondo de 500 gramos', 4500.00, NULL, 'img/panela-redonda-500.jpg', 'Activo', 20, NULL, NULL),
(2, 1, NULL, 'Panela cuadrada tradicional 500 g', 'Panela en bloque cuadrado de 500 gramos', 4500.00, NULL, 'img/panela-cuadrada-500.jpg', 'Activo', 20, NULL, NULL),
(3, 1, NULL, 'Panela en pastilla 250 g', 'Presentacion compacta de panela en pastilla', 2800.00, NULL, 'img/panela-pastilla-250.jpg', 'Activo', 15, NULL, NULL),
(4, 2, NULL, 'Panela pulverizada 500 g', 'Panela pulverizada empacada para facil preparacion', 5200.00, NULL, 'img/panela-pulverizada-500.jpg', 'Activo', 15, NULL, NULL),
(5, 3, NULL, 'Panela granulada 500 g', 'Panela granulada de rapida disolucion', 5500.00, 'Promocion de lanzamiento', 'img/panela-granulada-500.jpg', 'Activo', 15, NULL, NULL),
(6, 4, NULL, 'Panela con jengibre 500 g', 'Panela saborizada con jengibre', 6500.00, NULL, 'img/panela-jengibre-500.jpg', 'Activo', 10, NULL, NULL),
(7, 4, NULL, 'Panela con limon 500 g', 'Panela saborizada con limon', 6500.00, NULL, 'img/panela-limon-500.jpg', 'Activo', 10, NULL, NULL),
(8, 5, NULL, 'Melado de panela  botella 500 ml', 'Melado elaborado a partir de panela', 7000.00, NULL, 'img/melado-500.jpg', 'Activo', 8, NULL, NULL),
(9, 1, 1, 'Panela panelon 1 kg', 'Presentacion grande de panela en bloque', 8500.00, NULL, 'img/panelon-1kg.jpg', 'Agotado', 10, '2026-02-12 09:00:00', NULL);

-- ============================================================
-- 3. MODULO DE VENTAS
-- ============================================================

INSERT INTO grupo_venta
(id_grupo_venta, id_usuario, nombre, criterio, fecha_creacion)
VALUES
(1, 2, 'Ventas de febrero', 'Agrupacion por periodo', '2026-02-01 08:00:00'),
(2, 3, 'Clientes frecuentes', 'Agrupacion por tipo de cliente', '2026-02-01 08:30:00');

-- Estado: 'Cotizacion','En carrito','Pendiente','En proceso','Enviada','Entregada','Cancelada'.
-- La venta 4 es una cotizacion (RF43-RF46): una venta en estado 'Cotizacion' con vigencia.
INSERT INTO venta
(id_venta, id_cliente, id_vendedor, id_grupo_venta, estado,
 fecha_venta, vigente_hasta, direccion_entrega, eliminado_en)
VALUES
(1, 7, 2, 1, 'Entregada', '2026-02-10 10:15:00', NULL, 'Calle 10 # 15-20, Bogota', NULL),
(2, 8, 3, 2, 'En proceso', '2026-02-11 14:20:00', NULL, 'Calle 25 # 8-15, Bogota', NULL),
(3, 7, 2, 1, 'Pendiente', '2026-02-12 09:45:00', NULL, 'Calle 10 # 15-20, Bogota', NULL),
(4, 8, 3, 2, 'Cotizacion', '2026-02-13 15:00:00', '2026-03-01', 'Calle 25 # 8-15, Bogota', NULL);

INSERT INTO detalle_venta
(id_detalle_venta, id_venta, id_producto, cantidad, precio_unitario)
VALUES
(1, 1, 1, 2, 4500.00),
(2, 1, 4, 1, 5200.00),
(3, 2, 2, 3, 4500.00),
(4, 2, 5, 2, 5500.00),
(5, 3, 6, 1, 6500.00),
(6, 4, 3, 2, 2800.00);

-- Metodo: 'Efectivo','Transferencia','Tarjeta'. Estado: 'Pendiente','Pagado','Rechazado'.
-- La venta 2 (24500) se paga en dos abonos: 10000 pagado y 14500 pendiente.
INSERT INTO pago
(id_pago, id_venta, id_usuario, metodo, monto, estado, referencia, fecha)
VALUES
(1, 1, 2, 'Transferencia', 14200.00, 'Pagado', 'TRX-SIGAP-0001', '2026-02-10 10:20:00'),
(2, 2, 3, 'Efectivo', 10000.00, 'Pagado', 'ABONO-0002-1', '2026-02-11 14:25:00'),
(3, 3, 2, 'Transferencia', 6500.00, 'Pendiente', 'PSE-SIGAP-0003', '2026-02-12 09:50:00'),
(4, 2, 3, 'Efectivo', 14500.00, 'Pendiente', 'ABONO-0002-2', '2026-02-12 10:00:00');

INSERT INTO puntuacion
(id_puntuacion, id_venta, valor_estrellas, comentario, fecha)
VALUES
(1, 1, 5, 'Pedido recibido completo y en buen estado', '2026-02-10 17:00:00');

INSERT INTO publicidad
(id_publicidad, id_usuario, id_producto, titulo, contenido, imagen_url,
 vigente_desde, vigente_hasta, activa)
VALUES
(1, 1, 5, 'Lanzamiento de panela granulada', 'Prueba la nueva panela granulada de rapida disolucion con precio de lanzamiento.', 'img/pub-granulada.jpg', '2026-02-01', '2026-03-01', 1),
(2, 1, 6, 'Panela con jengibre para el frio', 'Una bebida caliente con panela y jengibre en minutos.', 'img/pub-jengibre.jpg', '2026-02-10', NULL, 1);

-- ============================================================
-- 4. MODULO DE PRODUCTOS RECHAZADOS
-- ============================================================

-- Disposicion: 'Registrado','En revision','Devuelto al proveedor',
--              'Reintegrado a inventario','Descartado'.
INSERT INTO producto_rechazado
(id_producto_rechazado, id_detalle_venta, id_usuario, cantidad_rechazada,
 motivo, estado_disposicion, fecha)
VALUES
(1, 3, 4, 1, 'Empaque deteriorado durante la entrega', 'Registrado', '2026-02-11 16:00:00');

-- ============================================================
-- 5. MODULO DE PEDIDOS A PROVEEDORES
-- ============================================================

-- id_empleado: empleado (outsourcer) asignado al pedido.
INSERT INTO pedido
(id_pedido, id_solicitante, id_proveedor, id_empleado, fecha_pedido,
 fecha_estimada_entrega, direccion_entrega)
VALUES
(1, 1, 5, 4, '2026-02-05 08:00:00', '2026-02-09', 'Bodega principal SIGAP, Bogota'),
(2, 1, 6, 4, '2026-02-12 09:00:00', '2026-02-16', 'Bodega principal SIGAP, Bogota');

-- El empaquetado vive en el detalle del pedido:
-- estado_empaquetado = 'En empaquetado','Empaquetado','Listo para entrega' (NULL = aun no inicia).
INSERT INTO detalle_pedido
(id_detalle_pedido, id_pedido, id_producto, cantidad, precio_unitario,
 estado_empaquetado, fecha_empaquetado)
VALUES
(1, 1, 1, 100, 3200.00, 'Empaquetado', '2026-02-08 10:00:00'),
(2, 1, 4, 60, 3900.00, 'En empaquetado', NULL),
(3, 2, 5, 50, 4100.00, NULL, NULL),
(4, 2, 6, 30, 4800.00, NULL, NULL);

-- Fases: 'Solicitado','En preparacion','Despachado','En camino','Llegada','Cancelado'.
-- (La antigua fase 'Aceptado por proveedor' se agrupa en 'En preparacion'.)
INSERT INTO fase_pedido
(id_fase_pedido, id_pedido, id_usuario, estado, fecha_cambio)
VALUES
(1, 1, 1, 'Solicitado', '2026-02-05 08:00:00'),
(2, 1, 5, 'En preparacion', '2026-02-06 08:30:00'),
(3, 1, 5, 'Despachado', '2026-02-08 15:00:00'),
(4, 1, 1, 'Llegada', '2026-02-09 10:00:00'),
(5, 2, 1, 'Solicitado', '2026-02-12 09:00:00'),
(6, 2, 6, 'En preparacion', '2026-02-12 13:00:00');

-- ============================================================
-- 6. MODULO DE INVENTARIO
-- ============================================================

-- Tipo: 'Entrada por pedido','Salida por venta','Reversion por cancelacion',
--       'Ajuste manual','Baja'.
-- Entradas y reversiones van en positivo; salidas y bajas en negativo.
-- Los primeros ocho movimientos son el inventario inicial (ajuste manual).
-- El stock de cada producto es la suma de sus movimientos (v_producto_stock).
INSERT INTO movimiento_inventario
(id_movimiento, id_producto, id_usuario, id_detalle_venta, id_detalle_pedido,
 tipo, cantidad, observacion, fecha)
VALUES
(1, 1, 1, NULL, NULL, 'Ajuste manual', 22, 'Inventario inicial', '2026-01-15 09:00:00'),
(2, 2, 1, NULL, NULL, 'Ajuste manual', 104, 'Inventario inicial', '2026-01-15 09:00:00'),
(3, 3, 1, NULL, NULL, 'Ajuste manual', 80, 'Inventario inicial', '2026-01-15 09:00:00'),
(4, 4, 1, NULL, NULL, 'Ajuste manual', 31, 'Inventario inicial', '2026-01-15 09:00:00'),
(5, 5, 1, NULL, NULL, 'Ajuste manual', 65, 'Inventario inicial', '2026-01-15 09:00:00'),
(6, 6, 1, NULL, NULL, 'Ajuste manual', 40, 'Inventario inicial', '2026-01-15 09:00:00'),
(7, 7, 1, NULL, NULL, 'Ajuste manual', 35, 'Inventario inicial', '2026-01-15 09:00:00'),
(8, 8, 1, NULL, NULL, 'Ajuste manual', 25, 'Inventario inicial', '2026-01-15 09:00:00'),
(9, 1, 1, NULL, 1, 'Entrada por pedido', 100, 'Entrada de inventario por pedido recibido', '2026-02-09 10:30:00'),
(10, 4, 1, NULL, 2, 'Entrada por pedido', 60, 'Entrada de panela pulverizada por compra', '2026-02-09 10:35:00'),
(11, 1, 2, 1, NULL, 'Salida por venta', -2, 'Salida por venta entregada', '2026-02-10 10:20:00'),
(12, 4, 2, 2, NULL, 'Salida por venta', -1, 'Salida por venta entregada', '2026-02-10 10:20:00'),
(13, 2, 3, 3, NULL, 'Salida por venta', -3, 'Salida asociada a venta en preparacion', '2026-02-11 14:30:00'),
(14, 2, 4, 3, NULL, 'Baja', -1, 'Unidad reportada como producto rechazado', '2026-02-11 16:00:00');

-- ============================================================
-- 7. MODULO PQR
-- ============================================================

-- Tipo: 'Peticion','Queja','Reclamo','Sugerencia'.
-- Estado: 'Abierto','En proceso','Resuelto','Cancelado','Cerrado'.
INSERT INTO ticket
(id_ticket, id_usuario, tipo, estado,
 asunto, descripcion, fecha_creacion, eliminado_en)
VALUES
(1, 7, 'Reclamo', 'En proceso', 'Producto recibido con empaque deteriorado',
 'Solicito revision de una unidad de panela cuadrada que llego con el empaque deteriorado.',
 '2026-02-11 16:10:00', NULL),
(2, 8, 'Sugerencia', 'Abierto', 'Sugerencia sobre presentaciones',
 'Seria util incorporar presentaciones familiares de panela pulverizada.',
 '2026-02-12 11:00:00', NULL);

-- Un ticket puede tener varias respuestas (seguimiento).
INSERT INTO respuesta_ticket
(id_respuesta_ticket, id_ticket, id_usuario, mensaje, fecha)
VALUES
(1, 1, 2, 'Hemos recibido el reclamo y se encuentra en revision por el equipo de servicio al cliente.', '2026-02-11 17:00:00'),
(2, 2, 1, 'Gracias por la sugerencia. La tendremos en cuenta para futuras mejoras del catalogo.', '2026-02-12 12:00:00'),
(3, 1, 1, 'Se autorizo el reintegro de la unidad afectada en su proximo pedido.', '2026-02-12 10:00:00');

-- ============================================================
-- 8. MODULO DE NOTIFICACIONES
-- ============================================================

-- Tipo: 'Faltante de producto','Pedido','Llegada de producto','Avance de empaquetado',
--       'Estado de venta','PQR','Publicidad','General'.
-- Canal: 'App','Correo','App y correo'. fecha_lectura NULL = no leida.
INSERT INTO notificacion
(id_notificacion, id_destinatario, id_remitente, tipo, canal,
 asunto, mensaje, id_producto, id_pedido, id_venta, id_ticket, id_publicidad,
 fecha_creacion, fecha_envio, fecha_lectura)
VALUES
(1, 7, 2, 'Estado de venta', 'App', 'Venta entregada', 'Tu venta numero 1 fue entregada correctamente.', NULL, NULL, 1, NULL, NULL, '2026-02-10 17:00:00', '2026-02-10 17:00:00', '2026-02-10 17:30:00'),
(2, 1, 5, 'Pedido', 'App', 'Pedido recibido', 'El proveedor reporto la entrega del pedido numero 1.', NULL, 1, NULL, NULL, NULL, '2026-02-09 10:05:00', '2026-02-09 10:05:00', '2026-02-09 10:30:00'),
(3, 2, 1, 'PQR', 'App', 'Nuevo reclamo', 'Se registro un reclamo de un cliente que requiere revision.', NULL, NULL, NULL, 1, NULL, '2026-02-11 16:15:00', '2026-02-11 16:15:00', NULL),
(4, 1, 4, 'Faltante de producto', 'App', 'Stock bajo', 'Revisar existencias del producto panela panelon 1 kg.', 9, NULL, NULL, NULL, NULL, '2026-02-12 08:00:00', '2026-02-12 08:00:00', NULL),
(5, 8, NULL, 'General', 'App y correo', 'Bienvenido a SIGAP', 'Tu cuenta de cliente fue registrada correctamente.', NULL, NULL, NULL, NULL, NULL, '2026-01-11 11:35:00', '2026-01-11 11:35:00', '2026-01-11 12:00:00'),
(6, 7, 1, 'Publicidad', 'Correo', 'Lanzamiento de panela granulada', 'Conoce la nueva panela granulada con precio de lanzamiento.', 5, NULL, NULL, NULL, 1, '2026-02-01 09:00:00', '2026-02-01 09:01:00', NULL);

-- ============================================================
-- 9. VALIDACIONES RAPIDAS (CONSULTAS DE COMPROBACION)
-- Estas consultas no modifican datos.
-- ============================================================

COMMIT;

SELECT 'rol' AS tabla, COUNT(*) AS registros FROM rol
UNION ALL SELECT 'usuario', COUNT(*) FROM usuario
UNION ALL SELECT 'sesion', COUNT(*) FROM sesion
UNION ALL SELECT 'bitacora', COUNT(*) FROM bitacora
UNION ALL SELECT 'categoria', COUNT(*) FROM categoria
UNION ALL SELECT 'producto', COUNT(*) FROM producto
UNION ALL SELECT 'movimiento_inventario', COUNT(*) FROM movimiento_inventario
UNION ALL SELECT 'grupo_venta', COUNT(*) FROM grupo_venta
UNION ALL SELECT 'venta', COUNT(*) FROM venta
UNION ALL SELECT 'detalle_venta', COUNT(*) FROM detalle_venta
UNION ALL SELECT 'pago', COUNT(*) FROM pago
UNION ALL SELECT 'producto_rechazado', COUNT(*) FROM producto_rechazado
UNION ALL SELECT 'puntuacion', COUNT(*) FROM puntuacion
UNION ALL SELECT 'publicidad', COUNT(*) FROM publicidad
UNION ALL SELECT 'pedido', COUNT(*) FROM pedido
UNION ALL SELECT 'detalle_pedido', COUNT(*) FROM detalle_pedido
UNION ALL SELECT 'fase_pedido', COUNT(*) FROM fase_pedido
UNION ALL SELECT 'ticket', COUNT(*) FROM ticket
UNION ALL SELECT 'respuesta_ticket', COUNT(*) FROM respuesta_ticket
UNION ALL SELECT 'notificacion', COUNT(*) FROM notificacion;

-- Datos derivados (vistas): deben dar totales coherentes con los datos de arriba.
SELECT * FROM v_venta_total;              -- venta 1 = 14200, venta 2 = 24500, venta 3 = 6500, venta 4 = 5600
SELECT * FROM v_venta_pago;               -- venta 1 Pagado, venta 2 Parcial, venta 3 Pendiente
SELECT * FROM v_producto_stock;           -- el stock sale de los movimientos
SELECT * FROM v_producto_stock_bajo;      -- producto 9 (stock 0)
SELECT * FROM v_pedido_estado_actual;     -- pedido 1 Llegada, pedido 2 En preparacion
