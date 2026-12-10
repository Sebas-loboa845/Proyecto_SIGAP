
import './App.css'

const modules = [
  {
    icon: '📦',
    title: 'Productos',
    description: 'Administración y catálogo de productos.',
    link: '#productos',
  },
  {
    icon: '🚚',
    title: 'Pedidos',
    description: 'Registro y seguimiento de pedidos.',
    link: '#pedidos',
  },
  {
    icon: '📊',
    title: 'Inventario',
    description: 'Control de existencias y movimientos.',
    link: '#inventario',
  },
  {
    icon: '👥',
    title: 'Usuarios',
    description: 'Administración de usuarios del sistema.',
    link: '#usuarios',
  },
]

function App() {
  return (
    <div className="sigap">
      <aside className="sidebar">
        <div className="brand">
          <span className="brand-icon">S</span>
          <h1>SIGAP</h1>
        </div>

        <p className="menu-label">MENÚ PRINCIPAL</p>

        <nav className="menu">
          <a className="menu-link active" href="#dashboard">
            <span>⌂</span> Dashboard
          </a>

          <a className="menu-link" href="#productos">
            <span>📦</span> Productos
          </a>

          <a className="menu-link" href="#pedidos">
            <span>🚚</span> Pedidos
          </a>

          <a className="menu-link" href="#inventario">
            <span>📊</span> Inventario
          </a>

          <a className="menu-link" href="#usuarios">
            <span>👥</span> Usuarios
          </a>
        </nav>

        <div className="sidebar-footer">
          <span className="user-avatar">A</span>
          <div>
            <strong>Administrador</strong>
            <small>Panel de gestión</small>
          </div>
        </div>
      </aside>

      <main className="main-content" id="dashboard">
        <header className="topbar">
          <div>
            <span className="breadcrumb">SIGAP / Dashboard</span>
            <h2>Panel principal</h2>
          </div>

          <div className="topbar-user">
            <span>Administrador</span>
            <span className="user-avatar">A</span>
          </div>
        </header>

        <section className="welcome">
          <div>
            <span className="welcome-tag">SISTEMA DE GESTIÓN</span>
            <h2>¡Bienvenido a SIGAP!</h2>
            <p>
              Gestiona los productos, pedidos e inventario
              desde un solo lugar.
            </p>
          </div>
          <span className="welcome-icon">🌿</span>
        </section>

        <section className="section">
          <div className="section-heading">
            <div>
              <h2>Resumen general</h2>
              <p>Indicadores principales del sistema.</p>
            </div>
          </div>

          <div className="stats-grid">
            <article className="stat-card">
              <span className="stat-icon">📦</span>
              <div>
                <p>Productos registrados</p>
                <strong>--</strong>
                <small>Datos pendientes de conexión</small>
              </div>
            </article>

            <article className="stat-card">
              <span className="stat-icon">🚚</span>
              <div>
                <p>Pedidos registrados</p>
                <strong>--</strong>
                <small>Datos pendientes de conexión</small>
              </div>
            </article>

            <article className="stat-card">
              <span className="stat-icon">📊</span>
              <div>
                <p>Existencias</p>
                <strong>--</strong>
                <small>Datos pendientes de conexión</small>
              </div>
            </article>
          </div>
        </section>

        <section className="section">
          <div className="section-heading">
            <div>
              <h2>Módulos del sistema</h2>
              <p>Selecciona el módulo que deseas administrar.</p>
            </div>
          </div>

          <div className="modules-grid">
            {modules.map((module) => (
              <a
                className="module-card"
                href={module.link}
                key={module.title}
                id={module.title.toLowerCase()}
              >
                <span className="module-icon">{module.icon}</span>
                <h3>{module.title}</h3>
                <p>{module.description}</p>
                <span className="module-action">
                  Acceder →
                </span>
              </a>
            ))}
          </div>
        </section>

        <footer className="footer">
          SIGAP · Sistema de Información y Gestión
        </footer>
      </main>
    </div>
  )
}

export default App
