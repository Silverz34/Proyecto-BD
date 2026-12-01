-- sacados del gemini, hasta creen que voy a llenar la base a mano
--
-- 1. Insertar roles (Con los nombres estrictamente solicitados)
INSERT INTO rol (nombre) VALUES
('CEO'), ('GERENTE'), ('RRHH'), ('VENTAS'), ('CONTADURIA'), ('EMPLEADO'), ('CLIENTE');

-- Reiniciar la secuencia de rol si se llegan a insertar más en el futuro
SELECT setval(pg_get_serial_sequence('rol', 'id'), coalesce(max(id), 1), max(id) IS NOT null) FROM rol;

-- 2. Insertar sucursales
INSERT INTO sucursal (id, nombre, ubicacion) VALUES
('a0000000-0000-0000-0000-000000000001', 'Sucursal Norte', 'CDMX Norte'),
('a0000000-0000-0000-0000-000000000002', 'Sucursal Sur', 'CDMX Sur');

-- 3. Insertar áreas
INSERT INTO area (id, id_sucursal, nombre) VALUES
('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'Atención a Clientes Norte'),
('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'Soporte Técnico Norte'),
('b0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000002', 'Atención a Clientes Sur'),
('b0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001', 'Recursos Humanos Norte'),
('b0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000001', 'Contaduría Norte'),
('b0000000-0000-0000-0000-000000000006', 'a0000000-0000-0000-0000-000000000002', 'Recursos Humanos Sur');


-- 4. Insertar usuarios (Respetando el CHECK compuesto de sucursal, area y supervisor)
INSERT INTO usuario (id, id_rol, nombre, correo, telefono, salario, estado, id_sucursal, id_area, supervisor) VALUES
('c0000000-0000-0000-0000-000000000001', (SELECT id FROM rol WHERE nombre = 'CEO'),        'Carlos Slim',     'ceo@empresa.com',           '5512345678', 150000.00, 'ACTIVO', NULL, NULL, NULL),
('c0000000-0000-0000-0000-000000000003', (SELECT id FROM rol WHERE nombre = 'GERENTE'),    'Luis Gerente',    'gerente.norte@empresa.com', '5500112233',  35000.00, 'ACTIVO', 'a0000000-0000-0000-0000-000000000001', NULL, NULL),
('c0000000-0000-0000-0000-000000000008', (SELECT id FROM rol WHERE nombre = 'GERENTE'),    'Sofía Gerente',   'gerente.sur@empresa.com',   '5500445566',  35000.00, 'ACTIVO', 'a0000000-0000-0000-0000-000000000002', NULL, NULL),
('c0000000-0000-0000-0000-000000000004', (SELECT id FROM rol WHERE nombre = 'VENTAS'),     'María Supervisor','sup.atencion@empresa.com',  '5544332211',  25000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000001', TRUE),
('c0000000-0000-0000-0000-000000000009', (SELECT id FROM rol WHERE nombre = 'VENTAS'),     'Rosa Ventas',     'rosa.ventas@empresa.com',   '5511223344',  14000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000001', FALSE),
('c0000000-0000-0000-0000-000000000005', (SELECT id FROM rol WHERE nombre = 'EMPLEADO'),   'Juan Empleado',    'juan.emp@empresa.com',      '5599887766',  12000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000002', FALSE),
('c0000000-0000-0000-0000-00000000000a', (SELECT id FROM rol WHERE nombre = 'RRHH'),       'Hugo RRHH',       'hugo.rrhh@empresa.com',     '5522334455',  20000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000004', FALSE),
('c0000000-0000-0000-0000-00000000000b', (SELECT id FROM rol WHERE nombre = 'RRHH'),       'Raúl RRHH Sur',   'raul.rrhh@empresa.com',     '5533445566',  20000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000006', FALSE),
('c0000000-0000-0000-0000-00000000000c', (SELECT id FROM rol WHERE nombre = 'CONTADURIA'), 'Paula Contadora', 'paula.cont@empresa.com',    '5544556677',  22000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000005', FALSE),
('c0000000-0000-0000-0000-000000000006', (SELECT id FROM rol WHERE nombre = 'CLIENTE'),    'Pedro Cliente',   'pedro.cliente@gmail.com',   '5577665544',  NULL,      'ACTIVO', NULL, NULL, NULL),
('c0000000-0000-0000-0000-000000000007', (SELECT id FROM rol WHERE nombre = 'CLIENTE'),    'Laura Cliente',   'laura.c@hotmail.com',       '5566554433',  NULL,      'ACTIVO', NULL, NULL, NULL);

-- 5. Insertar movimientos del catálogo
INSERT INTO movimiento_catalogo (id, nombre, tipo) VALUES
(1, 'Compra Papelería', 'COMPRA'),
(2, 'Pago de Licencias', 'COMPRA'),
(3, 'Venta Excedente', 'VENTA');

SELECT setval(pg_get_serial_sequence('movimiento_catalogo', 'id'), coalesce(max(id), 1), max(id) IS NOT null) FROM movimiento_catalogo;

-- 6. Insertar movimientos internos
INSERT INTO movimiento_interno (id, id_area, id_movimiento, costo, motivo) VALUES
(gen_random_uuid(), 'b0000000-0000-0000-0000-000000000001', 1, 1500.50, 'Resurtido de hojas y tintas trimestral'),
(gen_random_uuid(), 'b0000000-0000-0000-0000-000000000002', 2, 8500.00, 'Renovación de licencias de software de soporte');

-- 7. Insertar servicios
INSERT INTO servicio (id, nombre, descripcion, precio) VALUES
('d0000000-0000-0000-0000-000000000001', 'Mantenimiento Básico', 'Limpieza y revisión general del equipo', 500.00),
('d0000000-0000-0000-0000-000000000002', 'Formateo y SO', 'Respaldo, formateo e instalación de Windows/Linux', 800.00),
('d0000000-0000-0000-0000-000000000003', 'Soporte Remoto 1H', 'Asistencia remota por una hora', 300.00);

-- 8. Insertar paquetes
INSERT INTO paquete (id, nombre, descripcion, precio) VALUES
('e0000000-0000-0000-0000-000000000001', 'Paquete Puesta a Punto', 'Mantenimiento completo y reinstalación de sistema', 1100.00),
('e0000000-0000-0000-0000-000000000002', 'Paquete Empresa PYME', 'Mantenimiento + 2 horas de soporte remoto', 950.00);

-- 9. Insertar contenido_paquete
INSERT INTO contenido_paquete (id_paquete, id_servicio) VALUES
('e0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000001'), -- Mantenimiento Básico
('e0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000002'), -- Formateo y SO
('e0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000001'), -- Mantenimiento Básico
('e0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000003'); -- Soporte Remoto 1H

-- 10. Insertar ventas
INSERT INTO venta (id, id_cliente, id_sucursal, estado) VALUES
('f0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-000000000006', 'a0000000-0000-0000-0000-000000000001', 'REALIZADO'),
('f0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-000000000007', 'a0000000-0000-0000-0000-000000000002', 'PENDIENTE');

-- 11. Insertar detalles de la venta (Respetando el CHECK de (servicio NULL XOR paquete NULL))
INSERT INTO detalles_venta (id_venta, id_servicio, id_paquete, cantidad, precio) VALUES
-- Venta 1: Compró 1 paquete 'Puesta a Punto'
('f0000000-0000-0000-0000-000000000001', NULL, 'e0000000-0000-0000-0000-000000000001', 1, 1100.00),
-- Venta 1: Compró también un servicio individual extra (Soporte remoto)
('f0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000003', NULL, 1, 300.00),

-- Venta 2: Compró 2 servicios de mantenimiento básico
('f0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000001', NULL, 2, 500.00);
