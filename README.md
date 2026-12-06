# Base de Datos Corporativa Multisucursal
 
Base de datos en **PostgreSQL 16** (compatible con Supabase) para una empresa con sucursales, áreas, personal, clientes, ventas de servicios/paquetes y movimientos financieros internos.
 
La seguridad vive en el motor, en dos capas:
 
- **RBAC con permisos por columna (`GRANT`):** qué columnas puede leer o escribir cada rol.
- **Row-Level Security (`RLS`):** qué filas ve cada usuario, según su sucursal y su área.
 
---
 
## 1. Estructura del proyecto
 
```text
Proyecto-BD/
├── supabase/migrations/            # Se ejecutan en orden alfabético
│   ├── 20261202000001_init.sql         # Tablas, llaves y CHECK de forma del usuario
│   ├── 20261202000002_contrainsts.sql  # Índices y unicidad parcial (1 gerente/sucursal, 1 supervisor/área)
│   ├── 20261202000003_trigger.sql      # Auditoría de fechas, precio de venta y validación de ventas
│   ├── 20261202000004_views.sql        # Vistas de negocio con security_invoker = true
│   ├── 20261202000005_roles.sql        # Roles NOLOGIN, api_user, rol_auth y matriz GRANT
│   ├── 20261202000006_rls.sql          # Funciones de contexto y políticas RLS
│   └── 20261202000008_populate.sql     # Datos de prueba (Norte / Sur / Centro)
├── 7-api-password.sh               # Asigna la contraseña de api_user (ver sección 8)
├── docker-compose.yml              # Contenedor PostgreSQL 16
├── .env.example                    # Plantilla de variables de entorno
└── docs/diagrama-er.jpeg           # Diagrama entidad-relación
```
 
---
 
## 2. Diagrama Entidad-Relación
 
![Diagrama Entidad-Relación](./docs/diagrama-er.jpeg)
 
---
 
## 3. Modelo de negocio
 
### Estructura de la empresa
 
- Una **sucursal** tiene varias **áreas**. El nombre de un área es único dentro de su sucursal.
- Cada área tiene un **tipo** (`RRHH`, `VENTAS`, `CONTADURIA` u `OTRO`) que define a qué función pertenece su personal.
- Una sucursal tiene **un solo gerente** y un área tiene **un solo supervisor**. Ambas reglas las garantizan índices únicos parciales (`uq_gerente_sucursal` y `uq_supervisor_area`).
 
### Quién es quién (tabla `usuario`)
 
Todos los usuarios viven en una sola tabla. Tres restricciones `CHECK` fijan qué campos lleva cada tipo de usuario:
 
| Rol (`rol.nombre`, id) | `id_sucursal` | `id_area` | `supervisor` | Contraseña |
| --- | --- | --- | --- | --- |
| `GERENTE` (1) | **sí** | NULL | NULL | Obligatoria |
| `SUPERVISOR` (2) | NULL (se deduce del área) | **sí** | `TRUE` | Obligatoria |
| `CEO` (3) | NULL | NULL | NULL | Obligatoria |
| `EMPLEADO` (4) | NULL (se deduce del área) | **sí** | `FALSE` | Obligatoria |
| `CLIENTE` (5) | NULL | NULL | NULL | Opcional (los clientes de prueba no la llevan) |
 
> Los ids del `1` al `5` están fijos en los `CHECK` de `usuario` (`chk_usuario_rol_jerarquia`, `chk_usuario_supervisor_rol` y `chk_usuario_password_personal`). **No se deben cambiar.** Si se agregan roles nuevos, deben usar ids posteriores al `5`.
 
### El supervisor
 
El supervisor no es una tabla aparte: es un usuario con rol `SUPERVISOR` y `supervisor = TRUE` dentro de un área. Su alcance es **su área**:
 
- Ve a todos los usuarios de su área.
- Cambia el `estado` (`ACTIVO`, `BAJA`, `PAUSADO`) de su equipo, nunca el suyo.
- No puede modificar ninguna otra columna: el `GRANT` solo le permite `estado`.
- Un supervisor lidera **una** sola área.
 
### Estado del usuario
 
`usuario_actual()` solo reconoce usuarios con estado `ACTIVO`. Un usuario en `BAJA` o `PAUSADO` pierde de inmediato el acceso a todas las filas, aunque su sesión siga abierta.
 
### Ventas
 
- Una venta pertenece a una sucursal y a un cliente, y pasa por `PENDIENTE`, `REALIZADO` o `CANCELADO`.
- Cada renglón (`detalles_venta`) apunta a un **servicio** o a un **paquete**, nunca a ambos. El precio se copia del catálogo al momento de insertar.
- Un **paquete** agrupa servicios mediante `contenido_paquete`.
- Una venta `REALIZADO` ya no se edita ni se borra desde ventas.
 
### Movimientos internos
 
Cada área registra movimientos (`COMPRA` o `VENTA`) tomados de `movimiento_catalogo`, con `costo` y `motivo`.
 
---
 
## 4. Reglas de negocio y errores esperados
 
| Regla | Mecanismo | Código PostgreSQL |
| --- | --- | --- |
| Forma del usuario según su rol (sucursal / área / supervisor) | `CHECK chk_usuario_rol_jerarquia` en `usuario` | `23514` |
| `SUPERVISOR` ⇔ `supervisor = TRUE`; `EMPLEADO` ⇔ `FALSE` | `CHECK chk_usuario_supervisor_rol` en `usuario` | `23514` |
| El personal siempre tiene contraseña | `CHECK chk_usuario_password_personal` en `usuario` | `23514` |
| Un solo gerente por sucursal / un solo supervisor por área / correo único | Índices únicos (`uq_gerente_sucursal`, `uq_supervisor_area`, `UNIQUE`) | `23505` |
| Un renglón lleva servicio **o** paquete | `CHECK` en `detalles_venta` | `23514` |
| `venta.id_cliente` debe ser un `CLIENTE` | Trigger `validar_venta` (`trg_venta_validar`) | `23514` |
| No cerrar (`REALIZADO`) una venta sin renglones | Trigger `validar_venta` (`trg_venta_validar`) | `23514` |
| El precio del renglón sale del catálogo | Trigger `fijar_precio_detalle` (`trg_detalle_precio`) | — |
| `modified_at` se actualiza solo | Triggers `trg_*_modified` (`set_modified_at`) | — |
| No borrar un cliente que ya tiene ventas | FK `venta.id_cliente` | `23503` |
| Columna o tabla sin permiso | `GRANT` | `42501` |
| Fila fuera de la sucursal / área del usuario | `RLS` | `42501` al escribir; 0 filas al leer o actualizar |
 
---
 
## 5. Roles y permisos
 
### Roles de PostgreSQL
 
Todos son `NOLOGIN`. `rol_empleado` es la base y el resto de los roles de negocio heredan de él; `rol_auth` es independiente. La API se conecta como `api_user` (`LOGIN`, `NOINHERIT`, `NOBYPASSRLS`, sin permisos propios) y cambia de rol con `SET LOCAL ROLE`.
 
| Rol PostgreSQL | Alcance | Qué puede hacer |
| --- | --- | --- |
| `rol_auth` | Solo autenticación | Lee `correo`, `contrasena`, `estado`, `id_rol` e `id_area` para el login, lee `rol` y `area(id, tipo)`, y cambia **solo su propia** contraseña. |
| `rol_empleado` | Él mismo y su sucursal | Ve su sucursal, sus áreas y a sí mismo (sin salarios). Base de todos los demás roles. |
| `rol_supervisor` | Su área | Hereda `rol_empleado`. Ve a su equipo y cambia su `estado`. |
| `rol_rrhh` | Su sucursal | Alta, edición y baja de personal (`EMPLEADO` / `SUPERVISOR`). Ve salarios. Asigna la contraseña inicial al dar de alta. |
| `rol_ventas` | Su sucursal y los clientes | Alta, edición y baja de clientes. Crea ventas y renglones. Edita ventas `PENDIENTE` y borra las que no estén `REALIZADO`. |
| `rol_contaduria` | Su sucursal | Registra, edita (`costo`, `motivo`) y elimina movimientos internos. |
| `rol_gerente` | Su sucursal | Consulta ventas, movimientos y estructura. Cambia el estado de ventas y borra las no realizadas. |
| `rol_ceo` | Global | Lectura, escritura y borrado en todas las tablas. |
 
### Quién usa qué rol
 
La tabla `rol` separa el nivel jerárquico (`GERENTE`, `SUPERVISOR`, `CEO`, `EMPLEADO`, `CLIENTE`), mientras que `area.tipo` define el departamento funcional (`RRHH`, `VENTAS`, `CONTADURIA`, `OTRO`). La API evalúa `area.tipo` únicamente cuando `rol.nombre = 'EMPLEADO'`; para `SUPERVISOR`, `GERENTE` y `CEO` asigna su rol directamente:
 
| Usuario | Datos que lee `rol_auth` | Rol PostgreSQL asignado |
| --- | --- | --- |
| CEO | `rol.nombre = 'CEO'` | `rol_ceo` |
| Gerente | `rol.nombre = 'GERENTE'` | `rol_gerente` |
| Supervisor (cualquier área) | `rol.nombre = 'SUPERVISOR'` | `rol_supervisor` |
| Empleado en área `RRHH` | `rol.nombre = 'EMPLEADO'` + `area.tipo = 'RRHH'` | `rol_rrhh` |
| Empleado en área `VENTAS` | `rol.nombre = 'EMPLEADO'` + `area.tipo = 'VENTAS'` | `rol_ventas` |
| Empleado en área `CONTADURIA` | `rol.nombre = 'EMPLEADO'` + `area.tipo = 'CONTADURIA'` | `rol_contaduria` |
| Empleado de otra área | `rol.nombre = 'EMPLEADO'` + `area.tipo = 'OTRO'` | `rol_empleado` |
 
Los clientes no inician sesión en la base de datos.
 
---
 
## 6. Vistas para la API
 
Todas usan `security_invoker = true`, así que respetan las políticas RLS y los permisos `GRANT` del rol activo.
 
| Vista | Roles con acceso | Qué devuelve |
| --- | --- | --- |
| `v_usuario_detalle` | `rol_rrhh` | Personal con rol, sucursal, área y salario (excluye clientes). |
| `v_empleados_area` | `rol_empleado` y derivados | Personal por área, con su sucursal. |
| `v_area` | `rol_empleado` y derivados | Áreas con su sucursal, el supervisor y el número de empleados. |
| `v_sucursal` | `rol_rrhh`, `rol_gerente` | Sucursales con su ubicación, gerente asignado y total de áreas. |
| `v_cliente` | `rol_ventas` | Clientes (`id`, `nombre`, `correo`, `telefono`, `estado`). |
| `v_venta_resumen` | `rol_ventas`, `rol_gerente` | Ventas con cliente, sucursal, estado y total; incluye `id_cliente` e `id_sucursal` para filtrar. |
| `v_detalle_venta` | `rol_ventas`, `rol_gerente` | Renglones de una venta con concepto, descripción, tipo, cantidad, precio y subtotal. |
| `v_paquete_servicio` | `rol_ventas`, `rol_gerente` | Paquetes con su descripción, precio y cantidad de servicios que contienen. |
| `v_contenido_paquete` | `rol_ventas`, `rol_gerente` | Servicios que integran cada paquete. |
| `v_movimiento_detalle` | `rol_contaduria`, `rol_gerente` | Movimientos con la sucursal (su `id`), área, tipo, costo y motivo. |
| `v_movimientos_area` | `rol_contaduria`, `rol_gerente` | Gastos (`COMPRA`) e ingresos (`VENTA`) agrupados por área y sucursal. |
 
`rol_ceo` tiene acceso a todas las vistas.
 
---
 
## 7. Flujo de conexión desde la API
 
La API se conecta como `api_user`. Cada petición se envuelve en una transacción para que el rol y el usuario se limpien al terminar.
 
**1. Login** — con `rol_auth`:
 
```sql
BEGIN;
SET LOCAL ROLE rol_auth;
SELECT u.id, u.contrasena, u.estado, r.nombre AS rol, a.tipo AS tipo_area
FROM usuario u
JOIN rol r ON r.id = u.id_rol
LEFT JOIN area a ON a.id = u.id_area
WHERE u.correo = $1;
COMMIT;
```
 
La API valida el hash con **Argon2id** y decide el rol PostgreSQL de la sesión.
 
**2. Peticiones autenticadas** — con el rol de negocio:
 
```sql
BEGIN;
SET LOCAL ROLE rol_ventas;
SELECT set_config('app.user_id', $1, true);  -- acepta parámetros, a diferencia de SET LOCAL
 
SELECT * FROM v_venta_resumen;
COMMIT;
```
 
**3. Cambio de contraseña** — con `rol_auth` y `app.user_id` fijado. Solo se puede actualizar la fila del propio usuario:
 
```sql
BEGIN;
SET LOCAL ROLE rol_auth;
SELECT set_config('app.user_id', $1, true);
UPDATE usuario SET contrasena = $2 WHERE id = $1;
COMMIT;
```
 
---
 
## 8. Despliegue
 
### Local con Docker
 
```bash
cp .env.example .env      # completar POSTGRES_USER, POSTGRES_PASSWORD, POSTGRES_DB y API_DB_PASSWORD
docker compose up -d
# Reiniciar desde cero y volver a ejecutar las migraciones:
docker compose down -v && docker compose up -d
```
 
Solo se monta `supabase/migrations` en `docker-entrypoint-initdb.d`, y esos archivos únicamente se ejecutan cuando el volumen está vacío.
 
`api_user` se crea **sin contraseña** y `7-api-password.sh` **no se ejecuta automáticamente**. Asígnala a mano después de levantar el contenedor:
 
```bash
docker compose exec postgres psql -U <POSTGRES_USER> -d <POSTGRES_DB> \
  -c "ALTER ROLE api_user PASSWORD 'tu_contraseña';"
```
 
### Supabase
 
Ejecuta los archivos de `supabase/migrations/` en orden. Después asigna la contraseña de `api_user` desde el SQL Editor con el mismo `ALTER ROLE`. El archivo de roles revoca el acceso por defecto de `anon` y `authenticated` sobre las tablas.
 
---
 
## 9. Datos de prueba
 
El archivo `20261202000008_populate.sql` crea **3 sucursales** (`Sucursal Norte`, `Sucursal Sur` y `Sucursal Centro`), **11 áreas**, **31 usuarios** (`1 CEO`, `3 Gerentes`, `11 Supervisores`, `11 Empleados`, `5 Clientes`), servicios, paquetes, movimientos internos y ventas. Ningún registro lleva un UUID escrito a mano: los genera `gen_random_uuid()`. Entre las cuentas principales se encuentran:
 
| Correo | Rol | Área o sucursal |
| --- | --- | --- |
| `ceo@empresa.com` | `CEO` | Global |
| `gerente.norte@empresa.com` | `GERENTE` | Sucursal Norte |
| `gerente.sur@empresa.com` | `GERENTE` | Sucursal Sur |
| `gerente.centro@empresa.com` | `GERENTE` | Sucursal Centro |
| `sup.atencion.norte@empresa.com` | `SUPERVISOR` | Atención a Clientes — Norte (`VENTAS`) |
| `emp.atencion.norte@empresa.com` | `EMPLEADO` | Atención a Clientes — Norte (`VENTAS`) |
| `sup.rrhh.norte@empresa.com` | `SUPERVISOR` | Recursos Humanos — Norte (`RRHH`) |
| `emp.rrhh.norte@empresa.com` | `EMPLEADO` | Recursos Humanos — Norte (`RRHH`) |
| `sup.contaduria.norte@empresa.com` | `SUPERVISOR` | Contaduría — Norte (`CONTADURIA`) |
| `emp.contaduria.norte@empresa.com` | `EMPLEADO` | Contaduría — Norte (`CONTADURIA`) |
| `pedro.cliente@gmail.com`, `laura.c@hotmail.com` | `CLIENTE` | — |
 
El correo del personal sigue el patrón `sup.<área>.<sucursal>@empresa.com` y `emp.<área>.<sucursal>@empresa.com`.
 
La contraseña de prueba para todo el personal es **`Password123!`** (almacenada con hash Argon2id; los clientes no llevan contraseña). Cámbiala antes de cualquier despliegue real.
