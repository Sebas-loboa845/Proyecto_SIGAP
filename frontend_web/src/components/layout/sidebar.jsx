import { NavLink } from 'react-router-dom'
import { useAuth } from '../../context/AuthContext'

function Sidebar() {
  const { user } = useAuth()

  const menuItems = [
    { name: 'Dashboard', path: '/dashboard', icon: '🏠' },
    { name: 'Productos', path: '/productos', icon: '📦' },
    { name: 'Pedidos', path: '/pedidos', icon: '🚚' },
    { name: 'Inventario', path: '/inventario', icon: '📋' },
    { name: 'Proveedores', path: '/proveedores', icon: '🏭' },
  ]

  if (user?.role === 'admin') {
    menuItems.push({
      name: 'Usuarios',
      path: '/usuarios',
      icon: '👥',
    })
  }

  return (
    <aside className="sidebar">
      <div className="sidebar-brand">
        <div className="brand-icon">S</div>
        <h2>SIGAP</h2>
      </div>

      <nav className="sidebar-nav">
        <span className="menu-label">MENÚ PRINCIPAL</span>

        {menuItems.map((item) => (
          <NavLink
            key={item.path}
            to={item.path}
            className={({ isActive }) =>
              isActive ? 'nav-link active' : 'nav-link'
            }
          >
            <span className="nav-icon">{item.icon}</span>
            <span>{item.name}</span>
          </NavLink>
        ))}
      </nav>

      <div className="sidebar-footer">
        <span>Panel de administración</span>
        <small>SIGAP · Versión inicial</small>
      </div>
    </aside>
  )
}

export default Sidebar