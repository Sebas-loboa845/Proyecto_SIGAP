// src/App.jsx
import { useEffect, useState } from "react";
import {
  Link,
  NavLink,
  Navigate,
  Route,
  Routes,
  useLocation,
  useNavigate,
} from "react-router-dom";
import Usuarios from "./views/modules/Usuarios";
import Productos from "./views/modules/Productos";
import Pedidos from "./views/modules/Pedidos";
import Ventas from "./views/modules/Ventas";
import PQRS from "./views/modules/PQRS";
import Register from "./views/auth/RegisterView";
import RecuperarContrasena from "./views/auth/Recuperarcontrasena";
import {
  pedidosService,
  pqrsService,
  productosService,
  usuariosService,
  ventasService,
} from "./services/sigapService";

const MODULOS_NAV = [
  { to: "/usuarios", label: "👥 Usuarios" },
  { to: "/productos", label: "📦 Productos" },
  { to: "/pedidos", label: "🚚 Pedidos" },
  { to: "/ventas", label: "🧾 Ventas" },
  { to: "/pqrs", label: "💬 PQR" },
];

function DashboardResumen() {
  const [stats, setStats] = useState({
    productos: 0,
    pedidos: 0,
    ventas: 0,
    pqrs: 0,
    usuarios: 0,
  });

  useEffect(() => {
    let active = true;

    async function cargar() {
      const [u, pr, pe, v, pq] = await Promise.all([
        usuariosService.getAll().catch(() => []),
        productosService.getAll().catch(() => []),
        pedidosService.getAll().catch(() => []),
        ventasService.getAll().catch(() => []),
        pqrsService.getAll().catch(() => []),
      ]);

      if (!active) return;
      setStats({
        usuarios: Array.isArray(u) ? u.length : 0,
        productos: Array.isArray(pr) ? pr.length : 0,
        pedidos: Array.isArray(pe) ? pe.length : 0,
        ventas: Array.isArray(v) ? v.length : 0,
        pqrs: Array.isArray(pq) ? pq.length : 0,
      });
    }

    cargar();
    return () => {
      active = false;
    };
  }, []);

  return (
    <div>
      <div className="titulo-seccion">
        <div>
          <h2>Dashboard</h2>
          <p>Resumen general del sistema — Panela Buenos Aires</p>
        </div>
      </div>

      <div className="estadisticas">
        <div className="estadistica">
          <span>👥</span>
          <div>
            <small>Usuarios</small>
            <strong>{stats.usuarios}</strong>
          </div>
        </div>

        <div className="estadistica">
          <span>📦</span>
          <div>
            <small>Productos</small>
            <strong>{stats.productos}</strong>
          </div>
        </div>

        <div className="estadistica">
          <span>🛒</span>
          <div>
            <small>Ventas</small>
            <strong>{stats.ventas}</strong>
          </div>
        </div>

        <div className="estadistica">
          <span>🚚</span>
          <div>
            <small>Pedidos</small>
            <strong>{stats.pedidos}</strong>
          </div>
        </div>
      </div>

      <div className="dashboard-grid">
        <div className="panel">
          <div className="panel-titulo">
            <h3>Accesos rápidos</h3>
          </div>
          <div className="accesos">
            <Link to="/productos">
              <span>📦</span>
              Registrar producto
            </Link>
            <Link to="/ventas">
              <span>🛒</span>
              Registrar venta
            </Link>
            <Link to="/pedidos">
              <span>🚚</span>
              Registrar pedido
            </Link>
            <Link to="/pqrs">
              <span>💬</span>
              Registrar PQR ({stats.pqrs})
            </Link>
          </div>
        </div>

        <div className="panel">
          <div className="panel-titulo">
            <h3>Actividad reciente</h3>
          </div>
          <div className="actividad">
            <p>📦 Producto actualizado ({stats.productos} en catálogo)</p>
            <p>🛒 Nueva venta registrada ({stats.ventas} operaciones)</p>
            <p>🚚 Pedido actualizado ({stats.pedidos} pedidos activos)</p>
            <p>💬 Solicitudes PQR ({stats.pqrs} radicados)</p>
          </div>
        </div>
      </div>
    </div>
  );
}

function InicioPublico() {
  return (
    <div className="pantalla">
      <header className="app-header">
        <div className="header-marca">
          <div className="header-marca-badge">S</div>
          <div>
            <strong>SIGAP</strong>
            <span>Sistema de Información y Gestión · Panela Buenos Aires</span>
          </div>
        </div>

        <div className="header-derecha">
          <Link to="/register" className="btn btn-secundario">
            Registrarse
          </Link>
          <Link to="/login" className="btn btn-principal">
            Iniciar sesión
          </Link>
        </div>
      </header>

      <div style={{ maxWidth: "1050px", margin: "50px auto", padding: "0 20px" }}>
        <div className="mod-card" style={{ padding: "36px", textAlign: "center" }}>
          <span className="estado pendiente" style={{ marginBottom: "14px" }}>
            Panela Buenos Aires
          </span>
          <h2 style={{ color: "#3e2723", fontSize: "32px", marginBottom: "12px" }}>
            Gestión integral de producción, pedidos y ventas de panela
          </h2>
          <p style={{ color: "#607d8b", maxWidth: "640px", margin: "0 auto 24px", lineHeight: 1.6 }}>
            Administra usuarios, presentaciones de panela, pedidos con proveedores y
            outsourcer, ventas y atención de PQR desde una sola plataforma.
          </p>
          <Link to="/login" className="btn btn-principal">
            Ingresar al sistema
          </Link>
        </div>
      </div>
    </div>
  );
}

function LoginVista({ onLogin }) {
  const location = useLocation();
  const [correo, setCorreo] = useState("");
  const [password, setPassword] = useState("");

  const handleSubmit = (e) => {
    e.preventDefault();
    onLogin();
  };

  return (
    <div className="pantalla">
      <div className="login-contenedor">
        <div className="login-logo">
          <div className="logo-icon">S</div>
          <h1>SIGAP</h1>
          <p>Inicio de sesión</p>
        </div>

        {location.state?.registrado && (
          <div className="auth-msg">
            Cuenta registrada correctamente. Ya puedes iniciar sesión.
          </div>
        )}

        <form className="formulario" onSubmit={handleSubmit}>
          <label htmlFor="login-correo">Correo electrónico</label>
          <input
            id="login-correo"
            type="email"
            placeholder="Ingrese su correo"
            value={correo}
            onChange={(e) => setCorreo(e.target.value)}
            required
          />

          <label htmlFor="login-clave">Contraseña</label>
          <input
            id="login-clave"
            type="password"
            placeholder="Ingrese su contraseña"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            required
          />

          <div className="auth-actions">
            <Link to="/recuperar-contrasena" className="link">
              ¿Olvidó su contraseña?
            </Link>
          </div>

          <button type="submit" className="btn btn-principal btn-completo">
            Ingresar
          </button>
        </form>

        <div className="registro">
          ¿No tiene una cuenta? <Link to="/register">Registrarse</Link>
        </div>

        <Link to="/inicio" className="volver">
          ← Volver al inicio
        </Link>
      </div>
    </div>
  );
}

export default function App() {
  const navigate = useNavigate();
  const [sesionActiva, setSesionActiva] = useState(true);

  const cerrarSesion = () => {
    setSesionActiva(false);
    navigate("/login", { replace: true });
  };

  const iniciarSesion = () => {
    setSesionActiva(true);
    navigate("/dashboard", { replace: true });
  };

  if (!sesionActiva) {
    return (
      <Routes>
        <Route path="/inicio" element={<InicioPublico />} />
        <Route path="/register" element={<Register />} />
        <Route path="/recuperar-contrasena" element={<RecuperarContrasena />} />
        <Route path="*" element={<LoginVista onLogin={iniciarSesion} />} />
      </Routes>
    );
  }

  return (
    <div className="pantalla pantalla-app">
      <header className="app-header">
        <div className="header-marca">
          <div className="header-marca-badge">S</div>
          <div>
            <strong>SIGAP</strong>
            <span>Panel administrativo</span>
          </div>
        </div>

        <div className="header-derecha">
          <div className="usuario-header">
            <span>👤</span>
            <div>
              <strong>Administrador SIGAP</strong>
              <small>Administrador</small>
            </div>
          </div>

          <button
            type="button"
            className="cerrar-sesion"
            onClick={cerrarSesion}
          >
            Cerrar sesión
          </button>
        </div>
      </header>

      <div className="app-layout">
        <aside className="sidebar">
          <div className="menu-titulo">MENÚ PRINCIPAL</div>

          <NavLink
            to="/dashboard"
            className={({ isActive }) =>
              isActive ? "menu-item activo-menu" : "menu-item"
            }
          >
            🏠 Dashboard
          </NavLink>

          {MODULOS_NAV.map((mod) => (
            <NavLink
              key={mod.to}
              to={mod.to}
              className={({ isActive }) =>
                isActive ? "menu-item activo-menu" : "menu-item"
              }
            >
              {mod.label}
            </NavLink>
          ))}
        </aside>

        <main className="contenido-app">
          <Routes>
            <Route path="/" element={<Navigate to="/dashboard" replace />} />
            <Route path="/dashboard" element={<DashboardResumen />} />
            <Route path="/usuarios" element={<Usuarios />} />
            <Route path="/productos" element={<Productos />} />
            <Route path="/pedidos" element={<Pedidos />} />
            <Route path="/ventas" element={<Ventas />} />
            <Route path="/pqrs" element={<PQRS />} />
            <Route path="/register" element={<Register />} />
            <Route path="/recuperar-contrasena" element={<RecuperarContrasena />} />
            <Route path="*" element={<Navigate to="/dashboard" replace />} />
          </Routes>
        </main>
      </div>
    </div>
  );
}