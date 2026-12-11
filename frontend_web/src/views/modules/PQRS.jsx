// src/views/modules/Ventas.jsx
import { useEffect, useState } from "react";
import { productosService, ventasService } from "../../services/sigapService";
import { sanitizeText } from "../../utils/security";
import "../../styles/modules.css";

const ESTADOS_VENTA = ["Pendiente", "En proceso", "Pagada", "Entregada", "Cancelada"];

export default function Ventas() {
  const [ventas, setVentas] = useState([]);
  const [productos, setProductos] = useState([]);
  const [busqueda, setBusqueda] = useState("");
  const [mostrarForm, setMostrarForm] = useState(false);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");

  const [form, setForm] = useState({
    cliente: "",
    productoId: "",
    cantidad: 1,
    estado: "Pagada",
  });

  useEffect(() => {
    let activa = true;

    async function iniciar() {
      setCargando(true);
      setError("");
      try {
        const [listaVentas, listaProductos] = await Promise.all([
          ventasService.getAll(),
          productosService.getAll(),
        ]);
        if (!activa) return;

        const vts = Array.isArray(listaVentas) ? listaVentas : [];
        const prods = Array.isArray(listaProductos) ? listaProductos : [];
        setVentas(vts);
        setProductos(prods);

        if (prods.length > 0) {
          setForm((prev) =>
            prev.productoId ? prev : { ...prev, productoId: String(prods[0].id) }
          );
        }
      } catch {
        if (activa) {
          setError("No se pudo conectar con json-server en /ventas.");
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

  const registrarVenta = async (e) => {
    e.preventDefault();
    setError("");
    const prod = productos.find((p) => String(p.id) === String(form.productoId));
    const cantidad = Math.max(1, Number(form.cantidad) || 1);
    const precioUnitario = prod ? Number(prod.precio) || 0 : 0;

    const payload = {
      cliente: sanitizeText(form.cliente),
      productoId: prod ? prod.id : form.productoId,
      productoNombre: prod ? prod.nombre : "Presentación panela",
      cantidad,
      precioUnitario,
      total: cantidad * precioUnitario,
      estado: form.estado,
      fecha: new Date().toISOString().slice(0, 10),
    };

    try {
      const creada = await ventasService.create(payload);
      setVentas((prev) => [...prev, creada]);
      setForm({
        cliente: "",
        productoId: productos[0] ? String(productos[0].id) : "",
        cantidad: 1,
        estado: "Pagada",
      });
      setMostrarForm(false);
    } catch {
      setError("Error al registrar la venta en json-server.");
    }
  };

  const cambiarEstado = async (venta, nuevoEstado) => {
    try {
      const actualizada = await ventasService.update(venta.id, { estado: nuevoEstado });
      setVentas((prev) =>
        prev.map((v) => (v.id === venta.id ? actualizada : v))
      );
    } catch {
      setError("Error al actualizar el estado de la venta.");
    }
  };

  const eliminarVenta = async (id) => {
    if (!window.confirm(`¿Eliminar el registro de venta #${id}?`)) return;
    try {
      await ventasService.remove(id);
      setVentas((prev) => prev.filter((v) => v.id !== id));
    } catch {
      setError("Error al eliminar la venta.");
    }
  };

  const filtradas = ventas.filter((v) =>
    `${v.cliente || ""} ${v.productoNombre || ""} ${v.estado || ""}`
      .toLowerCase()
      .includes(busqueda.toLowerCase())
  );

  return (
    <div className="mod-container">
      <div className="mod-top">
        <div>
          <h2>Módulo de Ventas SIGAP</h2>
          <p>Registro y seguimiento de ventas de panela para Panela Buenos Aires.</p>
        </div>
        <button
          type="button"
          className="btn-green"
          onClick={() => setMostrarForm((v) => !v)}
        >
          {mostrarForm ? "Cerrar formulario" : "+ Registrar venta"}
        </button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="mod-toolbar">
        <input
          type="text"
          className="mod-input"
          placeholder="Buscar por cliente, presentación o estado..."
          value={busqueda}
          onChange={(e) => setBusqueda(e.target.value)}
        />
      </div>

      {mostrarForm && (
        <form className="mod-card mod-form" onSubmit={registrarVenta}>
          <h3>Nueva venta</h3>

          <div className="mod-field">
            <label>Cliente</label>
            <input
              className="mod-input"
              required
              value={form.cliente}
              onChange={(e) => setForm({ ...form, cliente: e.target.value })}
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
            <label>Estado</label>
            <select
              className="mod-select"
              value={form.estado}
              onChange={(e) => setForm({ ...form, estado: e.target.value })}
            >
              {ESTADOS_VENTA.map((st) => (
                <option key={st} value={st}>{st}</option>
              ))}
            </select>
          </div>

          <div className="mod-actions">
            <button type="submit" className="btn-green">Guardar venta</button>
          </div>
        </form>
      )}

      <div className="table-box">
        <table className="mod-table">
          <thead>
            <tr>
              <th>ID</th>
              <th>Cliente</th>
              <th>Producto</th>
              <th>Cant.</th>
              <th>Total</th>
              <th>Estado</th>
              <th>Fecha</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr>
                <td colSpan="8" className="empty-cell">Cargando ventas...</td>
              </tr>
            ) : filtradas.length === 0 ? (
              <tr>
                <td colSpan="8" className="empty-cell">No hay ventas registradas.</td>
              </tr>
            ) : (
              filtradas.map((vta) => (
                <tr key={vta.id}>
                  <td>{vta.id}</td>
                  <td>{vta.cliente}</td>
                  <td>{vta.productoNombre}</td>
                  <td>{vta.cantidad}</td>
                  <td>${Number(vta.total || 0).toLocaleString("es-CO")}</td>
                  <td>
                    <select
                      className="mod-select"
                      value={vta.estado || "Pendiente"}
                      onChange={(e) => cambiarEstado(vta, e.target.value)}
                    >
                      {ESTADOS_VENTA.map((st) => (
                        <option key={st} value={st}>{st}</option>
                      ))}
                    </select>
                  </td>
                  <td>{vta.fecha || "—"}</td>
                  <td>
                    <button
                      type="button"
                      className="btn-del"
                      onClick={() => eliminarVenta(vta.id)}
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