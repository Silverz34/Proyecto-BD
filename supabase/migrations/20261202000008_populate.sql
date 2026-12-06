-- =============================================================
-- POPULATE
-- Ningún registro lleva UUID escrito a mano: las tablas los generan con
-- DEFAULT gen_random_uuid(). Las relaciones se resuelven por nombre/correo.
-- Los únicos ids fijos son los de `rol`, porque los CHECK de `usuario`
-- dependen de ellos (3 = SUPERVISOR, 5 = EMPLEADO, 6 = CLIENTE...).
-- Contraseña de prueba de todo el personal: Password123!  (Argon2id)
-- =============================================================

-- 1. Roles. No cambiar los ids 2 a 6. El id 1 queda libre (ya no existe ADMINISTRADOR).
INSERT INTO rol (id, nombre) VALUES
  (1, 'GERENTE'),
  (2, 'SUPERVISOR'),
  (3, 'CEO'),
  (4, 'EMPLEADO'),
  (5, 'CLIENTE');

SELECT setval(pg_get_serial_sequence('rol', 'id'), max(id)) FROM rol;

-- 2. Sucursales (Norte es la principal y la que tiene más áreas)
INSERT INTO sucursal (nombre, ubicacion) VALUES
  ('Sucursal Norte', 'CDMX Norte'),
  ('Sucursal Sur', 'CDMX Sur'),
  ('Sucursal Centro', 'CDMX Centro');

-- 3. Áreas
INSERT INTO area (id_sucursal, nombre, tipo)
SELECT s.id, v.nombre, v.tipo
FROM (VALUES
  ('Sucursal Norte', 'Atención a Clientes', 'VENTAS'),
  ('Sucursal Norte', 'Ventas Corporativas', 'VENTAS'),
  ('Sucursal Norte', 'Contaduría', 'CONTADURIA'),
  ('Sucursal Norte', 'Recursos Humanos', 'RRHH'),
  ('Sucursal Norte', 'Soporte Técnico', 'OTRO'),
  ('Sucursal Norte', 'Sistemas', 'OTRO'),
  ('Sucursal Sur', 'Atención a Clientes', 'VENTAS'),
  ('Sucursal Sur', 'Contaduría', 'CONTADURIA'),
  ('Sucursal Sur', 'Recursos Humanos', 'RRHH'),
  ('Sucursal Centro', 'Atención a Clientes', 'VENTAS'),
  ('Sucursal Centro', 'Recursos Humanos', 'RRHH')
) AS v(sucursal, nombre, tipo)
JOIN sucursal s ON s.nombre = v.sucursal;

-- 4. Usuarios
--    GERENTE  -> lleva id_sucursal, sin área ni bandera supervisor
--    SUPERVISOR / EMPLEADO -> llevan id_area (la sucursal se deduce del área) y supervisor TRUE / FALSE
--    CEO / CLIENTE -> sin sucursal ni área. Los clientes no llevan contraseña ni salario.
WITH pw AS (
  SELECT '$argon2id$v=19$m=19456,t=2,p=1$fz0QWvgXsouPuBZKv/4EtA$NJU3WEx5iEoEhgKSj1fLenq2SInH3r3LXROC5NNRvUg'::varchar AS hash
)
INSERT INTO usuario (id_rol, nombre, correo, telefono, contrasena, salario, estado, id_sucursal, id_area, supervisor)
SELECT r.id, v.nombre, v.correo, v.telefono,
       CASE WHEN v.rol = 'CLIENTE' THEN NULL ELSE pw.hash END,
       v.salario, 'ACTIVO',
       CASE WHEN v.area IS NULL THEN s.id END,
       a.id, v.supervisor
FROM pw,
(VALUES
  ('CEO', 'Carlos Slim', 'ceo@empresa.com', '9610000001', 90000, NULL, NULL, NULL),
  ('GERENTE', 'Luis Gerente Norte', 'gerente.norte@empresa.com', '9610000002', 45000, 'Sucursal Norte', NULL, NULL),
  ('GERENTE', 'Marta Gerente Sur', 'gerente.sur@empresa.com', '9610000003', 45000, 'Sucursal Sur', NULL, NULL),
  ('GERENTE', 'Óscar Gerente Centro', 'gerente.centro@empresa.com', '9610000004', 45000, 'Sucursal Centro', NULL, NULL),
  ('SUPERVISOR', 'María Hernández', 'sup.atencion.norte@empresa.com', '9610000005', 28000, 'Sucursal Norte', 'Atención a Clientes', TRUE),
  ('EMPLEADO', 'Juan Pérez', 'emp.atencion.norte@empresa.com', '9610000006', 17000, 'Sucursal Norte', 'Atención a Clientes', FALSE),
  ('SUPERVISOR', 'Roberto Díaz', 'sup.corporativas.norte@empresa.com', '9610000007', 28000, 'Sucursal Norte', 'Ventas Corporativas', TRUE),
  ('EMPLEADO', 'Daniela Torres', 'emp.corporativas.norte@empresa.com', '9610000008', 17000, 'Sucursal Norte', 'Ventas Corporativas', FALSE),
  ('SUPERVISOR', 'Patricia Morales', 'sup.contaduria.norte@empresa.com', '9610000009', 28000, 'Sucursal Norte', 'Contaduría', TRUE),
  ('EMPLEADO', 'Carla Domínguez', 'emp.contaduria.norte@empresa.com', '9610000010', 17000, 'Sucursal Norte', 'Contaduría', FALSE),
  ('SUPERVISOR', 'Laura Jiménez', 'sup.rrhh.norte@empresa.com', '9610000011', 28000, 'Sucursal Norte', 'Recursos Humanos', TRUE),
  ('EMPLEADO', 'Rosa Gutiérrez', 'emp.rrhh.norte@empresa.com', '9610000012', 17000, 'Sucursal Norte', 'Recursos Humanos', FALSE),
  ('SUPERVISOR', 'Andrés Castillo', 'sup.soporte.norte@empresa.com', '9610000013', 28000, 'Sucursal Norte', 'Soporte Técnico', TRUE),
  ('EMPLEADO', 'Sergio Ramírez', 'emp.soporte.norte@empresa.com', '9610000014', 17000, 'Sucursal Norte', 'Soporte Técnico', FALSE),
  ('SUPERVISOR', 'Elena Ruiz', 'sup.sistemas.norte@empresa.com', '9610000015', 28000, 'Sucursal Norte', 'Sistemas', TRUE),
  ('EMPLEADO', 'Valeria Cruz', 'emp.sistemas.norte@empresa.com', '9610000016', 17000, 'Sucursal Norte', 'Sistemas', FALSE),
  ('SUPERVISOR', 'Fernando Ortiz', 'sup.atencion.sur@empresa.com', '9610000017', 28000, 'Sucursal Sur', 'Atención a Clientes', TRUE),
  ('EMPLEADO', 'Diego Salazar', 'emp.atencion.sur@empresa.com', '9610000018', 17000, 'Sucursal Sur', 'Atención a Clientes', FALSE),
  ('SUPERVISOR', 'Gabriela Reyes', 'sup.contaduria.sur@empresa.com', '9610000019', 28000, 'Sucursal Sur', 'Contaduría', TRUE),
  ('EMPLEADO', 'Mónica Flores', 'emp.contaduria.sur@empresa.com', '9610000020', 17000, 'Sucursal Sur', 'Contaduría', FALSE),
  ('SUPERVISOR', 'Héctor Vargas', 'sup.rrhh.sur@empresa.com', '9610000021', 28000, 'Sucursal Sur', 'Recursos Humanos', TRUE),
  ('EMPLEADO', 'Pablo Aguilar', 'emp.rrhh.sur@empresa.com', '9610000022', 17000, 'Sucursal Sur', 'Recursos Humanos', FALSE),
  ('SUPERVISOR', 'Isabel Mendoza', 'sup.atencion.centro@empresa.com', '9610000023', 28000, 'Sucursal Centro', 'Atención a Clientes', TRUE),
  ('EMPLEADO', 'Lucía Romero', 'emp.atencion.centro@empresa.com', '9610000024', 17000, 'Sucursal Centro', 'Atención a Clientes', FALSE),
  ('SUPERVISOR', 'Jorge Navarro', 'sup.rrhh.centro@empresa.com', '9610000025', 28000, 'Sucursal Centro', 'Recursos Humanos', TRUE),
  ('EMPLEADO', 'Tomás Herrera', 'emp.rrhh.centro@empresa.com', '9610000026', 17000, 'Sucursal Centro', 'Recursos Humanos', FALSE),
  ('CLIENTE', 'Pedro Cliente', 'pedro.cliente@gmail.com', '9610000027', NULL, NULL, NULL, NULL),
  ('CLIENTE', 'Laura Cliente', 'laura.c@hotmail.com', '9610000028', NULL, NULL, NULL, NULL),
  ('CLIENTE', 'Ricardo Soto', 'ricardo.soto@gmail.com', '9610000029', NULL, NULL, NULL, NULL),
  ('CLIENTE', 'Sofía Lara', 'sofia.lara@outlook.com', '9610000030', NULL, NULL, NULL, NULL),
  ('CLIENTE', 'Marco Ibarra', 'marco.ibarra@gmail.com', '9610000031', NULL, NULL, NULL, NULL)
) AS v(rol, nombre, correo, telefono, salario, sucursal, area, supervisor)
JOIN rol r ON r.nombre = v.rol
LEFT JOIN sucursal s ON s.nombre = v.sucursal
LEFT JOIN area a ON a.id_sucursal = s.id AND a.nombre = v.area;

-- 5. Catálogo de movimientos
INSERT INTO movimiento_catalogo (nombre, tipo) VALUES
  ('Compra Papelería', 'COMPRA'),
  ('Pago de Licencias', 'COMPRA'),
  ('Compra de Equipo', 'COMPRA'),
  ('Venta Excedente', 'VENTA'),
  ('Venta de Equipo Usado', 'VENTA');

-- 6. Movimientos internos (por sucursal, área y concepto del catálogo)
INSERT INTO movimiento_interno (id_area, id_movimiento, costo, motivo)
SELECT a.id, mc.id, v.costo, v.motivo
FROM (VALUES
  ('Sucursal Norte', 'Atención a Clientes', 'Compra Papelería', 1500.50, 'Resurtido de hojas y tintas trimestral'),
  ('Sucursal Norte', 'Soporte Técnico', 'Pago de Licencias', 8500.00, 'Renovación de licencias de software de soporte'),
  ('Sucursal Norte', 'Contaduría', 'Compra Papelería', 750.00, 'Compra de papelería de contaduría'),
  ('Sucursal Norte', 'Sistemas', 'Compra de Equipo', 24000.00, 'Dos laptops para el área de sistemas'),
  ('Sucursal Norte', 'Ventas Corporativas', 'Venta Excedente', 3200.00, 'Venta de licencias sobrantes'),
  ('Sucursal Sur', 'Atención a Clientes', 'Compra Papelería', 980.00, 'Papelería del mes'),
  ('Sucursal Sur', 'Contaduría', 'Pago de Licencias', 4300.00, 'Licencia del sistema contable'),
  ('Sucursal Centro', 'Atención a Clientes', 'Venta de Equipo Usado', 1800.00, 'Venta de una impresora en desuso')
) AS v(sucursal, area, movimiento, costo, motivo)
JOIN sucursal s ON s.nombre = v.sucursal
JOIN area a ON a.id_sucursal = s.id AND a.nombre = v.area
JOIN movimiento_catalogo mc ON mc.nombre = v.movimiento;

-- 7. Servicios
INSERT INTO servicio (nombre, descripcion, precio) VALUES
  ('Mantenimiento Básico', 'Limpieza y revisión general del equipo', 500.00),
  ('Formateo y SO', 'Respaldo, formateo e instalación de Windows/Linux', 800.00),
  ('Soporte Remoto 1H', 'Asistencia remota por una hora', 300.00);

-- 8. Paquetes
INSERT INTO paquete (nombre, descripcion, precio) VALUES
  ('Paquete Puesta a Punto', 'Mantenimiento completo y reinstalación de sistema', 1100.00),
  ('Paquete Empresa PYME', 'Mantenimiento + 2 horas de soporte remoto', 950.00);

-- 9. Contenido de los paquetes
INSERT INTO contenido_paquete (id_paquete, id_servicio)
SELECT p.id, sv.id
FROM (VALUES
  ('Paquete Puesta a Punto', 'Mantenimiento Básico'),
  ('Paquete Puesta a Punto', 'Formateo y SO'),
  ('Paquete Empresa PYME', 'Mantenimiento Básico'),
  ('Paquete Empresa PYME', 'Soporte Remoto 1H')
) AS v(paquete, servicio)
JOIN paquete p ON p.nombre = v.paquete
JOIN servicio sv ON sv.nombre = v.servicio;

-- 10. Ventas. Cada una se identifica por (cliente, sucursal, estado), que aquí es único.
INSERT INTO venta (id_cliente, id_sucursal, estado)
SELECT c.id, s.id, v.estado
FROM (VALUES
  ('pedro.cliente@gmail.com', 'Sucursal Norte', 'REALIZADO'),
  ('pedro.cliente@gmail.com', 'Sucursal Sur', 'PENDIENTE'),
  ('laura.c@hotmail.com', 'Sucursal Sur', 'PENDIENTE'),
  ('ricardo.soto@gmail.com', 'Sucursal Centro', 'REALIZADO'),
  ('sofia.lara@outlook.com', 'Sucursal Norte', 'CANCELADO'),
  ('marco.ibarra@gmail.com', 'Sucursal Sur', 'REALIZADO')
) AS v(cliente, sucursal, estado)
JOIN usuario c ON c.correo = v.cliente
JOIN sucursal s ON s.nombre = v.sucursal;

-- 11. Detalles de venta (cada renglón lleva un servicio o un paquete, nunca ambos).
--     El precio se copia del catálogo; el trigger trg_detalle_precio también lo fija.
INSERT INTO detalles_venta (id_venta, id_servicio, id_paquete, cantidad, precio)
SELECT ve.id, sv.id, pq.id, d.cantidad, COALESCE(sv.precio, pq.precio)
FROM (VALUES
  ('pedro.cliente@gmail.com', 'Sucursal Norte', 'REALIZADO', NULL, 'Paquete Puesta a Punto', 1),
  ('pedro.cliente@gmail.com', 'Sucursal Norte', 'REALIZADO', 'Soporte Remoto 1H', NULL, 1),
  ('pedro.cliente@gmail.com', 'Sucursal Sur', 'PENDIENTE', 'Formateo y SO', NULL, 1),
  ('laura.c@hotmail.com', 'Sucursal Sur', 'PENDIENTE', 'Mantenimiento Básico', NULL, 2),
  ('ricardo.soto@gmail.com', 'Sucursal Centro', 'REALIZADO', NULL, 'Paquete Empresa PYME', 1),
  ('sofia.lara@outlook.com', 'Sucursal Norte', 'CANCELADO', 'Formateo y SO', NULL, 1),
  ('marco.ibarra@gmail.com', 'Sucursal Sur', 'REALIZADO', 'Soporte Remoto 1H', NULL, 3)
) AS d(cliente, sucursal, estado, servicio, paquete, cantidad)
JOIN usuario c ON c.correo = d.cliente
JOIN sucursal s ON s.nombre = d.sucursal
JOIN venta ve ON ve.id_cliente = c.id AND ve.id_sucursal = s.id AND ve.estado = d.estado
LEFT JOIN servicio sv ON sv.nombre = d.servicio
LEFT JOIN paquete pq ON pq.nombre = d.paquete;
