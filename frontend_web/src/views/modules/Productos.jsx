// src/views/modules/Productos.jsx
import { useEffect, useState } from "react";
import { productosService } from "../../services/sigapService";
import { sanitizeText } from "../../utils/security";
import "../../styles/modules.css";

const LINEAS_PANELA = [
  "Panela en bloque",
  "Panela pulverizada",
  "Pastilla y porcionado",
  "Panela saborizada",
  "Miel de caña",
];

const ESTADOS_PRODUCTO = ["Activo", "Inactivo", "Agotado", "Descontinuado"];

const FORM_INICIAL = {
  nombre: "",
  categoria: "Panela en bloque",
  descripcion: "",
  precio: "",
  promocion: "",
  stock: "",
  stock_minimo: 10,
  estado: "Activo",
};

export default function Productos() {
  const [productos, setProductos] = useState([]);
  const [busqueda, setBusqueda] = useState("");
  const [form, setForm] = useState(FORM_INICIAL);
  const [editandoId, setEditandoId] = useState(null);
  const [mostrarForm, setMostrarForm] = useState(false);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    let activa = true;

    async function iniciar() {
      setCargando(true);
      setError("");
      try {
        const data = await productosService.getAll();
        if (activa) {
          setProductos(Array.isArray(data) ? data : []);
        }
      } catch {
        if (activa) {
          setError(
            "No se pudo conectar con json-server en /productos. Ejecuta 'npm run api' en otra terminal."
          );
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

  const abrirCrear = () => {
    setEditandoId(null);
    setForm(FORM_INICIAL);
    setMostrarForm(true);
  };

  const abrirEditar = (prod) => {
    setEditandoId(prod.id);
    setForm({
      nombre: prod.nombre || "",
      categoria: prod.categoria || "Panela en bloque",
      descripcion: prod.descripcion || "",
      precio: prod.precio ?? "",
      promocion: prod.promocion || "",
      stock: prod.stock ?? "",
      stock_minimo: prod.stock_minimo ?? 10,
      estado: prod.estado || "Activo",
    });
    setMostrarForm(true);
  };

  const guardarProducto = async (e) => {
    e.preventDefault();
    setError("");
    const stockNum = Math.max(0, Number(form.stock) || 0);
    const minimoNum = Math.max(0, Number(form.stock_minimo) || 0);

    const payload = {
      nombre: sanitizeText(form.nombre),
      categoria: sanitizeText(form.categoria),
      descripcion: sanitizeText(form.descripcion),
      precio: Math.max(0, Number(form.precio) || 0),
      promocion: sanitizeText(form.promocion) || "Sin promoción activa",
      stock: stockNum,
      stock_minimo: minimoNum,
      estado: stockNum === 0 && form.estado === "Activo" ? "Agotado" : form.estado,
    };

    try {
      if (editandoId) {
        const actualizado = await productosService.update(editandoId, payload);
        setProductos((prev) =>
          prev.map((p) => (p.id === editandoId ? actualizado : p))
        );
      } else {
        const creado = await productosService.create(payload);
        setProductos((prev) => [...prev, creado]);
      }
      setForm(FORM_INICIAL);
      setEditandoId(null);
      setMostrarForm(false);
    } catch {
      setError("Error al guardar la presentación de panela en json-server.");
    }
  };

  const eliminarProducto = async (id, nombre) => {
    if (!window.confirm(`¿Eliminar "${nombre}" del catálogo de Panela Buenos Aires?`)) {
      return;
    }
    try {
      await productosService.remove(id);
      setProductos((prev) => prev.filter((p) => p.id !== id));
    } catch {
      setError("Error al eliminar el producto.");
    }
  };

  const filtrados = productos.filter((p) =>
    `${p.nombre || ""} ${p.categoria || ""} ${p.descripcion || ""}`
      .toLowerCase()
      .includes(busqueda.toLowerCase())
  );

  return (
    <div className="mod-container">
      <div className="mod-top">
        <div>
          <h2>Módulo de Panela e Inventario</h2>
          <p>Panela Buenos Aires — Presentaciones, precios, promociones y alertas de stock.</p>
        </div>
        <button type="button" className="btn-green" onClick={abrirCrear}>
          + Registrar panela
        </button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="mod-toolbar">
        <input
          type="text"
          className="mod-input"
          placeholder="Buscar por presentación, línea o descripción..."
          value={busqueda}
          onChange={(e) => setBusqueda(e.target.value)}
        />
      </div>

      {mostrarForm && (
        <form className="mod-card mod-form" onSubmit={guardarProducto}>
          <h3>{editandoId ? "Editar presentación de panela" : "Nueva presentación de panela"}</h3>

          <div className="mod-field">
            <label>Presentación / Nombre</label>
            <input
              className="mod-input"
              required
              value={form.nombre}
              onChange={(e) => setForm({ ...form, nombre: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Línea de panela</label>
            <select
              className="mod-select"
              value={form.categoria}
              onChange={(e) => setForm({ ...form, categoria: e.target.value })}
            >
              {LINEAS_PANELA.map((linea) => (
                <option key={linea} value={linea}>{linea}</option>
              ))}
            </select>
          </div>

          <div className="mod-field">
            <label>Precio vigente (COP)</label>
            <input
              className="mod-input"
              type="number"
              min="0"
              required
              value={form.precio}
              onChange={(e) => setForm({ ...form, precio: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Existencias</label>
            <input
              className="mod-input"
              type="number"
              min="0"
              required
              value={form.stock}
              onChange={(e) => setForm({ ...form, stock: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Stock mínimo (alerta)</label>
            <input
              className="mod-input"
              type="number"
              min="0"
              value={form.stock_minimo}
              onChange={(e) => setForm({ ...form, stock_minimo: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Promoción</label>
            <input
              className="mod-input"
              value={form.promocion}
              onChange={(e) => setForm({ ...form, promocion: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Descripción</label>
            <input
              className="mod-input"
              value={form.descripcion}
              onChange={(e) => setForm({ ...form, descripcion: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Estado</label>
            <select
              className="mod-select"
              value={form.estado}
              onChange={(e) => setForm({ ...form, estado: e.target.value })}
            >
              {ESTADOS_PRODUCTO.map((st) => (
                <option key={st} value={st}>{st}</option>
              ))}
            </select>
          </div>

          <div className="mod-actions">
            <button type="submit" className="btn-green">
              {editandoId ? "Guardar cambios" : "Registrar"}
            </button>
            <button
              type="button"
              className="btn-gray"
              onClick={() => setMostrarForm(false)}
            >
              Cancelar
            </button>
          </div>
        </form>
      )}

      <div className="table-box">
        <table className="mod-table">
          <thead>
            <tr>
              <th>ID</th>
              <th>Presentación</th>
              <th>Línea</th>
              <th>Precio</th>
              <th>Stock / Mín.</th>
              <th>Promoción</th>
              <th>Estado</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr>
                <td colSpan="8" className="empty-cell">Cargando panela...</td>
              </tr>
            ) : filtrados.length === 0 ? (
              <tr>
                <td colSpan="8" className="empty-cell">No hay registros de panela.</td>
              </tr>
            ) : (
              filtrados.map((prod) => {
                const stockVal = Number(prod.stock || 0);
                const minVal = Number(prod.stock_minimo || 0);
                const bajoStock = stockVal <= minVal;
                return (
                  <tr key={prod.id}>
                    <td>{prod.id}</td>
                    <td>
                      <strong>{prod.nombre}</strong>
                      {prod.descripcion && (
                        <div style={{ fontSize: "0.78rem", color: "#6b7280" }}>
                          {prod.descripcion}
                        </div>
                      )}
                    </td>
                    <td>{prod.categoria}</td>
                    <td>${Number(prod.precio || 0).toLocaleString("es-CO")}</td>
                    <td>
                      {stockVal} / <span style={{ color: "#6b7280" }}>{minVal}</span>
                    </td>
                    <td>{prod.promocion || "—"}</td>
                    <td>
                      <span className={bajoStock ? "badge-warn" : "badge-ok"}>
                        {bajoStock ? `${prod.estado || "Bajo stock"}` : prod.estado || "Activo"}
                      </span>
                    </td>
                    <td>
                      <div className="row-btns">
                        <button
                          type="button"
                          className="btn-edit"
                          onClick={() => abrirEditar(prod)}
                        >
                          Editar
                        </button>
                        <button
                          type="button"
                          className="btn-del"
                          onClick={() => eliminarProducto(prod.id, prod.nombre)}
                        >
                          Eliminar
                        </button>
                      </div>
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