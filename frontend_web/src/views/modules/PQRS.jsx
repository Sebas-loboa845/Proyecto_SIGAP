// src/views/modules/PQRS.jsx
import { useEffect, useState } from "react";
import { pqrsService } from "../../services/sigapService";
import { sanitizeText } from "../../utils/security";
import "../../styles/modules.css";

const TIPOS_PQR = ["Petición", "Queja", "Reclamo", "Sugerencia"];

export default function PQRS() {
  const [tickets, setTickets] = useState([]);
  const [registrando, setRegistrando] = useState(false);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState("");

  const [form, setForm] = useState({
    tipo: "",
    asunto: "",
    descripcion: "",
    evidenciaNombre: "",
  });

  useEffect(() => {
    let activa = true;

    async function iniciar() {
      setCargando(true);
      setError("");
      try {
        const data = await pqrsService.getAll();
        if (activa) {
          setTickets(Array.isArray(data) ? data : []);
        }
      } catch {
        if (activa) {
          setError("No se pudo conectar con json-server en /pqrs.");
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

  const registrarPqr = async (e) => {
    e.preventDefault();
    setError("");
    const numero = `PQR-${String(tickets.length + 1).padStart(3, "0")}`;

    const payload = {
      radicado: numero,
      tipo: form.tipo || "Petición",
      asunto: sanitizeText(form.asunto),
      descripcion: sanitizeText(form.descripcion),
      evidencia: sanitizeText(form.evidenciaNombre),
      estado: "En revisión",
      fecha: new Date().toLocaleDateString("es-CO"),
    };

    try {
      const creado = await pqrsService.create(payload);
      setTickets((prev) => [...prev, creado]);
      setForm({ tipo: "", asunto: "", descripcion: "", evidenciaNombre: "" });
      setRegistrando(false);
    } catch {
      setError("Error al registrar el PQR en json-server.");
    }
  };

  const alternarEstado = async (ticket) => {
    const nuevoEstado =
      ticket.estado === "Resuelta" ? "En revisión" : "Resuelta";
    try {
      const actualizado = await pqrsService.update(ticket.id, {
        estado: nuevoEstado,
      });
      setTickets((prev) =>
        prev.map((t) => (t.id === ticket.id ? actualizado : t))
      );
    } catch {
      setError("Error al actualizar el estado del PQR.");
    }
  };

  if (registrando) {
    return (
      <div className="form-contenedor grande">
        <div className="titulo-pantalla">
          <div className="icono">💬</div>
          <div>
            <h2>Registrar PQR</h2>
            <p>Registrar una petición, queja o reclamo</p>
          </div>
        </div>

        <form className="formulario" onSubmit={registrarPqr}>
          <div className="formulario-grid">
            <div>
              <label>Tipo de solicitud</label>
              <select
                required
                value={form.tipo}
                onChange={(e) => setForm({ ...form, tipo: e.target.value })}
              >
                <option value="">Seleccione</option>
                {TIPOS_PQR.map((tp) => (
                  <option key={tp} value={tp}>
                    {tp}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label>Asunto</label>
              <input
                type="text"
                placeholder="Asunto de la solicitud"
                required
                value={form.asunto}
                onChange={(e) => setForm({ ...form, asunto: e.target.value })}
              />
            </div>

            <div className="campo-completo">
              <label>Descripción</label>
              <textarea
                placeholder="Describa detalladamente su solicitud"
                required
                value={form.descripcion}
                onChange={(e) =>
                  setForm({ ...form, descripcion: e.target.value })
                }
              />
            </div>

            <div className="campo-completo">
              <label>Adjuntar evidencia</label>
              <input
                type="file"
                onChange={(e) =>
                  setForm({
                    ...form,
                    evidenciaNombre: e.target.files?.[0]?.name || "",
                  })
                }
              />
            </div>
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
              Registrar PQR
            </button>
          </div>
        </form>
      </div>
    );
  }

  return (
    <div className="mod-container">
      <div className="titulo-seccion">
        <div>
          <h2>PQR</h2>
          <p>Petición, queja, reclamo y solicitudes</p>
        </div>
        <button
          type="button"
          className="btn btn-principal"
          onClick={() => setRegistrando(true)}
        >
          + Registrar PQR
        </button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="tabla-contenedor">
        <table>
          <thead>
            <tr>
              <th>NÚMERO</th>
              <th>TIPO</th>
              <th>ASUNTO</th>
              <th>FECHA</th>
              <th>ESTADO</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr>
                <td colSpan="5" className="empty-cell">
                  Cargando solicitudes PQR...
                </td>
              </tr>
            ) : tickets.length === 0 ? (
              <tr>
                <td colSpan="5" className="empty-cell">
                  No hay solicitudes PQR registradas.
                </td>
              </tr>
            ) : (
              tickets.map((tkt) => {
                const resuelta =
                  tkt.estado === "Resuelta" || tkt.estado === "Resuelto";
                return (
                  <tr key={tkt.id}>
                    <td>
                      <strong>
                        {tkt.radicado || `PQR-${String(tkt.id).padStart(3, "0")}`}
                      </strong>
                    </td>
                    <td>{tkt.tipo}</td>
                    <td>{tkt.asunto}</td>
                    <td>{tkt.fecha || "—"}</td>
                    <td>
                      <button
                        type="button"
                        onClick={() => alternarEstado(tkt)}
                        className={resuelta ? "estado activo" : "estado pendiente"}
                        style={{ border: "none", cursor: "pointer" }}
                        title="Clic para cambiar estado"
                      >
                        {resuelta ? "Resuelta" : tkt.estado || "En revisión"}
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