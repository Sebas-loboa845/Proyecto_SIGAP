DROP DATABASE IF EXISTS db_sigap;
CREATE DATABASE db_sigap CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE db_sigap;

-- =====================================================================
--  MODULO 1: USUARIOS (RF01-RF09, RNF1, RNF2)
--   ROL 1 ──< N USUARIO
--   USUARIO 1 ──< N SESION
--   USUARIO 1 ──< N BITACORA
-- =====================================================================

-- RNF2 (control de acceso por roles). Los 5 actores del sistema.
CREATE TABLE rol (
  id_rol      TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  nombre      VARCHAR(30)  NOT NULL,
  descripcion VARCHAR(150) NULL,
  PRIMARY KEY (id_rol),
  UNIQUE KEY uq_rol_nombre (nombre)
) ENGINE=InnoDB;

-- RF04 registrar, RF05 listar, RF06 modificar, RF07 editar perfil,
-- RF09 eliminar (baja logica), RF03 recuperar contrasena, RNF1 privacidad
CREATE TABLE usuario (
  id_usuario           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_rol               TINYINT UNSIGNED NOT NULL,           -- FK -> rol
  nombre               VARCHAR(60)  NOT NULL,
  apellido             VARCHAR(60)  NOT NULL,
  correo               VARCHAR(100) NOT NULL,
  contrasena           VARCHAR(255) NOT NULL,               -- HASH (bcrypt/argon2), nunca texto plano
  telefono             VARCHAR(20)  NOT NULL,
  direccion            VARCHAR(150) NULL,
  direccion_entrega    VARCHAR(150) NULL,
  idioma               VARCHAR(5)   NOT NULL DEFAULT 'es',  -- preferencias de perfil (RF07)
  fuente               VARCHAR(30)  NOT NULL DEFAULT 'Predeterminada',
  tamano_fuente        TINYINT UNSIGNED NOT NULL DEFAULT 14,
  estado               ENUM('Activo','Inactivo','Bloqueado') NOT NULL DEFAULT 'Activo',
  intentos_fallidos    TINYINT UNSIGNED NOT NULL DEFAULT 0, -- RF01 autenticacion segura
  bloqueado_hasta      DATETIME     NULL,
  codigo_recuperacion  VARCHAR(255) NULL,                   -- HASH del codigo enviado al correo (RF03)
  codigo_expira_en     DATETIME     NULL,
  acepta_datos         TINYINT(1)   NOT NULL DEFAULT 0,     -- RNF1: autorizacion de tratamiento de datos
  fecha_acepta_datos   DATETIME     NULL,
  fecha_registro       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  eliminado_en         DATETIME     NULL,                   -- RF09 baja logica
  PRIMARY KEY (id_usuario),
  UNIQUE KEY uq_usuario_correo (correo),
  KEY idx_usuario_rol (id_rol),
  KEY idx_usuario_estado (estado),
  CONSTRAINT fk_usuario_rol FOREIGN KEY (id_rol)
    REFERENCES rol (id_rol) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF01 inicio de sesion, RF02 cierre seguro, RF08 cambio de usuario sin reiniciar,
-- RNF (integridad de sesion): cierre automatico por inactividad -> expira_en
-- Una fila por sesion abierta. Cambiar de usuario = cerrar una fila y abrir otra.
CREATE TABLE sesion (
  id_sesion        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario       INT UNSIGNED NOT NULL,                   -- FK -> usuario
  token_hash       CHAR(64)     NOT NULL,                   -- SHA-256 del token de sesion
  dispositivo      ENUM('Web','Movil') NOT NULL,
  fecha_inicio     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  ultima_actividad DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expira_en        DATETIME     NOT NULL,                   -- ultima_actividad + tiempo de inactividad
  fecha_cierre     DATETIME     NULL,                       -- NULL = sesion abierta
  PRIMARY KEY (id_sesion),
  UNIQUE KEY uq_sesion_token (token_hash),
  KEY idx_sesion_usuario (id_usuario, fecha_cierre),
  CONSTRAINT ck_sesion_expira CHECK (expira_en > fecha_inicio),
  CONSTRAINT fk_sesion_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- Auditoria: RF09, RF23, RF51 (eliminacion con permisos de autorizacion),
-- RF27-RF29 (cambios de precio), RNF1 y RNF7 (trazabilidad, sin inconsistencias historicas)
CREATE TABLE bitacora (
  id_bitacora INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario  INT UNSIGNED NULL,                            -- FK -> usuario (quien actuo)
  accion      VARCHAR(40)  NOT NULL,                        -- CREAR, EDITAR, ELIMINAR, LOGIN...
  entidad     VARCHAR(40)  NOT NULL,                        -- tabla afectada
  id_registro INT UNSIGNED NULL,
  detalle     VARCHAR(255) NULL,                            -- ej. "precio 5000 -> 5500"
  fecha       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_bitacora),
  KEY idx_bitacora_usuario (id_usuario),
  KEY idx_bitacora_entidad (entidad, id_registro),
  CONSTRAINT fk_bitacora_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- =====================================================================
--  MODULO 2: PRODUCTOS / INVENTARIO (RF10-RF16, RF52, RF54, RF57)
--   CATEGORIA 1 ──< N PRODUCTO
--   PRODUCTO 0..1 ──< N PRODUCTO      (reemplazado por, RF14)
--   PRODUCTO 1 ──< N MOVIMIENTO_INVENTARIO
-- =====================================================================

-- RF15 agrupar productos por categoria o familia
CREATE TABLE categoria (
  id_categoria INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nombre       VARCHAR(45)  NOT NULL,
  descripcion  VARCHAR(150) NULL,
  PRIMARY KEY (id_categoria),
  UNIQUE KEY uq_categoria_nombre (nombre)
) ENGINE=InnoDB;

-- RF10 registrar, RF11 listar, RF12 consultar, RF13 estado, RF14 reemplazar,
-- RF16 eliminar, RF27 asignar precio, RF28 actualizar precio, RF29 consultar precio
-- NO hay columna stock: se calcula en v_producto_stock (3FN estricta).
CREATE TABLE producto (
  id_producto           INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_categoria          INT UNSIGNED  NOT NULL,             -- FK -> categoria (N:1)
  id_producto_reemplazo INT UNSIGNED  NULL,                 -- FK -> producto (RF14)
  nombre                VARCHAR(60)   NOT NULL,
  descripcion           VARCHAR(150)  NULL,
  precio                DECIMAL(12,2) NOT NULL,             -- precio de venta VIGENTE
  promocion             VARCHAR(100)  NULL,
  imagen_url            VARCHAR(255)  NULL,
  estado                ENUM('Activo','Inactivo','Agotado','Descontinuado') NOT NULL DEFAULT 'Activo',
  stock_minimo          INT           NOT NULL DEFAULT 0,   -- umbral de alerta
  fecha_reemplazo       DATETIME      NULL,
  eliminado_en          DATETIME      NULL,
  PRIMARY KEY (id_producto),
  UNIQUE KEY uq_producto_nombre (nombre),
  KEY idx_producto_categoria (id_categoria),
  KEY idx_producto_reemplazo (id_producto_reemplazo),
  KEY idx_producto_estado (estado),
  CONSTRAINT ck_producto_precio CHECK (precio >= 0),
  CONSTRAINT ck_producto_stock_min CHECK (stock_minimo >= 0),
  CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria)
    REFERENCES categoria (id_categoria) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_producto_reemplazo FOREIGN KEY (id_producto_reemplazo)
    REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;
-- Regla de la aplicacion: un producto no puede reemplazarse a si mismo
-- (un CHECK sobre id_producto_reemplazo no es posible: MySQL error 3823).

-- =====================================================================
--  MODULO 3: VENTAS (RF17-RF38)
--   USUARIO(cliente)  1 ──< N VENTA
--   USUARIO(vendedor) 0..1 ──< N VENTA
--   GRUPO_VENTA       0..1 ──< N VENTA            (RF22)
--   VENTA 1 ──< N DETALLE_VENTA >── N 1 PRODUCTO  (N:M resuelta)
--   VENTA 1 ──< N PAGO                            (RF30)
--   DETALLE_VENTA 1 ──< N PRODUCTO_RECHAZADO      (RF47-RF50)
--   VENTA 1 ──── 0..1 PUNTUACION                  (RF31-RF33)
--  Cotizacion (RF43-RF46) y carrito son estados de la venta.
-- =====================================================================

-- RF22 agrupar ventas por criterio
CREATE TABLE grupo_venta (
  id_grupo_venta INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario     INT UNSIGNED NOT NULL,
  nombre         VARCHAR(60)  NOT NULL,
  criterio       VARCHAR(100) NULL,
  fecha_creacion DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_grupo_venta),
  KEY idx_grupo_venta_usuario (id_usuario),
  CONSTRAINT fk_grupo_venta_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF17 registrar, RF18 listar cronologico, RF19 consultar, RF20 editar,
-- RF21 estado, RF23 anular/eliminar, RF24 cancelar, RF25 modificar pedidos de venta,
-- RF26 historial, RF43-RF46 cotizaciones
-- El total y el estado de pago NO se guardan: ver v_venta_total y v_venta_pago.
CREATE TABLE venta (
  id_venta          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_cliente        INT UNSIGNED NOT NULL,         -- FK -> usuario (rol Cliente)
  id_vendedor       INT UNSIGNED NULL,             -- FK -> usuario (rol Vendedor); NULL = compra del cliente en la app
  id_grupo_venta    INT UNSIGNED NULL,             -- FK -> grupo_venta
  estado            ENUM('Cotizacion','En carrito','Pendiente','En proceso','Enviada','Entregada','Cancelada')
                    NOT NULL DEFAULT 'Pendiente',
  fecha_venta       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  vigente_hasta     DATE         NULL,             -- solo cotizaciones (RF45 vigencia)
  direccion_entrega VARCHAR(150) NULL,
  eliminado_en      DATETIME     NULL,             -- RF23, RF51 (con bitacora)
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
  id_venta         INT UNSIGNED  NOT NULL,
  id_producto      INT UNSIGNED  NOT NULL,
  cantidad         INT           NOT NULL,
  precio_unitario  DECIMAL(12,2) NOT NULL,   -- precio HISTORICO pactado en esa venta (hecho propio de la linea)
  PRIMARY KEY (id_detalle_venta),
  UNIQUE KEY uq_detalle_venta (id_venta, id_producto),   -- RNF7: sin duplicados
  KEY idx_detalle_venta_producto (id_producto),
  CONSTRAINT ck_dv_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_dv_precio   CHECK (precio_unitario >= 0),
  CONSTRAINT fk_dv_venta    FOREIGN KEY (id_venta)    REFERENCES venta (id_venta)       ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dv_producto FOREIGN KEY (id_producto) REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF30 verificar estado de pago. Una venta puede tener varios pagos (abonos).
CREATE TABLE pago (
  id_pago    INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_venta   INT UNSIGNED  NOT NULL,                    -- FK -> venta
  id_usuario INT UNSIGNED  NOT NULL,                    -- FK -> usuario (quien registra el pago)
  metodo     ENUM('Efectivo','Transferencia','Tarjeta') NOT NULL,
  monto      DECIMAL(12,2) NOT NULL,
  estado     ENUM('Pendiente','Pagado','Rechazado') NOT NULL DEFAULT 'Pendiente',
  referencia VARCHAR(60)   NULL,
  fecha      DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pago),
  KEY idx_pago_venta (id_venta, estado),
  KEY idx_pago_usuario (id_usuario),
  CONSTRAINT ck_pago_monto CHECK (monto > 0),
  CONSTRAINT fk_pago_venta   FOREIGN KEY (id_venta)   REFERENCES venta (id_venta)     ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pago_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF47 registrar, RF48 estado de disposicion, RF49 editar motivo, RF50 eliminar
-- (el producto lo rechaza el cliente sobre una linea de venta)
CREATE TABLE producto_rechazado (
  id_producto_rechazado INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_detalle_venta      INT UNSIGNED NOT NULL,
  id_usuario            INT UNSIGNED NOT NULL,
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

-- RF31 registrar puntuacion, RF32 modificar, RF33 eliminar
-- UNIQUE(id_venta) => relacion 1:1. Regla de la app: solo ventas 'Entregada'.
CREATE TABLE puntuacion (
  id_puntuacion   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_venta        INT UNSIGNED NOT NULL,
  valor_estrellas TINYINT UNSIGNED NOT NULL,
  comentario      VARCHAR(255) NULL,
  fecha           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_puntuacion),
  UNIQUE KEY uq_puntuacion_venta (id_venta),
  CONSTRAINT ck_puntuacion_valor CHECK (valor_estrellas BETWEEN 1 AND 5),
  CONSTRAINT fk_puntuacion_venta FOREIGN KEY (id_venta)
    REFERENCES venta (id_venta) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- RF34 cargar publicidad asociada a un producto, RF35 actualizar material,
-- RF36 editar contenido, RF37 eliminar, RF38 envio de correos (ver notificacion)
CREATE TABLE publicidad (
  id_publicidad INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario    INT UNSIGNED NOT NULL,
  id_producto   INT UNSIGNED NULL,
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

-- =====================================================================
--  MODULO 4: PEDIDOS (RF52-RF60) - reabastecimiento con el proveedor
--   USUARIO(administrador) 1 ──< N PEDIDO
--   USUARIO(proveedor)     1 ──< N PEDIDO
--   USUARIO(empleado)      0..1 ──< N PEDIDO
--   PEDIDO 1 ──< N DETALLE_PEDIDO >── N 1 PRODUCTO
--   PEDIDO 1 ──< N FASE_PEDIDO
-- =====================================================================

-- RF59 registrar solicitud de productos a proveedores, RF53 consultar en tramite,
-- RF55 estado operacional (ultima fase)
CREATE TABLE pedido (
  id_pedido              INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_solicitante         INT UNSIGNED NOT NULL,
  id_proveedor           INT UNSIGNED NOT NULL,
  id_empleado            INT UNSIGNED NULL,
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

-- RF56 modificar cantidades, RF58 anular productos en fase de pedido,
-- RF60 modificar cantidades y referencias, empaquetado por producto (avance)
CREATE TABLE detalle_pedido (
  id_detalle_pedido  INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_pedido          INT UNSIGNED  NOT NULL,
  id_producto        INT UNSIGNED  NOT NULL,
  cantidad           INT           NOT NULL,
  precio_unitario    DECIMAL(12,2) NULL,
  estado_empaquetado ENUM('En empaquetado','Empaquetado','Listo para entrega') NULL,
  fecha_empaquetado  DATETIME      NULL,
  PRIMARY KEY (id_detalle_pedido),
  UNIQUE KEY uq_detalle_pedido (id_pedido, id_producto),
  KEY idx_detalle_pedido_producto (id_producto),
  CONSTRAINT ck_dp_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_dp_precio   CHECK (precio_unitario IS NULL OR precio_unitario >= 0),
  CONSTRAINT fk_dp_pedido   FOREIGN KEY (id_pedido)   REFERENCES pedido (id_pedido)     ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dp_producto FOREIGN KEY (id_producto) REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF55 registrar y actualizar el estado operacional (historial de fases)
CREATE TABLE fase_pedido (
  id_fase_pedido INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_pedido      INT UNSIGNED NOT NULL,
  id_usuario     INT UNSIGNED NOT NULL,
  estado         ENUM('Solicitado','En preparacion','Despachado','En camino','Llegada','Cancelado') NOT NULL,
  fecha_cambio   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_fase_pedido),
  KEY idx_fase_pedido (id_pedido, fecha_cambio),
  KEY idx_fase_usuario (id_usuario),
  CONSTRAINT fk_fase_pedido  FOREIGN KEY (id_pedido)  REFERENCES pedido (id_pedido)   ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_fase_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF52 existencias, RF54 entrada de producto, RF57 baja, RF24 reversion al cancelar.
-- cantidad con signo: positiva entra, negativa sale. El saldo = SUMA (v_producto_stock).
CREATE TABLE movimiento_inventario (
  id_movimiento     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_producto       INT UNSIGNED NOT NULL,
  id_usuario        INT UNSIGNED NOT NULL,
  id_detalle_venta  INT UNSIGNED NULL,
  id_detalle_pedido INT UNSIGNED NULL,
  tipo              ENUM('Entrada por pedido','Salida por venta','Reversion por cancelacion','Ajuste manual','Baja') NOT NULL,
  cantidad          INT          NOT NULL,
  observacion       VARCHAR(150) NULL,
  fecha             DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_movimiento),
  KEY idx_mov_producto (id_producto, fecha),
  KEY idx_mov_usuario (id_usuario),
  KEY idx_mov_detalle_venta (id_detalle_venta),
  KEY idx_mov_detalle_pedido (id_detalle_pedido),
  CONSTRAINT ck_mov_signo CHECK (
       (tipo IN ('Entrada por pedido','Reversion por cancelacion') AND cantidad > 0)
    OR (tipo IN ('Salida por venta','Baja') AND cantidad < 0)
    OR (tipo = 'Ajuste manual' AND cantidad <> 0)),
  CONSTRAINT fk_mov_producto FOREIGN KEY (id_producto)       REFERENCES producto (id_producto)             ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_usuario  FOREIGN KEY (id_usuario)        REFERENCES usuario (id_usuario)               ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_dventa   FOREIGN KEY (id_detalle_venta)  REFERENCES detalle_venta (id_detalle_venta)   ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_dpedido  FOREIGN KEY (id_detalle_pedido) REFERENCES detalle_pedido (id_detalle_pedido) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- =====================================================================
--  MODULO 5: PQRS (RF39-RF42)
--   USUARIO 1 ──< N TICKET
--   TICKET  1 ──< N RESPUESTA_TICKET
--   USUARIO 1 ──< N RESPUESTA_TICKET   (quien responde)
-- =====================================================================

-- RF39 radicar (id_ticket = numero de radicado), RF40 estado, RF41 editar,
-- RF42 eliminar o cerrar
CREATE TABLE ticket (
  id_ticket      INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario     INT UNSIGNED NOT NULL,
  tipo           ENUM('Peticion','Queja','Reclamo','Sugerencia') NOT NULL,
  estado         ENUM('Abierto','En proceso','Resuelto','Cancelado','Cerrado') NOT NULL DEFAULT 'Abierto',
  asunto         VARCHAR(100) NOT NULL,
  descripcion    TEXT         NOT NULL,
  fecha_creacion DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  eliminado_en   DATETIME     NULL,
  PRIMARY KEY (id_ticket),
  KEY idx_ticket_usuario (id_usuario),
  KEY idx_ticket_estado (estado),
  CONSTRAINT fk_ticket_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF40 seguimiento: cada gestion o respuesta queda registrada
CREATE TABLE respuesta_ticket (
  id_respuesta_ticket INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_ticket           INT UNSIGNED NOT NULL,
  id_usuario          INT UNSIGNED NOT NULL,
  mensaje             TEXT         NOT NULL,
  fecha               DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_respuesta_ticket),
  KEY idx_resp_ticket (id_ticket, fecha),
  KEY idx_resp_usuario (id_usuario),
  CONSTRAINT fk_resp_ticket  FOREIGN KEY (id_ticket)  REFERENCES ticket (id_ticket)   ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_resp_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- =====================================================================
--  TRANSVERSAL: NOTIFICACION (RNF8, RF38 y avisos de todos los modulos)
-- =====================================================================
CREATE TABLE notificacion (
  id_notificacion INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_destinatario INT UNSIGNED NOT NULL,
  id_remitente    INT UNSIGNED NULL,                -- NULL = sistema
  tipo            ENUM('Faltante de producto','Pedido','Llegada de producto','Avance de empaquetado',
                       'Estado de venta','PQR','Publicidad','General') NOT NULL,
  canal           ENUM('App','Correo','App y correo') NOT NULL DEFAULT 'App',
  asunto          VARCHAR(100) NOT NULL,
  mensaje         TEXT         NOT NULL,
  id_producto     INT UNSIGNED NULL,
  id_pedido       INT UNSIGNED NULL,
  id_venta        INT UNSIGNED NULL,
  id_ticket       INT UNSIGNED NULL,
  id_publicidad   INT UNSIGNED NULL,
  fecha_creacion  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  fecha_envio     DATETIME     NULL,                -- RNF8: confirmacion de que se envio/entrego
  fecha_lectura   DATETIME     NULL,                -- NULL = no leida
  PRIMARY KEY (id_notificacion),
  KEY idx_notif_destinatario (id_destinatario, fecha_lectura),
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
--  DATOS INICIALES
-- =====================================================================
INSERT INTO rol (nombre, descripcion) VALUES
 ('Administrador','Gestiona usuarios, inventario, ventas, pedidos y PQRS'),
 ('Vendedor','Registra y gestiona ventas y cotizaciones'),
 ('Empleado','Outsourcer: empaquetado y recepcion de pedidos'),
 ('Cliente','Compra productos y radica PQRS'),
 ('Proveedor','Atiende pedidos de reabastecimiento');

-- =====================================================================
--  VISTAS: todo dato derivado se calcula aqui, no se almacena (3FN)
-- =====================================================================
-- Total por venta/cotizacion (RF17, RF19, RF43-RF45)
CREATE VIEW v_venta_total AS
SELECT v.id_venta, COALESCE(SUM(d.cantidad * d.precio_unitario),0) AS total
FROM venta v LEFT JOIN detalle_venta d ON d.id_venta = v.id_venta
GROUP BY v.id_venta;

-- Total, pagado, saldo y estado de pago (RF30, RF21)
CREATE VIEW v_venta_pago AS
SELECT t.id_venta, t.total,
       COALESCE(p.pagado,0)         AS pagado,
       t.total - COALESCE(p.pagado,0) AS saldo,
       CASE WHEN t.total > 0 AND COALESCE(p.pagado,0) >= t.total THEN 'Pagado'
            WHEN COALESCE(p.pagado,0) > 0                        THEN 'Parcial'
            ELSE 'Pendiente' END     AS estado_pago
FROM v_venta_total t
LEFT JOIN (SELECT id_venta, SUM(monto) AS pagado
           FROM pago WHERE estado = 'Pagado' GROUP BY id_venta) p
       ON p.id_venta = t.id_venta;

-- Estado actual del pedido = ultima fase (RF55, RF53)
CREATE VIEW v_pedido_estado_actual AS
SELECT p.id_pedido, f.estado AS estado_actual, f.fecha_cambio
FROM pedido p
JOIN fase_pedido f ON f.id_fase_pedido =
     (SELECT MAX(f2.id_fase_pedido) FROM fase_pedido f2 WHERE f2.id_pedido = p.id_pedido);

-- Avance de empaquetado por pedido
CREATE VIEW v_pedido_empaquetado AS
SELECT id_pedido,
       COUNT(*) AS lineas,
       SUM(estado_empaquetado IN ('Empaquetado','Listo para entrega')) AS lineas_empaquetadas
FROM detalle_pedido GROUP BY id_pedido;

-- Stock actual por producto (RF52): suma de movimientos
CREATE VIEW v_producto_stock AS
SELECT p.id_producto, p.nombre, p.stock_minimo, p.estado, p.eliminado_en,
       COALESCE(SUM(m.cantidad),0) AS stock
FROM producto p LEFT JOIN movimiento_inventario m ON m.id_producto = p.id_producto
GROUP BY p.id_producto, p.nombre, p.stock_minimo, p.estado, p.eliminado_en;

-- Productos por debajo del minimo (alerta de faltante)
CREATE VIEW v_producto_stock_bajo AS
SELECT id_producto, nombre, stock, stock_minimo
FROM v_producto_stock
WHERE eliminado_en IS NULL AND stock <= stock_minimo;

-- Puntuacion consolidada (RF31)
CREATE VIEW v_puntuacion_consolidada AS
SELECT COUNT(*) AS total_puntuaciones, ROUND(AVG(valor_estrellas),2) AS promedio
FROM puntuacion;

USE db_sigap;

INSERT INTO usuario (
    id_rol,
    nombre,
    apellido,
    correo,
    contrasena,
    telefono
)
VALUES (
    4,
    'Usuario',
    'Prueba',
    'prueba.seguridad@sigap.test',
    SHA2('Sigap_Prueba_2026!', 256),
    '3000000000'
);

SELECT
    id_usuario,
    correo,
    LENGTH(contrasena) AS longitud_hash,
    CASE
        WHEN contrasena REGEXP '^[A-Fa-f0-9]{64}$'
        THEN 'SHA-256'
        ELSE 'OTRO FORMATO'
    END AS tipo_hash
FROM usuario;

DELIMITER //

CREATE PROCEDURE sp_verificar_contrasena(
    IN p_correo VARCHAR(100),
    IN p_contrasena VARCHAR(255)
)
BEGIN
    SELECT
        id_usuario,
        correo,
        CASE
            WHEN contrasena = SHA2(p_contrasena, 256)
            THEN 'CONTRASENA CORRECTA'
            ELSE 'CONTRASENA INCORRECTA'
        END AS resultado
    FROM usuario
    WHERE correo = p_correo;
END //

DELIMITER ;

USE db_sigap;

CALL sp_verificar_contrasena(
    'prueba.seguridad@sigap.test',
    'Sigap_Prueba_2026!'
);

CALL sp_verificar_contrasena(
    'prueba.seguridad@sigap.test',
    'ClaveIncorrecta123'
);

SHOW GRANTS FOR 'sigap_app'@'localhost';

GRANT EXECUTE
ON PROCEDURE db_sigap.sp_verificar_contrasena
TO 'sigap_app'@'localhost';

SHOW GRANTS FOR 'sigap_app'@'localhost';

USE db_sigap;

SELECT *
FROM bitacora
ORDER BY fecha DESC;

USE db_sigap;

INSERT INTO bitacora (
    id_usuario,
    accion,
    entidad,
    id_registro,
    detalle
)
VALUES (
    NULL,
    'PRUEBA_SEGURIDAD',
    'sistema',
    NULL,
    'Prueba de registro de auditoria de seguridad SIGAP'
);

SELECT *
FROM bitacora
ORDER BY fecha DESC;

SHOW GRANTS FOR 'sigap_app'@'localhost';

USE db_sigap;

SHOW TABLES LIKE 'bitacora';