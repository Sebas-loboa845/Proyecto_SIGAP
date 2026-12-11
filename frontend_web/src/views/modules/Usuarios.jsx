// src/views/modules/Usuarios.jsx
import { useEffect, useState } from "react";
import { usuariosService } from "../../services/sigapService";
import { maskEmail, sanitizeText } from "../../utils/security";
import "../../styles/modules.css";

const ROLES_SIGAP = [
  "Administrador",
  "Vendedor",
  "Empleado",
  "Proveedor",
  "Cliente",
];

const ESTADOS_USUARIO = ["Activo", "Inactivo", "Bloqueado"];

const FORM_INICIAL = {
  nombre: "",
  apellido: "",
  correo: "",
  telefono: "",
  rol: "Vendedor",
  estado: "Activo",
};

export default function Usuarios() {
  const [usuarios, setUsuarios] = useState([]);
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
        const data = await usuariosService.getAll();
        if (activa) {
          setUsuarios(Array.isArray(data) ? data : []);
        }
      } catch {
        if (activa) {
          setError("No se pudo conectar con json-server en /usuarios.");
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

  const abrirEditar = (usr) => {
    setEditandoId(usr.id);
    setForm({
      nombre: usr.nombre || "",
      apellido: usr.apellido || "",
      correo: usr.correo || usr.email || "",
      telefono: usr.telefono || "",
      rol: usr.rol || "Vendedor",
      estado: usr.estado || "Activo",
    });
    setMostrarForm(true);
  };

  const guardarUsuario = async (e) => {
    e.preventDefault();
    setError("");
    const payload = {
      nombre: sanitizeText(form.nombre),
      apellido: sanitizeText(form.apellido),
      correo: sanitizeText(form.correo),
      telefono: sanitizeText(form.telefono),
      rol: sanitizeText(form.rol),
      estado: sanitizeText(form.estado),
    };

    try {
      if (editandoId) {
        const actualizado = await usuariosService.update(editandoId, payload);
        setUsuarios((prev) =>
          prev.map((u) => (u.id === editandoId ? actualizado : u))
        );
      } else {
        const creado = await usuariosService.create(payload);
        setUsuarios((prev) => [...prev, creado]);
      }
      setForm(FORM_INICIAL);
      setEditandoId(null);
      setMostrarForm(false);
    } catch {
      setError("Error al guardar el usuario en json-server.");
    }
  };

  const eliminarUsuario = async (id, nombreCompleto) => {
    if (!window.confirm(`¿Eliminar al usuario "${nombreCompleto}"?`)) return;
    try {
      await usuariosService.remove(id);
      setUsuarios((prev) => prev.filter((u) => u.id !== id));
    } catch {
      setError("Error al eliminar el usuario.");
    }
  };

  const filtrados = usuarios.filter((u) =>
    `${u.nombre || ""} ${u.apellido || ""} ${u.correo || u.email || ""} ${u.rol || ""}`
      .toLowerCase()
      .includes(busqueda.toLowerCase())
  );

  return (
    <div className="mod-container">
      <div className="mod-top">
        <div>
          <h2>Módulo de Usuarios SIGAP</h2>
          <p>Administración de actores (Administrador, Vendedor, Empleado, Proveedor, Cliente).</p>
        </div>
        <button type="button" className="btn-green" onClick={abrirCrear}>
          + Nuevo usuario
        </button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="mod-toolbar">
        <input
          type="text"
          className="mod-input"
          placeholder="Buscar por nombre, apellido, correo o rol..."
          value={busqueda}
          onChange={(e) => setBusqueda(e.target.value)}
        />
      </div>

      {mostrarForm && (
        <form className="mod-card mod-form" onSubmit={guardarUsuario}>
          <h3>{editandoId ? "Editar usuario" : "Registrar usuario"}</h3>

          <div className="mod-field">
            <label>Nombre</label>
            <input
              className="mod-input"
              required
              value={form.nombre}
              onChange={(e) => setForm({ ...form, nombre: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Apellido</label>
            <input
              className="mod-input"
              required
              value={form.apellido}
              onChange={(e) => setForm({ ...form, apellido: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Correo electrónico</label>
            <input
              className="mod-input"
              type="email"
              required
              value={form.correo}
              onChange={(e) => setForm({ ...form, correo: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Teléfono</label>
            <input
              className="mod-input"
              required
              value={form.telefono}
              onChange={(e) => setForm({ ...form, telefono: e.target.value })}
            />
          </div>

          <div className="mod-field">
            <label>Rol</label>
            <select
              className="mod-select"
              value={form.rol}
              onChange={(e) => setForm({ ...form, rol: e.target.value })}
            >
              {ROLES_SIGAP.map((rol) => (
                <option key={rol} value={rol}>{rol}</option>
              ))}
            </select>
          </div>

          <div className="mod-field">
            <label>Estado</label>
            <select
              className="mod-select"
              value={form.estado}
              onChange={(e) => setForm({ ...form, estado: e.target.value })}
            >
              {ESTADOS_USUARIO.map((st) => (
                <option key={st} value={st}>{st}</option>
              ))}
            </select>
          </div>

          <div className="mod-actions">
            <button type="submit" className="btn-green">
              {editandoId ? "Actualizar" : "Guardar"}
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
              <th>Nombre completo</th>
              <th>Correo</th>
              <th>Teléfono</th>
              <th>Rol</th>
              <th>Estado</th>
              <th>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr>
                <td colSpan="7" className="empty-cell">Cargando usuarios...</td>
              </tr>
            ) : filtrados.length === 0 ? (
              <tr>
                <td colSpan="7" className="empty-cell">No hay usuarios registrados.</td>
              </tr>
            ) : (
              filtrados.map((usr) => {
                const nombreCompleto = `${usr.nombre || ""} ${usr.apellido || ""}`.trim();
                return (
                  <tr key={usr.id}>
                    <td>{usr.id}</td>
                    <td>{nombreCompleto || usr.nombre}</td>
                    <td>{maskEmail(usr.correo || usr.email)}</td>
                    <td>{usr.telefono || "—"}</td>
                    <td>{usr.rol}</td>
                    <td>
                      <span className={usr.estado === "Activo" ? "badge-ok" : "badge-warn"}>
                        {usr.estado}
                      </span>
                    </td>
                    <td>
                      <div className="row-btns">
                        <button
                          type="button"
                          className="btn-edit"
                          onClick={() => abrirEditar(usr)}
                        >
                          Editar
                        </button>
                        <button
                          type="button"
                          className="btn-del"
                          onClick={() => eliminarUsuario(usr.id, nombreCompleto || usr.nombre)}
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