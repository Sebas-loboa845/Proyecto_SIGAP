
import { useAuth } from '../../context/AuthContext'

function Header() {
  const { user, logout } = useAuth()

  return (
    <header className="main-header">
      <div>
        <h1>Sistema de Gestión</h1>
        <p>Administración y control de procesos</p>
      </div>

      <div className="header-user">
        <div className="user-avatar">
          {user?.name?.charAt(0).toUpperCase()}
        </div>

        <div className="user-info">
          <strong>{user?.name}</strong>
          <small>
            {user?.role === 'admin' ? 'Administrador' : 'Empleado'}
          </small>
        </div>

        <button className="logout-button" onClick={logout}>
          Cerrar sesión
        </button>
      </div>
    </header>
  )
}

export default Header