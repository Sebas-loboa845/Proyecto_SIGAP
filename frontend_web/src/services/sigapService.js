// src/services/sigapService.js
const API_URL = "http://localhost:3001";

async function request(endpoint, options = {}) {
  const res = await fetch(`${API_URL}${endpoint}`, {
    headers: { "Content-Type": "application/json" },
    ...options,
  });
  if (!res.ok) {
    throw new Error(`Error HTTP ${res.status} en ${endpoint}`);
  }
  return res.json();
}

function createCrudService(resource) {
  return {
    getAll: () => request(`/${resource}`),
    create: (data) =>
      request(`/${resource}`, {
        method: "POST",
        body: JSON.stringify(data),
      }),
    update: (id, data) =>
      request(`/${resource}/${id}`, {
        method: "PATCH",
        body: JSON.stringify(data),
      }),
    remove: (id) =>
      request(`/${resource}/${id}`, {
        method: "DELETE",
      }),
  };
}

export const productosService = createCrudService("productos");
export const pedidosService = createCrudService("pedidos");
export const ventasService = createCrudService("ventas");
export const pqrsService = createCrudService("pqrs");
export const usuariosService = createCrudService("usuarios");