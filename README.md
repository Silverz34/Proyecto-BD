# Base de Datos Corporativa (`empresa_bd`)

Base de datos multisucursal en **PostgreSQL 16** con seguridad aplicada directamente en el motor mediante **RBAC** (permisos granulares por tabla/columna) y **Row-Level Security (`RLS`)** para aislamiento por sucursal y área.

---

## 1. Estructura del Proyecto

```text
Proyecto-BD/
├── sql/
│   ├── 1-init.sql          # Tipos ENUM, tablas principales y llaves foráneas
│   ├── 2-contrainsts.sql   # Reglas de integridad (CHECK) y unicidad compuesta
│   ├── 3-trigger.sql       # Validación de roles/jerarquía, precios y cierre de ventas
│   ├── 4-views.sql         # Vistas de negocio con security_invoker = true
│   ├── 5-populate.sql      # Datos iniciales equilibrados (Norte/Sur) con hashes Argon2id
│   ├── 6-roles.sql         # Roles de negocio (NOLOGIN), api_user y matriz GRANT
│   ├── 7-rls.sql           # Funciones de contexto y políticas de aislamiento RLS
│   ├── 8-api-password.sh   # Asigna la contraseña de api_user desde variables de entorno
│   └── 9-auth.sql          # Función SECURITY DEFINER para validación de login
├── .env                    # Variables locales (no versionado)
├── .env.example            # Plantilla de configuración de entorno
└── docker-compose.yml      # Orquestación del contenedor PostgreSQL 16
```

---

## 2. Diagrama Entidad-Relación (ERD)
![Diagrama Entidad-Relación de la Base de Datos](./docs/diagrama-er.jpeg)

---

## 3. Catálogo de Vistas y Funciones para la API

Todas las vistas operan con `security_invoker = true`, respetando automáticamente las políticas RLS del rol activo en la transacción.

| Objeto SQL | Tipo | Roles con Acceso | Propósito y Uso en Backend |
| :--- | :--- | :--- | :--- |
| `obtener_credenciales_login(correo)` | Función (`SECURITY DEFINER`) | `api_user` | Retorna `id`, `nombre`, `contrasena` (Argon2id), `estado` y `rol_pg` para validar el login. |
| `v_usuario_detalle` | Vista | `rol_empleado`, `rol_rrhh`, `rol_gerente` | Directorio de personal con rol, sucursal y área (oculta `contrasena` y `salario`). |
| `v_cliente` | Vista | `rol_ventas`, `rol_gerente` | Listado de usuarios con rol `CLIENTE` (`id`, `nombre`, `correo`, `telefono`, `estado`). |
| `v_sucursal` | Vista | `rol_empleado`, `rol_rrhh`, `rol_gerente`, `rol_contaduria` | Catálogo de sucursales y áreas asignadas. |
| `v_venta_resumen` | Vista | `rol_ventas`, `rol_gerente` | Cabecera de ventas con `id`, `id_cliente`, `cliente`, `sucursal`, `estado` y `total` calculado. |
| `v_detalle_venta` | Vista | `rol_ventas`, `rol_gerente` | Renglones de cada venta con nombre de servicio/paquete, cantidad, precio y subtotal. |
| `v_paquete_detalle` | Vista | `rol_empleado`, `rol_ventas`, `rol_gerente` | Paquetes promocionales junto con el listado de servicios que contienen. |
| `v_movimiento_interno` | Vista | `rol_contaduria`, `rol_gerente` | Historial financiero interno con tipo (`COMPRA`/`VENTA`), área, sucursal y costo. |

---

## 4. Reglas de Negocio y Códigos de Error

El motor valida la integridad de datos mediante `CHECK` constraints (`2-contrainsts.sql`) y triggers (`3-trigger.sql`) antes de confirmar cualquier escritura:

| Regla Validada | Mecanismo | Código PostgreSQL | Manejo Sugerido en API |
| :--- | :--- | :--- | :--- |
| **Jerarquía de usuario:** `CEO` y `CLIENTE` no llevan sucursal/área; `GERENTE` lleva solo `id_sucursal`; personal operativo lleva solo `id_area`. | `CHECK` (`usuario_forma_chk`) y Trigger | `23514` (`check_violation`) | `400 Bad Request` — Datos de asignación organizacional inválidos. |
| **Renglón exclusivo (XOR):** Cada detalle de venta debe apuntar a `id_servicio` o `id_paquete`, nunca ambos ni ninguno. | `CHECK` (`detalle_item_xor`) | `23514` (`check_violation`) | `400 Bad Request` — Seleccione un servicio o un paquete por renglón. |
| **Cliente válido en venta:** `venta.id_cliente` debe pertenecer obligatoriamente a un usuario con rol `CLIENTE`. | Trigger `validar_venta` | `23514` (`check_violation`) | `400 Bad Request` — El usuario seleccionado no es un cliente. |
| **Cierre de venta con renglones:** No se permite cambiar `venta.estado` a `'REALIZADO'` si no tiene registros en `detalles_venta`. | Trigger `validar_venta` | `23514` (`check_violation`) | `400 Bad Request` — Agregue al menos un concepto antes de cerrar la venta. |
| **Sin contraseña en clientes:** Los usuarios con rol `CLIENTE` no pueden tener credenciales asignadas. | Trigger `validar_usuario_rol` | `23514` (`check_violation`) | `400 Bad Request` — Los clientes no tienen acceso al sistema. |
| **Aislamiento por sucursal / permisos:** Intentar consultar columnas restringidas (`salario`) o modificar filas fuera de su sucursal. | `GRANT` y Políticas `RLS` | `42501` (`insufficient_privilege`) / `0 rows` | `403 Forbidden` / `404 Not Found`. |

---

## 5. Matriz de Roles y Seguridad (`RBAC` + `RLS`)

* **Control de Credenciales:** Únicamente `rol_rrhh` (dentro de su sucursal) y `rol_ceo` tienen permiso para asignar o renovar contraseñas de empleados.

| Rol PostgreSQL | Alcance RLS | Capacidades Principales |
| :--- | :--- | :--- |
| **`rol_empleado`** | Propio usuario / su área | Lectura de compañeros (sin salarios). Supervisores cambian `estado` de su área. |
| **`rol_rrhh`** | Su sucursal | Gestión completa de personal operativo de su sucursal (incluye `salario` y `contrasena`). |
| **`rol_ventas`** | Clientes / su sucursal | Alta y edición de clientes; crear ventas (`PENDIENTE`), editar detalles y borrar ventas no realizadas. |
| **`rol_contaduria`** | Su sucursal | Registro, edición y eliminación de movimientos internos (`COMPRA` / `VENTA`) de su sucursal. |
| **`rol_gerente`** | Su sucursal | Supervisión de personal (sin salarios), cambio de estado y borrado de ventas no realizadas. |
| **`rol_ceo`** | Global | Acceso total de lectura y escritura en toda la empresa. |

---

## 6. Despliegue e Integración con Backend

### Levantar la base de datos
```bash
cp .env.example .env
docker compose up -d
# Para reiniciar desde cero y reejecutar sql/: docker compose down -v && docker compose up -d
```

### Flujo de conexión desde la API (`api_user`)
1. **Login (`POST /login`):** El backend consulta el hash mediante `SELECT * FROM obtener_credenciales_login($1);` y valida la contraseña con **Argon2id**. *(Contraseña de prueba en `5-populate.sql`: `Password123!`)*.
2. **Peticiones autenticadas:** Cada consulta debe envolverse en una transacción aislada usando **`SET LOCAL`**:

```sql
BEGIN;
SET LOCAL ROLE rol_ventas;
SET LOCAL app.user_id = 'c0000000-0000-0000-0000-000000000009';

SELECT * FROM v_venta_resumen;
COMMIT; -- Limpia el contexto y devuelve la conexión limpia al pool
```
