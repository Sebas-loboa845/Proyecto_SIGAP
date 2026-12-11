// src/views/modules/Ventas.jsx
import { useEffect, useState } from "react";
import { productosService, ventasService } from "../../services/sigapService";
import { sanitizeText } from "../../utils/security";
import "../../styles/modules.css";

const FORMAS_PAGO = ["Efectivo", "Transferencia", "Tarjeta", "Crédito 30 días"];

export default function Ventas() {
  const [ventas, setVentas] = useState([]);
  const [productos, setProductos] = useState([]);
  const [busqueda, setBusqueda] = useState("");
  const [registrando, setRegistrando] = useState(false);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");

  const [form, setForm] = useState({
    cliente: "",
    productoId: "",
    cantidad: 1,
    formaPago: "Efectivo",
    pago: "Pagado",
    observaciones: "",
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
          setForm((prev) => ({ ...prev, productoId: String(prods[0].id) }));
        }
      } catch {
        if (activa) {
          setError("No se pudo conectar con json-server en /ventas.");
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

  const productoActual = productos.find(
    (p) => String(p.id) === String(form.productoId)
  );
  const cantidadNum = Math.max(0, Number(form.cantidad) || 0);
  const totalCalculado =
    cantidadNum * (productoActual ? Number(productoActual.precio) || 0 : 0);

  const registrarVenta = async (e) => {
    e.preventDefault();
    setError("");
    const cantidad = Math.max(1, Number(form.cantidad) || 1);
    const precioUnitario = productoActual ? Number(productoActual.precio) || 0 : 0;
    const estadoPago =
      form.formaPago === "Crédito 30 días" ? "Pendiente" : "Pagado";

    const payload = {
      codigo: `V-${String(ventas.length + 1).padStart(3, "0")}`,
      cliente: sanitizeText(form.cliente),
      productoId: productoActual ? productoActual.id : form.productoId,
      productoNombre: productoActual ? productoActual.nombre : "Panela",
      cantidad,
      precioUnitario,
      total: cantidad * precioUnitario,
      formaPago: form.formaPago,
      estado: estadoPago === "Pagado" ? "Completada" : "Pendiente",
      pago: estadoPago,
      observaciones: sanitizeText(form.observaciones),
      fecha: new Date().toLocaleDateString("es-CO"),
    };

    try {
      const creada = await ventasService.create(payload);
      setVentas((prev) => [...prev, creada]);
      setForm({
        cliente: "",
        productoId: productos[0] ? String(productos[0].id) : "",
        cantidad: 1,
        formaPago: "Efectivo",
        pago: "Pagado",
        observaciones: "",
      });
      setRegistrando(false);
    } catch {
      setError("Error al registrar la venta en json-server.");
    }
  };

  const alternarPago = async (venta) => {
    const nuevoPago = venta.pago === "Pagado" ? "Pendiente" : "Pagado";
    const nuevoEstado = nuevoPago === "Pagado" ? "Completada" : "Pendiente";
    try {
      const actualizada = await ventasService.update(venta.id, {
        pago: nuevoPago,
        estado: nuevoEstado,
      });
      setVentas((prev) =>
        prev.map((v) => (v.id === venta.id ? actualizada : v))
      );
    } catch {
      setError("Error al actualizar el estado de la venta.");
    }
  };

  if (registrando) {
    return (
      <div className="form-contenedor grande">
        <div className="titulo-pantalla">
          <div className="icono">🛒</div>
          <div>
            <h2>Registrar venta</h2>
            <p>Crear una nueva venta</p>
          </div>
        </div>

        <form className="formulario" onSubmit={registrarVenta}>
          <div className="formulario-grid">
            <div>
              <label>Cliente</label>
              <input
                type="text"
                placeholder="Nombre del cliente"
                required
                value={form.cliente}
                onChange={(e) => setForm({ ...form, cliente: e.target.value })}
              />
            </div>

            <div>
              <label>Producto</label>
              <select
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

            <div>
              <label>Cantidad</label>
              <input
                type="number"
                min="1"
                placeholder="Cantidad"
                required
                value={form.cantidad}
                onChange={(e) => setForm({ ...form, cantidad: e.target.value })}
              />
            </div>

            <div>
              <label>Forma de pago</label>
              <select
                value={form.formaPago}
                onChange={(e) => setForm({ ...form, formaPago: e.target.value })}
              >
                {FORMAS_PAGO.map((fp) => (
                  <option key={fp} value={fp}>
                    {fp}
                  </option>
                ))}
              </select>
            </div>

            <div className="campo-completo">
              <label>Observaciones</label>
              <textarea
                placeholder="Observaciones de la venta"
                value={form.observaciones}
                onChange={(e) =>
                  setForm({ ...form, observaciones: e.target.value })
                }
              />
            </div>
          </div>

          <div className="resumen-venta">
            <span>Total de la venta</span>
            <strong>${totalCalculado.toLocaleString("es-CO")}</strong>
          </div>

          <div className="acciones">
            <button
              type="button"
              className="btn btn-secundario"
              onClick={() => setRegistrando(false)}
            >
              Cancelar
            </button>
            <button type="submit" className="btn btn-principal">
              Registrar venta
            </button>
          </div>
        </form>
      </div>
    );
  }

  const filtradas = ventas.filter((v) =>
    `${v.codigo || ""} ${v.cliente || ""} ${v.estado || ""} ${v.pago || ""}`
      .toLowerCase()
      .includes(busqueda.toLowerCase())
  );

  return (
    <div className="mod-container">
      <div className="titulo-seccion">
        <div>
          <h2>Ventas</h2>
          <p>Registro y consulta de ventas</p>
        </div>
        <button
          type="button"
          className="btn btn-principal"
          onClick={() => setRegistrando(true)}
        >
          + Registrar venta
        </button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="tabla-contenedor">
        <div className="busqueda">
          <input
            type="text"
            placeholder="Buscar venta por código, cliente o estado..."
            value={busqueda}
            onChange={(e) => setBusqueda(e.target.value)}
          />
        </div>

        <table>
          <thead>
            <tr>
              <th>VENTA</th>
              <th>CLIENTE</th>
              <th>FECHA</th>
              <th>TOTAL</th>
              <th>ESTADO</th>
              <th>PAGO</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr>
                <td colSpan="6" className="empty-cell">
                  Cargando ventas...
                </td>
              </tr>
            ) : filtradas.length === 0 ? (
              <tr>
                <td colSpan="6" className="empty-cell">
                  No hay ventas registradas.
                </td>
              </tr>
            ) : (
              filtradas.map((vta) => {
                const estado =
                  vta.estado ||
                  (vta.pago === "Pendiente" ? "Pendiente" : "Completada");
                const pago =
                  vta.pago || (estado === "Completada" ? "Pagado" : "Pendiente");
                return (
                  <tr key={vta.id}>
                    <td>
                      <strong>
                        {vta.codigo || `V-${String(vta.id).padStart(3, "0")}`}
                      </strong>
                    </td>
                    <td>{vta.cliente}</td>
                    <td>{vta.fecha || "—"}</td>
                    <td>${Number(vta.total || 0).toLocaleString("es-CO")}</td>
                    <td>
                      <span
                        className={
                          estado === "Completada" || estado === "Pagada"
                            ? "estado activo"
                            : "estado pendiente"
                        }
                      >
                        {estado === "Pagada" ? "Completada" : estado}
                      </span>
                    </td>
                    <td>
                      <button
                        type="button"
                        className="btn-edit"
                        onClick={() => alternarPago(vta)}
                        title="Clic para cambiar estado de pago"
                      >
                        {pago}
                      </button>
                    </td>
                  </tr>
                );
              })
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}