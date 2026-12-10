function Header() {
  return (
    <header className="main-header">
      <div>
        <h1>Sistema de Gestión</h1>
        <p>Administración y control de procesos</p>
      </div>

      <div className="header-user">
        <div className="user-avatar">A</div>
        <div className="user-info">
          <strong>Administrador</strong>
          <small>Administrador del sistema</small>
        </div>
      </div>
    </header>
  )
}

export default Header