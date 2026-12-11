// src/views/auth/Register.jsx
import { useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import { usuariosService } from "../../services/sigapService";
import { sanitizeText } from "../../utils/security";

const FORM_INICIAL = {
  nombre: "",
  apellido: "",
  correo: "",
  telefono: "",
  direccion: "",
  rol: "Cliente",
  password: "",
  confirmPassword: "",
};

export default function Register() {
  const navigate = useNavigate();
  const [form, setForm] = useState(FORM_INICIAL);
  const [error, setError] = useState("");
  const [guardando, setGuardando] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError("");

    if (form.password && form.password !== form.confirmPassword) {
      setError("Las contraseñas no coinciden.");
      return;
    }

    setGuardando(true);
    try {
      const payload = {
        nombre: sanitizeText(form.nombre),
        apellido: sanitizeText(form.apellido),
        correo: sanitizeText(form.correo),
        telefono: sanitizeText(form.telefono),
        direccion: sanitizeText(form.direccion),
        rol: form.rol,
        estado: "Activo",
        fechaRegistro: new Date().toISOString().slice(0, 10),
      };

      await usuariosService.create(payload);
      setForm(FORM_INICIAL);
      navigate("/login", { state: { registrado: true } });
    } catch {
      setError(
        "No se pudo completar el registro. Verifica que json-server esté activo en el puerto 3001."
      );
    } finally {
      setGuardando(false);
    }
  };

  return (
    <div className="pantalla">
      <div className="form-contenedor grande">
        <div className="titulo-pantalla">
          <div className="icono">👤</div>
          <div>
            <h2>Registrar usuario</h2>
            <p>Crear una nueva cuenta en SIGAP — Panela Buenos Aires</p>
          </div>
        </div>

        {error && (
          <div className="alert-error" style={{ marginBottom: "16px" }}>
            {error}
          </div>
        )}

        <form className="formulario" onSubmit={handleSubmit}>
          <div className="formulario-grid">
            <div>
              <label htmlFor="reg-nombre">Nombre</label>
              <input
                id="reg-nombre"
                type="text"
                placeholder="Nombre"
                required
                value={form.nombre}
                onChange={(e) => setForm({ ...form, nombre: e.target.value })}
              />
            </div>

            <div>
              <label htmlFor="reg-apellido">Apellidos</label>
              <input
                id="reg-apellido"
                type="text"
                placeholder="Apellidos"
                required
                value={form.apellido}
                onChange={(e) => setForm({ ...form, apellido: e.target.value })}
              />
            </div>

            <div>
              <label htmlFor="reg-correo">Correo electrónico</label>
              <input
                id="reg-correo"
                type="email"
                placeholder="correo@ejemplo.com"
                required
                value={form.correo}
                onChange={(e) => setForm({ ...form, correo: e.target.value })}
              />
            </div>

            <div>
              <label htmlFor="reg-telefono">Teléfono</label>
              <input
                id="reg-telefono"
                type="text"
                placeholder="Teléfono"
                required
                value={form.telefono}
                onChange={(e) => setForm({ ...form, telefono: e.target.value })}
              />
            </div>

            <div>
              <label htmlFor="reg-rol">Tipo de usuario</label>
              <select
                id="reg-rol"
                value={form.rol}
                onChange={(e) => setForm({ ...form, rol: e.target.value })}
              >
                <option value="Cliente">Cliente</option>
                <option value="Vendedor">Vendedor</option>
                <option value="Empleado">Empleado</option>
                <option value="Proveedor">Proveedor</option>
              </select>
            </div>

            <div>
              <label htmlFor="reg-direccion">Dirección</label>
              <input
                id="reg-direccion"
                type="text"
                placeholder="Dirección de contacto o entrega"
                value={form.direccion}
                onChange={(e) => setForm({ ...form, direccion: e.target.value })}
              />
            </div>

            <div>
              <label htmlFor="reg-pass">Contraseña</label>
              <input
                id="reg-pass"
                type="password"
                placeholder="Contraseña"
                value={form.password}
                onChange={(e) => setForm({ ...form, password: e.target.value })}
              />
            </div>

            <div>
              <label htmlFor="reg-pass2">Confirmar contraseña</label>
              <input
                id="reg-pass2"
                type="password"
                placeholder="Confirmar contraseña"
                value={form.confirmPassword}
                onChange={(e) =>
                  setForm({ ...form, confirmPassword: e.target.value })
                }
              />
            </div>
          </div>

          <div className="acciones">
            <Link to="/login" className="btn btn-secundario">
              Cancelar
            </Link>
            <button
              type="submit"
              className="btn btn-principal"
              disabled={guardando}
            >
              {guardando ? "Registrando..." : "Registrar usuario"}
            </button>
          </div>
        </form>

        <div className="registro">
          ¿Ya tienes cuenta? <Link to="/login">Iniciar sesión</Link>
        </div>
      </div>
    </div>
  );
}