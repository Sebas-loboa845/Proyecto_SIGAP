-- =====================================================================
--  SIGAP - Panela Buenos Aires
--  MODELO RELACIONAL v3 COMPACTO (1FN, 2FN, 3FN)  -  MySQL 8.0.16 o superior
--
--  16 tablas (la v2 tenia 34). Cubre los 59 casos de uso y los RF de los
--  5 modulos: 1) USUARIOS 2) INVENTARIO 3) VENTAS 4) PEDIDOS 5) PQR
--
--  COMO SE COMPRIMIO (y por que sigue en 3FN)
--   a) Catalogos -> ENUM. Los 11 catalogos de estado/tipo (estado_venta,
--      tipo_ticket, etc.) pasan a columnas ENUM. El valor sigue siendo
--      atomico y no tiene atributos propios que dependan de el, asi que no
--      hay dependencia transitiva. En UML cada ENUM sera un <<enumeration>>.
--   b) Relaciones 1:1 fusionadas. Los atributos que dependen solo de la PK
--      del mismo registro viven en la misma tabla:
--        - rol, direcciones, preferencias y codigo de recuperacion -> usuario
--        - pago -> venta (una venta tiene un pago)
--        - respuesta -> ticket (un ticket tiene una respuesta)
--        - empaquetado -> detalle_pedido (una linea tiene un estado de empaque)
--        - cotizacion/carrito -> venta (son una venta en otro estado)
--        - reemplazo de producto -> producto (autorreferencia)
--   c) Se quitaron tablas sin caso de uso que las exija: historial_precio
--      (los cambios de precio quedan en bitacora), cotizacion, direccion_usuario.
--   Se mantienen las N:M como tablas de detalle (detalle_venta,
--   detalle_pedido) y las 1:N con historial (fase_pedido, movimiento_inventario).
--
--  REGLAS
--   1FN: atributos atomicos, sin grupos repetidos, toda tabla con PK.
--   2FN: todas las PK son de UNA columna -> no hay dependencias parciales.
--   3FN: ningun atributo no clave depende de otro no clave. Totales y
--        "estado actual" NO se guardan: salen de VISTAS.
--   FK : siempre una columna aparte que apunta a la PK del padre.
--   Baja logica: eliminado_en (NULL = vigente) en usuario, producto, venta, ticket.
--   Sin tildes ni n en nombres de tablas y columnas.
--  EJECUCION: correr completo en MySQL Workbench.
-- =====================================================================

DROP DATABASE IF EXISTS db_sigap;
CREATE DATABASE db_sigap CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE db_sigap;

-- =====================================================================
--  MODULO 1: USUARIOS (CU01 a CU10)
--   USUARIO 1 ──< N BITACORA
--  Los 5 actores son valores del ENUM rol (un usuario tiene un solo rol).
-- =====================================================================
-- CU01 iniciar sesion, CU02 cerrar, CU03 recuperar contrasena (codigo),
-- CU04 registrar, CU05 autoregistro, CU06 listar, CU07 editar perfil,
-- CU08 cambiar de usuario, CU09 cancelar cuenta, CU10 eliminar usuario
CREATE TABLE usuario (
  id_usuario          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  rol                 ENUM('Administrador','Vendedor','Empleado','Cliente','Proveedor') NOT NULL,
  nombre              VARCHAR(60)  NOT NULL,
  apellido            VARCHAR(60)  NOT NULL,
  correo              VARCHAR(100) NOT NULL,
  contrasena          VARCHAR(255) NOT NULL,              -- guardar HASH, nunca texto plano
  telefono            VARCHAR(20)  NOT NULL,
  direccion           VARCHAR(150) NULL,                  -- CU05 (cliente)
  direccion_entrega   VARCHAR(150) NULL,                  -- CU07 "direccion de entrega de pedidos"
  idioma              VARCHAR(5)   NOT NULL DEFAULT 'es', -- preferencias (CU07)
  fuente              VARCHAR(30)  NOT NULL DEFAULT 'Predeterminada',
  tamano_fuente       TINYINT UNSIGNED NOT NULL DEFAULT 14,
  codigo_recuperacion VARCHAR(255) NULL,                  -- HASH del codigo enviado al correo (CU03)
  codigo_expira_en    DATETIME     NULL,
  estado              TINYINT(1)   NOT NULL DEFAULT 1,    -- 1 activo, 0 inactivo
  fecha_registro      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  eliminado_en        DATETIME     NULL,                  -- baja logica (CU10)
  PRIMARY KEY (id_usuario),
  UNIQUE KEY uq_usuario_correo (correo),
  KEY idx_usuario_rol (rol)
) ENGINE=InnoDB;

-- CU06 ("ver historial" del usuario), CU26/CU37 (eliminacion con auditoria),
-- RF27-RF29 (cambios de precio: accion EDITAR, entidad producto)
CREATE TABLE bitacora (
  id_bitacora INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario  INT UNSIGNED NULL,                    -- FK -> usuario (quien hizo la accion)
  accion      VARCHAR(40)  NOT NULL,                -- CREAR, EDITAR, ELIMINAR, LOGIN...
  entidad     VARCHAR(40)  NOT NULL,                -- tabla afectada
  id_registro INT UNSIGNED NULL,
  detalle     VARCHAR(255) NULL,                    -- ej. "precio 5000 -> 5500"
  fecha       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_bitacora),
  KEY idx_bitacora_usuario (id_usuario),
  KEY idx_bitacora_entidad (entidad, id_registro),
  CONSTRAINT fk_bitacora_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- =====================================================================
--  MODULO 2: INVENTARIO (CU11 a CU17, CU38, CU47 a CU49)
--   CATEGORIA 1 ──< N PRODUCTO
--   PRODUCTO 0..1 ──< N PRODUCTO   (reemplazado por, CU15)
--   PRODUCTO 1 ──< N MOVIMIENTO_INVENTARIO
-- =====================================================================
-- CU16 agrupar productos: el grupo ES la categoria
CREATE TABLE categoria (
  id_categoria INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nombre       VARCHAR(45)  NOT NULL,
  descripcion  VARCHAR(150) NULL,
  PRIMARY KEY (id_categoria),
  UNIQUE KEY uq_categoria_nombre (nombre)
) ENGINE=InnoDB;

-- CU11 registrar, CU12 listar, CU13 consultar, CU14 estado, CU15 reemplazar,
-- CU17 eliminar, CU38 consultar stock, RF27-RF29 precios
CREATE TABLE producto (
  id_producto          INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_categoria         INT UNSIGNED  NOT NULL,       -- FK -> categoria (N:1)
  id_producto_reemplazo INT UNSIGNED NULL,           -- FK -> producto (reemplazado por) CU15
  nombre               VARCHAR(60)   NOT NULL,
  descripcion          VARCHAR(150)  NULL,
  precio               DECIMAL(12,2) NOT NULL,       -- precio de venta VIGENTE
  promocion            VARCHAR(100)  NULL,           -- campo "promocion" del CU11
  imagen_url           VARCHAR(255)  NULL,           -- CU11, CU13
  estado               ENUM('Activo','Inactivo','Agotado','Descontinuado') NOT NULL DEFAULT 'Activo',
  stock                INT           NOT NULL DEFAULT 0,   -- saldo actual
  stock_minimo         INT           NOT NULL DEFAULT 0,   -- umbral de alerta (CU39)
  fecha_reemplazo      DATETIME      NULL,
  eliminado_en         DATETIME      NULL,
  PRIMARY KEY (id_producto),
  UNIQUE KEY uq_producto_nombre (nombre),
  KEY idx_producto_categoria (id_categoria),
  KEY idx_producto_reemplazo (id_producto_reemplazo),
  CONSTRAINT ck_producto_precio CHECK (precio >= 0),
  CONSTRAINT ck_producto_stock  CHECK (stock >= 0),
  CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria)
    REFERENCES categoria (id_categoria) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_producto_reemplazo FOREIGN KEY (id_producto_reemplazo)
    REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;
-- Regla de negocio (app): un producto no puede reemplazarse a si mismo.

-- =====================================================================
--  MODULO 3: VENTAS (CU18 a CU37)
--   USUARIO(cliente)  1 ──< N VENTA
--   USUARIO(vendedor) 1 ──< N VENTA   (NULL cuando compra el cliente por la app)
--   GRUPO_VENTA       1 ──< N VENTA   (CU25 agrupar)
--   VENTA 1 ──< N DETALLE_VENTA >── N 1 PRODUCTO     (N:M resuelta)
--   DETALLE_VENTA 1 ──< N PRODUCTO_RECHAZADO
--  Cotizacion (RF43-46), carrito (CU19) y venta de mostrador (CU18) son la
--  MISMA entidad: cambia el estado. El pago (CU20, CU29) es 1:1 con la venta.
-- =====================================================================
CREATE TABLE grupo_venta (
  id_grupo_venta INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario     INT UNSIGNED NOT NULL,             -- FK -> usuario (quien crea el grupo)
  nombre         VARCHAR(60)  NOT NULL,
  criterio       VARCHAR(100) NULL,
  fecha_creacion DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_grupo_venta),
  KEY idx_grupo_venta_usuario (id_usuario),
  CONSTRAINT fk_grupo_venta_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- CU18 registrar venta, CU19 hacer compra, CU20 pago, CU21 a CU28, CU29 estado de pago,
-- CU30 editar compra, CU31 ver estado, CU35 a CU37 historiales, RF43-RF46 cotizaciones
-- El TOTAL no se guarda (derivado): ver vista v_venta_total.
CREATE TABLE venta (
  id_venta          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_cliente        INT UNSIGNED NOT NULL,          -- FK -> usuario (rol Cliente)
  id_vendedor       INT UNSIGNED NULL,              -- FK -> usuario (rol Vendedor); NULL = compra del cliente
  id_grupo_venta    INT UNSIGNED NULL,              -- FK -> grupo_venta
  estado            ENUM('Cotizacion','En carrito','Pendiente','En proceso','Enviada','Entregada','Cancelada')
                    NOT NULL DEFAULT 'Pendiente',
  fecha_venta       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  vigente_hasta     DATE         NULL,              -- solo cotizaciones
  direccion_entrega VARCHAR(150) NULL,              -- copia de la direccion al momento de la venta
  metodo_pago       ENUM('Efectivo','Transferencia','Tarjeta') NULL,     -- CU20
  estado_pago       ENUM('Pendiente','Pagado','Rechazado') NOT NULL DEFAULT 'Pendiente',  -- CU29
  referencia_pago   VARCHAR(60)  NULL,
  fecha_pago        DATETIME     NULL,
  eliminado_en      DATETIME     NULL,              -- CU26/CU37 (con bitacora)
  PRIMARY KEY (id_venta),
  KEY idx_venta_cliente  (id_cliente),
  KEY idx_venta_vendedor (id_vendedor),
  KEY idx_venta_grupo    (id_grupo_venta),
  KEY idx_venta_estado   (estado),
  KEY idx_venta_fecha    (fecha_venta),
  CONSTRAINT fk_venta_cliente  FOREIGN KEY (id_cliente)     REFERENCES usuario (id_usuario)         ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_venta_vendedor FOREIGN KEY (id_vendedor)    REFERENCES usuario (id_usuario)         ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_venta_grupo    FOREIGN KEY (id_grupo_venta) REFERENCES grupo_venta (id_grupo_venta) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE detalle_venta (
  id_detalle_venta INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_venta         INT UNSIGNED  NOT NULL,          -- FK -> venta
  id_producto      INT UNSIGNED  NOT NULL,          -- FK -> producto
  cantidad         INT           NOT NULL,
  precio_unitario  DECIMAL(12,2) NOT NULL,          -- precio HISTORICO al vender (no es redundancia)
  PRIMARY KEY (id_detalle_venta),
  UNIQUE KEY uq_detalle_venta (id_venta, id_producto),
  KEY idx_detalle_venta_producto (id_producto),
  CONSTRAINT ck_dv_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_dv_precio   CHECK (precio_unitario >= 0),
  CONSTRAINT fk_dv_venta    FOREIGN KEY (id_venta)    REFERENCES venta (id_venta)       ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dv_producto FOREIGN KEY (id_producto) REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- CU32 registrar, CU33 editar, CU34 eliminar, RF48 estado de disposicion
CREATE TABLE producto_rechazado (
  id_producto_rechazado INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_detalle_venta      INT UNSIGNED NOT NULL,      -- FK -> detalle_venta (identifica venta y producto)
  id_usuario            INT UNSIGNED NOT NULL,      -- FK -> usuario (quien lo registra)
  cantidad_rechazada    INT          NOT NULL,
  motivo                VARCHAR(150) NOT NULL,
  estado_disposicion    ENUM('Registrado','En revision','Devuelto al proveedor','Reintegrado a inventario','Descartado')
                        NOT NULL DEFAULT 'Registrado',
  fecha                 DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_producto_rechazado),
  KEY idx_rechazado_detalle (id_detalle_venta),
  KEY idx_rechazado_usuario (id_usuario),
  CONSTRAINT ck_rechazado_cantidad CHECK (cantidad_rechazada > 0),
  CONSTRAINT fk_rechazado_detalle FOREIGN KEY (id_detalle_venta) REFERENCES detalle_venta (id_detalle_venta) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_rechazado_usuario FOREIGN KEY (id_usuario)       REFERENCES usuario (id_usuario)             ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- =====================================================================
--  MODULO 4: PEDIDOS (CU39 a CU46, CU50, RF58-RF60)
--  Pedidos de reabastecimiento al proveedor y empaquetado.
--   USUARIO(administrador) 1 ──< N PEDIDO
--   USUARIO(proveedor)     1 ──< N PEDIDO
--   USUARIO(empleado)      0..1 ──< N PEDIDO   (se asigna en CU44)
--   PEDIDO 1 ──< N DETALLE_PEDIDO >── N 1 PRODUCTO    (N:M resuelta)
--   PEDIDO 1 ──< N FASE_PEDIDO   (historial; lo registra el proveedor)
--  El estado actual del pedido NO se guarda: es su ultima fase.
-- =====================================================================
-- CU40 hacer pedido, CU42 consultar, CU44 informar al empleado (outsourcer), CU50 historial
CREATE TABLE pedido (
  id_pedido              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_solicitante         INT UNSIGNED NOT NULL,     -- FK -> usuario (administrador)
  id_proveedor           INT UNSIGNED NOT NULL,     -- FK -> usuario (rol Proveedor)
  id_empleado            INT UNSIGNED NULL,         -- FK -> usuario (rol Empleado), asignado en CU44
  fecha_pedido           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  fecha_estimada_entrega DATE         NULL,
  direccion_entrega      VARCHAR(150) NULL,
  PRIMARY KEY (id_pedido),
  KEY idx_pedido_solicitante (id_solicitante),
  KEY idx_pedido_proveedor (id_proveedor),
  KEY idx_pedido_empleado (id_empleado),
  CONSTRAINT fk_pedido_solicitante FOREIGN KEY (id_solicitante) REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pedido_proveedor   FOREIGN KEY (id_proveedor)   REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pedido_empleado    FOREIGN KEY (id_empleado)    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- CU45 informe de avance, CU46 edicion de la fase del producto (empaquetado),
-- RF58/RF60 anular o modificar productos mientras el pedido esta en fase temprana
CREATE TABLE detalle_pedido (
  id_detalle_pedido  INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_pedido          INT UNSIGNED  NOT NULL,        -- FK -> pedido
  id_producto        INT UNSIGNED  NOT NULL,        -- FK -> producto
  cantidad           INT           NOT NULL,
  precio_unitario    DECIMAL(12,2) NULL,            -- costo acordado con el proveedor
  estado_empaquetado ENUM('En empaquetado','Empaquetado','Listo para entrega') NULL,  -- CU46
  fecha_empaquetado  DATETIME      NULL,
  PRIMARY KEY (id_detalle_pedido),
  UNIQUE KEY uq_detalle_pedido (id_pedido, id_producto),
  KEY idx_detalle_pedido_producto (id_producto),
  CONSTRAINT ck_dp_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_dp_precio   CHECK (precio_unitario IS NULL OR precio_unitario >= 0),
  CONSTRAINT fk_dp_pedido   FOREIGN KEY (id_pedido)   REFERENCES pedido (id_pedido)     ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dp_producto FOREIGN KEY (id_producto) REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- CU41 registrar fase, CU43 editar fase, CU42 consultar productos en fase de pedido
CREATE TABLE fase_pedido (
  id_fase_pedido INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pedido      INT UNSIGNED NOT NULL,             -- FK -> pedido (1:N historial)
  id_usuario     INT UNSIGNED NOT NULL,             -- FK -> usuario (quien registra la fase)
  estado         ENUM('Solicitado','En preparacion','Despachado','En camino','Llegada','Cancelado') NOT NULL,
  fecha_cambio   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_fase_pedido),
  KEY idx_fase_pedido (id_pedido, fecha_cambio),
  KEY idx_fase_usuario (id_usuario),
  CONSTRAINT fk_fase_pedido  FOREIGN KEY (id_pedido)  REFERENCES pedido (id_pedido)   ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_fase_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
--  MODULO 2 (parte B): MOVIMIENTO_INVENTARIO
--  CU38, CU47 (entrada de producto recibido), CU48 (editar cantidad),
--  CU49 (baja), CU18/CU19 (salida por venta), CU27 (reversion por cancelacion).
--  producto.stock es el saldo; esta tabla guarda el por que.
--  cantidad con signo: positiva = entra, negativa = sale.
-- ---------------------------------------------------------------------
CREATE TABLE movimiento_inventario (
  id_movimiento     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_producto       INT UNSIGNED NOT NULL,          -- FK -> producto
  id_usuario        INT UNSIGNED NOT NULL,          -- FK -> usuario (quien lo registra)
  id_detalle_venta  INT UNSIGNED NULL,              -- FK -> detalle_venta (si nace de una venta)
  id_detalle_pedido INT UNSIGNED NULL,              -- FK -> detalle_pedido (si nace de un pedido recibido)
  tipo              ENUM('Entrada por pedido','Salida por venta','Reversion por cancelacion','Ajuste manual','Baja') NOT NULL,
  cantidad          INT          NOT NULL,
  observacion       VARCHAR(150) NULL,
  fecha             DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_movimiento),
  KEY idx_mov_producto (id_producto, fecha),
  KEY idx_mov_usuario (id_usuario),
  KEY idx_mov_detalle_venta (id_detalle_venta),
  KEY idx_mov_detalle_pedido (id_detalle_pedido),
  CONSTRAINT ck_mov_cantidad CHECK (cantidad <> 0),
  CONSTRAINT fk_mov_producto FOREIGN KEY (id_producto)       REFERENCES producto (id_producto)             ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_usuario  FOREIGN KEY (id_usuario)        REFERENCES usuario (id_usuario)               ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_dventa   FOREIGN KEY (id_detalle_venta)  REFERENCES detalle_venta (id_detalle_venta)   ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_dpedido  FOREIGN KEY (id_detalle_pedido) REFERENCES detalle_pedido (id_detalle_pedido) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- =====================================================================
--  MODULO 5: PQR (CU51 a CU59)
--   USUARIO(cliente) 1 ──< N TICKET
--   USUARIO(administrador que responde) 0..1 ──< N TICKET
--   VENTA 1 ──── 0..1 PUNTUACION      (una calificacion por venta entregada)
--  El "numero de radicado" (CU53) es id_ticket. La respuesta (CU57) es 1:1
--  con el ticket, por eso vive en la misma tabla.
-- =====================================================================
-- CU53 hacer ticket, CU55 cancelar, CU57 registrar gestion, CU58 editar, CU59 eliminar
CREATE TABLE ticket (
  id_ticket            INT UNSIGNED NOT NULL AUTO_INCREMENT,   -- = numero de radicado
  id_usuario           INT UNSIGNED NOT NULL,                  -- FK -> usuario (quien radica)
  id_usuario_respuesta INT UNSIGNED NULL,                      -- FK -> usuario (quien responde)
  tipo                 ENUM('Peticion','Queja','Reclamo','Sugerencia') NOT NULL,
  estado               ENUM('Abierto','En proceso','Resuelto','Cancelado','Cerrado') NOT NULL DEFAULT 'Abierto',
  asunto               VARCHAR(100) NOT NULL,
  descripcion          TEXT         NOT NULL,
  fecha_creacion       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  respuesta            TEXT         NULL,
  fecha_respuesta      DATETIME     NULL,
  eliminado_en         DATETIME     NULL,
  PRIMARY KEY (id_ticket),
  KEY idx_ticket_usuario (id_usuario),
  KEY idx_ticket_respuesta (id_usuario_respuesta),
  KEY idx_ticket_estado (estado),
  CONSTRAINT fk_ticket_usuario   FOREIGN KEY (id_usuario)           REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ticket_respuesta FOREIGN KEY (id_usuario_respuesta) REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- CU51 hacer puntuacion, CU52 consolidar, CU54 editar, CU56 eliminar
-- UNIQUE(id_venta) => relacion 1:1. Regla de negocio (app): solo si la venta esta Entregada.
CREATE TABLE puntuacion (
  id_puntuacion   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_venta        INT UNSIGNED NOT NULL,            -- FK -> venta
  valor_estrellas TINYINT UNSIGNED NOT NULL,
  comentario      VARCHAR(255) NULL,
  fecha           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_puntuacion),
  UNIQUE KEY uq_puntuacion_venta (id_venta),
  CONSTRAINT ck_puntuacion_valor CHECK (valor_estrellas BETWEEN 1 AND 5),
  CONSTRAINT fk_puntuacion_venta FOREIGN KEY (id_venta)
    REFERENCES venta (id_venta) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
--  TRANSVERSAL: PUBLICIDAD (RF34 a RF38) y NOTIFICACIONES
--   PRODUCTO 0..1 ──< N PUBLICIDAD
--   USUARIO(destinatario) 1 ──< N NOTIFICACION
--  El envio de correos de publicidad (RF38) queda en NOTIFICACION (tipo Publicidad).
-- =====================================================================
CREATE TABLE publicidad (
  id_publicidad INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario    INT UNSIGNED NOT NULL,              -- FK -> usuario (quien la carga)
  id_producto   INT UNSIGNED NULL,                  -- FK -> producto promocionado (opcional)
  titulo        VARCHAR(100) NOT NULL,
  contenido     TEXT         NOT NULL,
  imagen_url    VARCHAR(255) NULL,
  vigente_desde DATE         NOT NULL,
  vigente_hasta DATE         NULL,
  activa        TINYINT(1)   NOT NULL DEFAULT 1,
  PRIMARY KEY (id_publicidad),
  KEY idx_publicidad_usuario (id_usuario),
  KEY idx_publicidad_producto (id_producto),
  CONSTRAINT fk_publicidad_usuario  FOREIGN KEY (id_usuario)  REFERENCES usuario (id_usuario)   ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_publicidad_producto FOREIGN KEY (id_producto) REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- CU39 faltante de producto, CU40 pedido, CU41/CU43 cambio de fase, CU44 llegada,
-- CU46 avance de empaquetado, CU57/CU58 respuesta de PQR, RF38 publicidad, RNF8
CREATE TABLE notificacion (
  id_notificacion INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_destinatario INT UNSIGNED NOT NULL,            -- FK -> usuario
  id_remitente    INT UNSIGNED NULL,                -- FK -> usuario (NULL = sistema)
  tipo            ENUM('Faltante de producto','Pedido','Llegada de producto','Avance de empaquetado',
                       'Estado de venta','PQR','Publicidad','General') NOT NULL,
  asunto          VARCHAR(100) NOT NULL,
  mensaje         TEXT         NOT NULL,
  id_producto     INT UNSIGNED NULL,                -- referencia opcional
  id_pedido       INT UNSIGNED NULL,                -- referencia opcional
  id_venta        INT UNSIGNED NULL,                -- referencia opcional
  id_ticket       INT UNSIGNED NULL,                -- referencia opcional
  id_publicidad   INT UNSIGNED NULL,                -- referencia opcional
  fecha_envio     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  leida           TINYINT(1)   NOT NULL DEFAULT 0,
  PRIMARY KEY (id_notificacion),
  KEY idx_notif_destinatario (id_destinatario, leida),
  KEY idx_notif_remitente (id_remitente),
  KEY idx_notif_producto (id_producto),
  KEY idx_notif_pedido (id_pedido),
  KEY idx_notif_venta (id_venta),
  KEY idx_notif_ticket (id_ticket),
  KEY idx_notif_publicidad (id_publicidad),
  CONSTRAINT fk_notif_destinatario FOREIGN KEY (id_destinatario) REFERENCES usuario (id_usuario)       ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_notif_remitente    FOREIGN KEY (id_remitente)    REFERENCES usuario (id_usuario)       ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_notif_producto     FOREIGN KEY (id_producto)     REFERENCES producto (id_producto)     ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_notif_pedido       FOREIGN KEY (id_pedido)       REFERENCES pedido (id_pedido)         ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_notif_venta        FOREIGN KEY (id_venta)        REFERENCES venta (id_venta)           ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_notif_ticket       FOREIGN KEY (id_ticket)       REFERENCES ticket (id_ticket)         ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_notif_publicidad   FOREIGN KEY (id_publicidad)   REFERENCES publicidad (id_publicidad) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- =====================================================================
--  VISTAS: datos derivados que NO se guardan en tablas (evitan violar 3FN)
-- =====================================================================
-- Total de cada venta o cotizacion (CU18, CU19, CU23, CU30, RF43-46)
CREATE VIEW v_venta_total AS
SELECT v.id_venta,
       SUM(d.cantidad * d.precio_unitario) AS total
FROM venta v
JOIN detalle_venta d ON d.id_venta = v.id_venta
GROUP BY v.id_venta;

-- Estado actual del pedido = su ultima fase (CU42, CU50)
CREATE VIEW v_pedido_estado_actual AS
SELECT p.id_pedido,
       f.estado AS estado_actual,
       f.fecha_cambio
FROM pedido p
JOIN fase_pedido f ON f.id_fase_pedido =
     (SELECT MAX(f2.id_fase_pedido) FROM fase_pedido f2 WHERE f2.id_pedido = p.id_pedido);

-- Productos con stock bajo (CU38, CU39)
CREATE VIEW v_producto_stock_bajo AS
SELECT id_producto, nombre, stock, stock_minimo
FROM producto
WHERE eliminado_en IS NULL AND stock <= stock_minimo;
