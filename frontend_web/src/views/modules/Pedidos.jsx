// src/views/modules/Pedidos.jsx
import { useEffect, useState } from "react";
import { pedidosService, productosService } from "../../services/sigapService";
import { sanitizeText } from "../../utils/security";
import "../../styles/modules.css";

const FASES_PEDIDO = [
  "Solicitado",
  "En preparacion",
  "Despachado",
  "En camino",
  "Llegada",
  "Cancelado",
];

const PORCENTAJE_POR_FASE = {
  Solicitado: 20,
  "En preparacion": 50,
  Despachado: 70,
  "En camino": 85,
  Llegada: 100,
  Cancelado: 0,
};

const FORM_VACIO = {
  productoId: "",
  cantidad: 100,
  proveedor: "",
  empleadoOutsourcer: "",
  fechaEstimadaEntrega: "",
  faseActual: "En preparacion",
  observaciones: "",
};

export default function Pedidos() {
  const [pedidos, setPedidos] = useState([]);
  const [productos, setProductos] = useState([]);
  const [filtroFase, setFiltroFase] = useState("Todos");
  const [modoVista, setModoVista] = useState("lista"); // "lista" | "crear" | "editar" | "eliminar"
  const [pedidoActivo, setPedidoActivo] = useState(null);
  const [form, setForm] = useState(FORM_VACIO);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    let activa = true;

    async function iniciar() {
      setCargando(true);
      setError("");
      try {
        const [listaPedidos, listaProductos] = await Promise.all([
          pedidosService.getAll(),
          productosService.getAll(),
        ]);
        if (!activa) return;

        const peds = Array.isArray(listaPedidos) ? listaPedidos : [];
        const prods = Array.isArray(listaProductos) ? listaProductos : [];
        setPedidos(peds);
        setProductos(prods);

        if (prods.length > 0) {
          setForm((prev) => ({ ...prev, productoId: String(prods[0].id) }));
        }
      } catch {
        if (activa) {
          setError("No se pudo conectar con json-server en /pedidos o /productos.");
        }
      } finally {
        if (activa) setCargando(false);
      }
    }

    iniciar();
    return () => {
      activa = false;
    };
  }, []);

  const abrirCrear = () => {
    setPedidoActivo(null);
    setForm({
      ...FORM_VACIO,
      productoId: productos[0] ? String(productos[0].id) : "",
    });
    setModoVista("crear");
  };

  const abrirEditar = (ped) => {
    setPedidoActivo(ped);
    setForm({
      productoId: ped.productoId ? String(ped.productoId) : productos[0] ? String(productos[0].id) : "",
      cantidad: ped.cantidad || 1,
      proveedor: ped.proveedor || "",
      empleadoOutsourcer: ped.empleadoOutsourcer || "",
      fechaEstimadaEntrega: ped.fechaEstimadaEntrega || "",
      faseActual: ped.faseActual || "En preparacion",
      observaciones: ped.observaciones || "Pedido de panela para abastecimiento de inventario.",
    });
    setModoVista("editar");
  };

  const abrirEliminar = (ped) => {
    setPedidoActivo(ped);
    setModoVista("eliminar");
  };

  const guardarPedido = async (e) => {
    e.preventDefault();
    setError("");
    const prod = productos.find((p) => String(p.id) === String(form.productoId));
    const cantidad = Math.max(1, Number(form.cantidad) || 1);
    const precioUnit = prod ? Number(prod.precio) || 0 : 0;

    const payload = {
      codigo:
        pedidoActivo?.codigo ||
        `PED-${String(pedidos.length + 1).padStart(3, "0")}`,
      productoId: prod ? prod.id : form.productoId,
      productoNombre: prod ? prod.nombre : pedidoActivo?.productoNombre || "Panela",
      cantidad,
      total: cantidad * precioUnit,
      proveedor: sanitizeText(form.proveedor),
      empleadoOutsourcer: sanitizeText(form.empleadoOutsourcer) || "Por asignar",
      fechaEstimadaEntrega: form.fechaEstimadaEntrega || "Por definir",
      faseActual: form.faseActual,
      estadoEmpaquetado:
        form.faseActual === "Llegada" ? "Listo para entrega" : "En empaquetado",
      observaciones: sanitizeText(form.observaciones),
      fecha: pedidoActivo?.fecha || new Date().toISOString().slice(0, 10),
    };

    try {
      if (modoVista === "editar" && pedidoActivo) {
        const actualizado = await pedidosService.update(pedidoActivo.id, payload);
        setPedidos((prev) =>
          prev.map((p) => (p.id === pedidoActivo.id ? actualizado : p))
        );
      } else {
        const creado = await pedidosService.create(payload);
        setPedidos((prev) => [...prev, creado]);
      }
      setModoVista("lista");
      setPedidoActivo(null);
    } catch {
      setError("Error al guardar el pedido en json-server.");
    }
  };

  const confirmarEliminacion = async () => {
    if (!pedidoActivo) return;
    try {
      await pedidosService.remove(pedidoActivo.id);
      setPedidos((prev) => prev.filter((p) => p.id !== pedidoActivo.id));
      setModoVista("lista");
      setPedidoActivo(null);
    } catch {
      setError("Error al eliminar el pedido.");
    }
  };

  if (modoVista === "crear" || modoVista === "editar") {
    return (
      <div className="form-contenedor grande">
        <div className="titulo-pantalla">
          <div className="icono">{modoVista === "editar" ? "✏️" : "🚚"}</div>
          <div>
            <h2>{modoVista === "editar" ? "Actualizar pedido" : "Registrar pedido"}</h2>
            <p>
              {modoVista === "editar"
                ? "Modificar la información de un pedido existente"
                : "Solicitar reabastecimiento de panela a proveedor"}
            </p>
          </div>
        </div>

        <form className="formulario" onSubmit={guardarPedido}>
          <div className="formulario-grid">
            <div>
              <label>Producto</label>
              <select
                value={form.productoId}
                onChange={(e) => setForm({ ...form, productoId: e.target.value })}
              >
                {productos.map((p) => (
                  <option key={p.id} value={p.id}>
                    {p.nombre}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label>Cantidad</label>
              <input
                type="number"
                min="1"
                required
                value={form.cantidad}
                onChange={(e) => setForm({ ...form, cantidad: e.target.value })}
              />
            </div>

            <div>
              <label>Proveedor</label>
              <input
                type="text"
                placeholder="Proveedor principal"
                required
                value={form.proveedor}
                onChange={(e) => setForm({ ...form, proveedor: e.target.value })}
              />
            </div>

            <div>
              <label>Fecha estimada</label>
              <input
                type="date"
                value={form.fechaEstimadaEntrega}
                onChange={(e) =>
                  setForm({ ...form, fechaEstimadaEntrega: e.target.value })
                }
              />
            </div>

            <div>
              <label>Fase del pedido</label>
              <select
                value={form.faseActual}
                onChange={(e) => setForm({ ...form, faseActual: e.target.value })}
              >
                {FASES_PEDIDO.map((f) => (
                  <option key={f} value={f}>
                    {f}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label>Outsourcer / Empaquetado</label>
              <input
                type="text"
                placeholder="Responsable de empaquetado"
                value={form.empleadoOutsourcer}
                onChange={(e) =>
                  setForm({ ...form, empleadoOutsourcer: e.target.value })
                }
              />
            </div>

            <div className="campo-completo">
              <label>Observaciones</label>
              <textarea
                placeholder="Pedido de panela para abastecimiento de inventario."
                value={form.observaciones}
                onChange={(e) =>
                  setForm({ ...form, observaciones: e.target.value })
                }
              />
            </div>
          </div>

          <div className="acciones">
            <button
              type="button"
              className="btn btn-secundario"
              onClick={() => setModoVista("lista")}
            >
              Cancelar
            </button>
            <button type="submit" className="btn btn-principal">
              {modoVista === "editar" ? "Guardar cambios" : "Registrar pedido"}
            </button>
          </div>
        </form>
      </div>
    );
  }

  if (modoVista === "eliminar" && pedidoActivo) {
    return (
      <div className="form-contenedor grande">
        <div className="titulo-pantalla">
          <div className="icono">🗑️</div>
          <div>
            <h2>Eliminar pedido</h2>
            <p>Eliminar un pedido existente del sistema</p>
          </div>
        </div>

        <div className="formulario">
          <div className="formulario-grid">
            <div>
              <label>Producto</label>
              <input type="text" value={pedidoActivo.productoNombre || ""} readOnly />
            </div>

            <div>
              <label>Cantidad</label>
              <input type="text" value={pedidoActivo.cantidad || ""} readOnly />
            </div>

            <div>
              <label>Proveedor</label>
              <input type="text" value={pedidoActivo.proveedor || ""} readOnly />
            </div>

            <div>
              <label>Fecha estimada</label>
              <input
                type="text"
                value={pedidoActivo.fechaEstimadaEntrega || "Por definir"}
                readOnly
              />
            </div>

            <div className="campo-completo">
              <label>Observaciones</label>
              <textarea
                value={
                  pedidoActivo.observaciones ||
                  "Pedido de panela para abastecimiento de inventario."
                }
                readOnly
              />
            </div>
          </div>

          <div className="acciones">
            <button
              type="button"
              className="btn btn-secundario"
              onClick={() => setModoVista("lista")}
            >
              Cancelar
            </button>
            <button
              type="button"
              className="btn btn-principal"
              onClick={confirmarEliminacion}
            >
              Confirmar eliminación
            </button>
          </div>
        </div>
      </div>
    );
  }

  const filtrados =
    filtroFase === "Todos"
      ? pedidos
      : pedidos.filter((p) => (p.faseActual || "Solicitado") === filtroFase);

  return (
    <div className="mod-container">
      <div className="titulo-seccion">
        <div>
          <h2>Pedidos</h2>
          <p>Seguimiento y gestión de pedidos — Panela Buenos Aires</p>
        </div>
        <button type="button" className="btn btn-principal" onClick={abrirCrear}>
          + Registrar pedido
        </button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="filtros">
        <select
          className="mod-select"
          value={filtroFase}
          onChange={(e) => setFiltroFase(e.target.value)}
        >
          <option value="Todos">Todas las fases</option>
          {FASES_PEDIDO.map((fase) => (
            <option key={fase} value={fase}>
              {fase}
            </option>
          ))}
        </select>
      </div>

      {cargando ? (
        <div className="mod-card empty-cell">Cargando pedidos...</div>
      ) : filtrados.length === 0 ? (
        <div className="mod-card empty-cell">No hay pedidos registrados.</div>
      ) : (
        <div className="pedidos-grid">
          {filtrados.map((ped) => {
            const fase = ped.faseActual || "En preparacion";
            const porcentaje = PORCENTAJE_POR_FASE[fase] ?? 70;
            const esRecibido = fase === "Llegada";
            const estadoTexto = esRecibido
              ? "Recibido"
              : fase === "Cancelado"
              ? "Cancelado"
              : "En proceso";
            const claseEstado = esRecibido
              ? "estado activo"
              : fase === "Cancelado"
              ? "estado inactivo"
              : "estado pendiente";

            return (
              <div className="pedido-card" key={ped.id}>
                <div className="pedido-header">
                  <strong>
                    {ped.codigo || `PED-${String(ped.id).padStart(3, "0")}`}
                  </strong>
                  <span className={claseEstado}>{estadoTexto}</span>
                </div>

                <h3>{ped.productoNombre || "Panela cuadrada"}</h3>
                <p>Cantidad solicitada: {ped.cantidad} unidades</p>

                <div className="progreso">
                  <div className="barra">
                    <div
                      className="barra-progreso"
                      style={{ width: `${porcentaje}%` }}
                    />
                  </div>
                  <span>{porcentaje}%</span>
                </div>

                <small>
                  Fase: {esRecibido ? "Producto recibido" : fase} · Proveedor:{" "}
                  {ped.proveedor || "Principal"}
                </small>

                <div className="acciones" style={{ marginTop: "16px" }}>
                  <button
                    type="button"
                    className="btn btn-principal"
                    onClick={() => abrirEditar(ped)}
                  >
                    Actualizar
                  </button>
                  <button
                    type="button"
                    className="btn btn-secundario"
                    onClick={() => abrirEliminar(ped)}
                  >
                    Eliminar
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}