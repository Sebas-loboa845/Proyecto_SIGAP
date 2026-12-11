// src/views/auth/RecuperarContrasena.jsx
import { useState } from "react";
import { Link } from "react-router-dom";
import { sanitizeText } from "../../utils/security";

export default function RecuperarContrasena() {
  const [correo, setCorreo] = useState("");
  const [enviado, setEnviado] = useState(false);

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!sanitizeText(correo)) return;
    setEnviado(true);
  };

  return (
    <div className="pantalla">
      <div className="login-contenedor">
        <span className="icono-grande">🔐</span>
        <h2 style={{ color: "#4e342e", marginBottom: "8px" }}>
          Recuperar contraseña
        </h2>
        <p style={{ color: "#78909c", fontSize: "14px", lineHeight: 1.5, marginBottom: "22px" }}>
          Ingrese su correo electrónico para recuperar el acceso a su cuenta.
        </p>

        {enviado ? (
          <div className="auth-msg">
            Se enviaron las instrucciones de recuperación a{" "}
            <strong>{sanitizeText(correo)}</strong>.
          </div>
        ) : (
          <form className="formulario" onSubmit={handleSubmit}>
            <label htmlFor="rec-correo">Correo electrónico</label>
            <input
              id="rec-correo"
              type="email"
              placeholder="ejemplo@correo.com"
              required
              value={correo}
              onChange={(e) => setCorreo(e.target.value)}
            />

            <button type="submit" className="btn btn-principal btn-completo">
              Recuperar contraseña
            </button>
          </form>
        )}

        <Link to="/login" className="volver">
          ← Volver al inicio de sesión
        </Link>
      </div>
    </div>
  );
}