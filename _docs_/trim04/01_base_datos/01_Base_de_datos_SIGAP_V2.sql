DROP DATABASE IF EXISTS db_sigap;
CREATE DATABASE db_sigap CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE db_sigap;


CREATE TABLE usuario (
  id_usuario          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  rol                 ENUM('Administrador','Vendedor','Empleado','Cliente','Proveedor') NOT NULL,
  nombre              VARCHAR(60)  NOT NULL,
  apellido            VARCHAR(60)  NOT NULL,
  correo              VARCHAR(100) NOT NULL,
  contrasena          VARCHAR(255) NOT NULL,              
  telefono            VARCHAR(20)  NOT NULL,
  direccion           VARCHAR(150) NULL,                  
  direccion_entrega   VARCHAR(150) NULL,                  
  idioma              VARCHAR(5)   NOT NULL DEFAULT 'es', 
  fuente              VARCHAR(30)  NOT NULL DEFAULT 'Predeterminada',
  tamano_fuente       TINYINT UNSIGNED NOT NULL DEFAULT 14,
  codigo_recuperacion VARCHAR(255) NULL,                  
  codigo_expira_en    DATETIME     NULL,
  estado              TINYINT(1)   NOT NULL DEFAULT 1,    
  fecha_registro      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  eliminado_en        DATETIME     NULL,                  
  PRIMARY KEY (id_usuario),
  UNIQUE KEY uq_usuario_correo (correo),
  KEY idx_usuario_rol (rol)
) ENGINE=InnoDB;


CREATE TABLE bitacora (
  id_bitacora INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_usuario  INT UNSIGNED NULL,                    
  accion      VARCHAR(40)  NOT NULL,                
  entidad     VARCHAR(40)  NOT NULL,               
  id_registro INT UNSIGNED NULL,
  detalle     VARCHAR(255) NULL,                    
  fecha       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_bitacora),
  KEY idx_bitacora_usuario (id_usuario),
  KEY idx_bitacora_entidad (entidad, id_registro),
  CONSTRAINT fk_bitacora_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;


CREATE TABLE categoria (
  id_categoria INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nombre       VARCHAR(45)  NOT NULL,
  descripcion  VARCHAR(150) NULL,
  PRIMARY KEY (id_categoria),
  UNIQUE KEY uq_categoria_nombre (nombre)
) ENGINE=InnoDB;


CREATE TABLE productos (
  id_producto          INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_categoria         INT UNSIGNED  NOT NULL,       
  id_producto_reemplazo INT UNSIGNED NULL,           
  nombre               VARCHAR(60)   NOT NULL,
  descripcion          VARCHAR(150)  NULL,
  precio               DECIMAL(12,2) NOT NULL,       
  promocion            VARCHAR(100)  NULL,           
  imagen_url           VARCHAR(255)  NULL,           
  estado               ENUM('Activo','Inactivo','Agotado','Descontinuado') NOT NULL DEFAULT 'Activo',
  stock                INT           NOT NULL DEFAULT 0,   
  stock_minimo         INT           NOT NULL DEFAULT 0,   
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


CREATE TABLE venta (
  id_venta          INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_cliente        INT UNSIGNED NOT NULL,          
  id_vendedor       INT UNSIGNED NULL,             
  id_grupo_venta    INT UNSIGNED NULL,              
  estado            ENUM('Cotizacion','En carrito','Pendiente','En proceso','Enviada','Entregada','Cancelada')
                    NOT NULL DEFAULT 'Pendiente',
  fecha_venta       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  vigente_hasta     DATE         NULL,              
  direccion_entrega VARCHAR(150) NULL,              
  metodo_pago       ENUM('Efectivo','Transferencia','Tarjeta') NULL,    
  estado_pago       ENUM('Pendiente','Pagado','Rechazado') NOT NULL DEFAULT 'Pendiente',  
  referencia_pago   VARCHAR(60)  NULL,
  fecha_pago        DATETIME     NULL,
  eliminado_en      DATETIME     NULL,              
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
  precio_unitario  DECIMAL(12,2) NOT NULL,         
  PRIMARY KEY (id_detalle_venta),
  UNIQUE KEY uq_detalle_venta (id_venta, id_producto),
  KEY idx_detalle_venta_producto (id_producto),
  CONSTRAINT ck_dv_cantidad CHECK (cantidad > 0),
  CONSTRAINT ck_dv_precio   CHECK (precio_unitario >= 0),
  CONSTRAINT fk_dv_venta    FOREIGN KEY (id_venta)    REFERENCES venta (id_venta)       ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_dv_producto FOREIGN KEY (id_producto) REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;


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


CREATE TABLE detalle_pedido (
  id_detalle_pedido  INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  id_pedido          INT UNSIGNED  NOT NULL,       
  id_producto        INT UNSIGNED  NOT NULL,        
  cantidad           INT           NOT NULL,
  precio_unitario    DECIMAL(12,2) NULL,           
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
  CONSTRAINT ck_mov_cantidad CHECK (cantidad <> 0),
  CONSTRAINT fk_mov_producto FOREIGN KEY (id_producto)       REFERENCES producto (id_producto)             ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_usuario  FOREIGN KEY (id_usuario)        REFERENCES usuario (id_usuario)               ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_dventa   FOREIGN KEY (id_detalle_venta)  REFERENCES detalle_venta (id_detalle_venta)   ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_mov_dpedido  FOREIGN KEY (id_detalle_pedido) REFERENCES detalle_pedido (id_detalle_pedido) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;



CREATE TABLE ticket (
  id_ticket            INT UNSIGNED NOT NULL AUTO_INCREMENT,  
  id_usuario           INT UNSIGNED NOT NULL,                  
  id_usuario_respuesta INT UNSIGNED NULL,                      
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


CREATE TABLE notificacion (
  id_notificacion INT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_destinatario INT UNSIGNED NOT NULL,            
  id_remitente    INT UNSIGNED NULL,                
  tipo            ENUM('Faltante de producto','Pedido','Llegada de producto','Avance de empaquetado',
                       'Estado de venta','PQR','Publicidad','General') NOT NULL,
  asunto          VARCHAR(100) NOT NULL,
  mensaje         TEXT         NOT NULL,
  id_producto     INT UNSIGNED NULL,                
  id_pedido       INT UNSIGNED NULL,                
  id_venta        INT UNSIGNED NULL,                
  id_ticket       INT UNSIGNED NULL,                
  id_publicidad   INT UNSIGNED NULL,                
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


CREATE VIEW v_venta_total AS
SELECT v.id_venta,
       SUM(d.cantidad * d.precio_unitario) AS total
FROM venta v
JOIN detalle_venta d ON d.id_venta = v.id_venta
GROUP BY v.id_venta;


CREATE VIEW v_pedido_estado_actual AS
SELECT p.id_pedido,
       f.estado AS estado_actual,
       f.fecha_cambio
FROM pedido p
JOIN fase_pedido f ON f.id_fase_pedido =
     (SELECT MAX(f2.id_fase_pedido) FROM fase_pedido f2 WHERE f2.id_pedido = p.id_pedido);


CREATE VIEW v_producto_stock_bajo AS
SELECT id_producto, nombre, stock, stock_minimo
FROM producto
WHERE eliminado_en IS NULL AND stock <= stock_minimo;
