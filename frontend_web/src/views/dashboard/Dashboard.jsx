function Dashboard() {
  const statistics = [
    {
      title: 'Productos registrados',
      value: '0',
      icon: '📦',
      description: 'Productos en el catálogo',
    },
    {
      title: 'Pedidos registrados',
      value: '0',
      icon: '🚚',
      description: 'Pedidos en el sistema',
    },
    {
      title: 'Productos disponibles',
      value: '0',
      icon: '📋',
      description: 'Productos disponibles',
    },
    {
      title: 'Proveedores',
      value: '0',
      icon: '🏭',
      description: 'Proveedores registrados',
    },
  ]

  return (
    <section className="dashboard">
      <div className="page-heading">
        <div>
          <h2>Dashboard</h2>
          <p>Resumen general del sistema SIGAP.</p>
        </div>
      </div>

      <div className="statistics-grid">
        {statistics.map((item) => (
          <article className="stat-card" key={item.title}>
            <div className="stat-card-top">
              <span>{item.title}</span>
              <span className="stat-icon">{item.icon}</span>
            </div>

            <strong className="stat-value">{item.value}</strong>
            <small>{item.description}</small>
          </article>
        ))}
      </div>

      <section className="welcome-card">
        <h3>Bienvenido a SIGAP</h3>
        <p>
          Desde este panel podrás administrar los productos, pedidos,
          inventario y demás procesos del sistema.
        </p>
      </section>
    </section>
  )
}

export default Dashboard