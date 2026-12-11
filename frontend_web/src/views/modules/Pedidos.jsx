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

const ESTADOS_EMPAQUETADO = [
  "En empaquetado",
  "Empaquetado",
  "Listo para entrega",
];

export default function Pedidos() {
  const [pedidos, setPedidos] = useState([]);
  const [productos, setProductos] = useState([]);
  const [filtroFase, setFiltroFase] = useState("Todos");
  const [mostrarForm, setMostrarForm] = useState(false);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");

  const [form, setForm] = useState({
    proveedor: "",
    empleadoOutsourcer: "",
    productoId: "",
    cantidad: 10,
    fechaEstimadaEntrega: "",
    faseActual: "Solicitado",
    estadoEmpaquetado: "En empaquetado",
  });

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
          setForm((prev) =>
            prev.productoId ? prev : { ...prev, productoId: String(prods[0].id) }
          );
        }
      } catch {
        if (activa) {
          setError("No se pudo conectar con json-server en /pedidos o /productos.");
        }
      } finally {
        if (activa) {
          setCargando(false);
        }
      }
    }

    iniciar();
    return () => {
      activa = false;
    };
  }, []);

  const crearPedido = async (e) => {
    e.preventDefault();
    setError("");
    const prodSeleccionado = productos.find(
      (p) => String(p.id) === String(form.productoId)
    );
    const cantidad = Math.max(1, Number(form.cantidad) || 1);
    const precioUnit = prodSeleccionado ? Number(prodSeleccionado.precio) || 0 : 0;

    const payload = {
      proveedor: sanitizeText(form.proveedor),
      empleadoOutsourcer: sanitizeText(form.empleadoOutsourcer) || "Por asignar",
      productoId: prodSeleccionado ? prodSeleccionado.id : form.productoId,
      productoNombre: prodSeleccionado ? prodSeleccionado.nombre : "Presentación panela",
      cantidad,
      total: cantidad * precioUnit,
      fechaEstimadaEntrega: form.fechaEstimadaEntrega || "Por definir",
      faseActual: form.faseActual,
      estadoEmpaquetado: form.estadoEmpaquetado,
      fecha: new Date().toISOString().slice(0, 10),
    };

    try {
      const creado = await pedidosService.create(payload);
      setPedidos((prev) => [...prev, creado]);
      setForm({
        proveedor: "",
        empleadoOutsourcer: "",
        productoId: productos[0] ? String(productos[0].id) : "",
        cantidad: 10,
        fechaEstimadaEntrega: "",
        faseActual: "Solicitado",
        estadoEmpaquetado: "En empaquetado",
      });
      setMostrarForm(false);
    } catch {
      setError("Error al registrar el pedido a proveedor en json-server.");
    }
  };

  const actualizarCampoPedido = async (pedido, cambios) => {
    try {
      const actualizado = await pedidosService.update(pedido.id, cambios);
      setPedidos((prev) =>
        prev.map((p) => (p.id === pedido.id ? actualizado : p))
      );
    } catch {
      setError("Error al actualizar el seguimiento del pedido.");
    }
  };

  const eliminarPedido = async (id) => {
    if (!window.confirm(`¿Eliminar el pedido #${id}?`)) return;
    try {
      await pedidosService.remove(id);
      setPedidos((prev) => prev.filter((p) => p.id !== id));
    } catch {
      setError("Error al eliminar el pedido.");
    }
  };

  const filtrados =
    filtroFase === "Todos"
      ? pedidos
      : pedidos.filter((p) => (p.faseActual || p.estado) === filtroFase);

  return (
    <div className="mod-container">
      <div className="mod-top">
        <div>
          <h2>Módulo de Pedidos y Empaquetado</h2>
          <p>Reabastecimiento con proveedores, fases operativas y avance del outsourcer.</p>
        </div>
        <button
          type="button"
          className="btn-green"
          onClick={() => setMostrarForm((v) => !v)}
        >
          {mostrarForm ? "Cerrar formulario" : "+ Solicitar a proveedor"}
        </button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="mod-toolbar">
        <select
          className="mod-select"
          value={filtroFase}
          onChange={(e) => setFiltroFase(e.target.value)}
        >
          <option value="Todos">Todas las fases</option>
          {FASES_PEDIDO.map((fase) => (
            <option key={fase} value={fase}>{fase}</option>
          ))}
        </select>
      </div>

      {mostrarForm && (
        <form className="mod-card mod-form" onSubmit={crearPedido}>
          <h3>Registrar pedido a proveedor</h3>

          <div className="mod-field">
            <label>Proveedor / Trapiche</label>
            <input
              className="mod-input"
              required
              value={form.proveedor}
              onChange={(e) => setForm({ ...form, proveedor: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Empleado / Outsourcer empaquetado</label>
            <input
              className="mod-input"
              value={form.empleadoOutsourcer}
              onChange={(e) =>
                setForm({ ...form, empleadoOutsourcer: e.target.value })
              }
            />
          </div>

          <div className="mod-field">
            <label>Presentación de panela</label>
            <select
              className="mod-select"
              value={form.productoId}
              onChange={(e) => setForm({ ...form, productoId: e.target.value })}
            >
              {productos.map((p) => (
                <option key={p.id} value={p.id}>
                  {p.nombre} (${Number(p.precio || 0).toLocaleString("es-CO")})
                </option>
              ))}
            </select>
          </div>

          <div className="mod-field">
            <label>Cantidad</label>
            <input
              className="mod-input"
              type="number"
              min="1"
              required
              value={form.cantidad}
              onChange={(e) => setForm({ ...form, cantidad: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Fecha estimada entrega</label>
            <input
              className="mod-input"
              type="date"
              value={form.fechaEstimadaEntrega}
              onChange={(e) =>
                setForm({ ...form, fechaEstimadaEntrega: e.target.value })
              }
            />
          </div>

          <div className="mod-field">
            <label>Fase inicial</label>
            <select
              className="mod-select"
              value={form.faseActual}
              onChange={(e) => setForm({ ...form, faseActual: e.target.value })}
            >
              {FASES_PEDIDO.map((fase) => (
                <option key={fase} value={fase}>{fase}</option>
              ))}
            </select>
          </div>

          <div className="mod-actions">
            <button type="submit" className="btn-green">
              Confirmar pedido
            </button>
          </div>
        </form>
      )}

      <div className="table-box">
        <table className="mod-table">
          <thead>
            <tr>
              <th>ID</th>
              <th>Proveedor</th>
              <th>Panela</th>
              <th>Cant.</th>
              <th>Total</th>
              <th>Outsourcer</th>
              <th>Fase</th>
              <th>Empaquetado</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr>
                <td colSpan="9" className="empty-cell">Cargando pedidos...</td>
              </tr>
            ) : filtrados.length === 0 ? (
              <tr>
                <td colSpan="9" className="empty-cell">No hay pedidos en esta fase.</td>
              </tr>
            ) : (
              filtrados.map((ped) => (
                <tr key={ped.id}>
                  <td>{ped.id}</td>
                  <td>{ped.proveedor || ped.cliente}</td>
                  <td>{ped.productoNombre || ped.producto}</td>
                  <td>{ped.cantidad}</td>
                  <td>${Number(ped.total || 0).toLocaleString("es-CO")}</td>
                  <td>{ped.empleadoOutsourcer || "—"}</td>
                  <td>
                    <select
                      className="mod-select"
                      value={ped.faseActual || ped.estado || "Solicitado"}
                      onChange={(e) =>
                        actualizarCampoPedido(ped, { faseActual: e.target.value })
                      }
                    >
                      {FASES_PEDIDO.map((fase) => (
                        <option key={fase} value={fase}>{fase}</option>
                      ))}
                    </select>
                  </td>
                  <td>
                    <select
                      className="mod-select"
                      value={ped.estadoEmpaquetado || "En empaquetado"}
                      onChange={(e) =>
                        actualizarCampoPedido(ped, {
                          estadoEmpaquetado: e.target.value,
                        })
                      }
                    >
                      {ESTADOS_EMPAQUETADO.map((emp) => (
                        <option key={emp} value={emp}>{emp}</option>
                      ))}
                    </select>
                  </td>
                  <td>
                    <button
                      type="button"
                      className="btn-del"
                      onClick={() => eliminarPedido(ped.id)}
                    >
                      Eliminar
                    </button>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}