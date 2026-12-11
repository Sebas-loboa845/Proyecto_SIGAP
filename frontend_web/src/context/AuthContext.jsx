
import { createContext, useContext, useState } from 'react'

const AuthContext = createContext(null)

// Usuarios temporales para probar el frontend.
// Estos datos serán reemplazados cuando conectemos la API.
const demoUsers = [
  {
    id: 1,
    name: 'Administrador SIGAP',
    email: 'admin@sigap.com',
    password: 'Admin123',
    role: 'admin',
  },
  {
    id: 2,
    name: 'Empleado SIGAP',
    email: 'empleado@sigap.com',
    password: 'Empleado123',
    role: 'empleado',
  },
]

export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => {
    try {
      return JSON.parse(localStorage.getItem('sigap_user')) || null
    } catch {
      return null
    }
  })

  function login(email, password) {
    const foundUser = demoUsers.find(
      (item) =>
        item.email === email &&
        item.password === password
    )

    if (!foundUser) {
      return {
        success: false,
        message: 'Correo o contraseña incorrectos.',
      }
    }

    const sessionUser = {
      id: foundUser.id,
      name: foundUser.name,
      email: foundUser.email,
      role: foundUser.role,
    }

    localStorage.setItem('sigap_user', JSON.stringify(sessionUser))
    setUser(sessionUser)

    return { success: true }
  }

  function logout() {
    localStorage.removeItem('sigap_user')
    setUser(null)
  }

  return (
    <AuthContext.Provider value={{ user, login, logout }}>
      {children}
    </AuthContext.Provider>
  )
}

export function useAuth() {
  return useContext(AuthContext)
}