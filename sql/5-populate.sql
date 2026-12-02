-- 1. Roles del sistema
INSERT INTO rol (nombre) VALUES
('CEO'), ('GERENTE'), ('RRHH'), ('VENTAS'), ('CONTADURIA'), ('EMPLEADO'), ('CLIENTE');

SELECT setval(pg_get_serial_sequence('rol', 'id'), coalesce(max(id), 1), max(id) IS NOT null) FROM rol;

-- 2. Sucursales
INSERT INTO sucursal (id, nombre, ubicacion) VALUES
('a0000000-0000-0000-0000-000000000001', 'Sucursal Norte', 'CDMX Norte'),
('a0000000-0000-0000-0000-000000000002', 'Sucursal Sur',   'CDMX Sur');

-- 3. Áreas por sucursal (demuestra unicidad compuesta por sucursal)
INSERT INTO area (id, id_sucursal, nombre) VALUES
-- Áreas Sucursal Norte
('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', 'Atención a Clientes'),
('b0000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'Soporte Técnico'),
('b0000000-0000-0000-0000-000000000003', 'a0000000-0000-0000-0000-000000000001', 'Recursos Humanos'),
('b0000000-0000-0000-0000-000000000004', 'a0000000-0000-0000-0000-000000000001', 'Contaduría'),
-- Áreas Sucursal Sur
('b0000000-0000-0000-0000-000000000005', 'a0000000-0000-0000-0000-000000000002', 'Atención a Clientes'),
('b0000000-0000-0000-0000-000000000006', 'a0000000-0000-0000-0000-000000000002', 'Soporte Técnico'),
('b0000000-0000-0000-0000-000000000007', 'a0000000-0000-0000-0000-000000000002', 'Recursos Humanos'),
('b0000000-0000-0000-0000-000000000008', 'a0000000-0000-0000-0000-000000000002', 'Contaduría');

-- 4. Usuarios (Personal con hash Argon2id de 'Password123!' y Clientes con contrasena NULL)
INSERT INTO usuario (id, id_rol, nombre, correo, telefono, contrasena, salario, estado, id_sucursal, id_area, supervisor) VALUES
-- Dirección Global
('c0000000-0000-0000-0000-000000000001', (SELECT id FROM rol WHERE nombre = 'CEO'),        'Carlos Slim',      'ceo@empresa.com',            '5512345678', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3JjZW8xMjM$9h7yK2mP4xLqR8vN1wZ5tB3cF6jD0gH2sA4kM8nQ1rU', 150000.00, 'ACTIVO', NULL, NULL, NULL),

-- Gerentes de Sucursal
('c0000000-0000-0000-0000-000000000002', (SELECT id FROM rol WHERE nombre = 'GERENTE'),    'Luis Gerente',     'gerente.norte@empresa.com',  '5500112233', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3JnZXIxMjM$8k6xJ1lO3wKpQ7uM0vY4sA2bE5iC9fG1rZ3jL7mP0qT',  35000.00, 'ACTIVO', 'a0000000-0000-0000-0000-000000000001', NULL, NULL),
('c0000000-0000-0000-0000-000000000003', (SELECT id FROM rol WHERE nombre = 'GERENTE'),    'Sofía Gerente',    'gerente.sur@empresa.com',    '5500445566', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3JnZXI0NTY$7j5wI0kN2vJoP6tL9uX3rZ1aD4hB8eF0qY2iK6lO9pS',  35000.00, 'ACTIVO', 'a0000000-0000-0000-0000-000000000002', NULL, NULL),

-- Personal Sucursal Norte
('c0000000-0000-0000-0000-000000000004', (SELECT id FROM rol WHERE nombre = 'VENTAS'),     'María Supervisor', 'sup.norte@empresa.com',      '5544332211', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3J2ZW4xMjM$6i4vH9jM1uInO5sK8tW2qY0zC3gA7dE9pX1hJ5kN8oR',  25000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000001', TRUE),
('c0000000-0000-0000-0000-000000000005', (SELECT id FROM rol WHERE nombre = 'VENTAS'),     'Rosa Ventas',      'rosa.ventas@empresa.com',    '5511223344', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3J2ZW40NTY$5h3uG8iL0tHmN4rJ7sV1pX9yB2fZ6cD8oW0gI4jM7nQ',  14000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000001', FALSE),
('c0000000-0000-0000-0000-000000000006', (SELECT id FROM rol WHERE nombre = 'EMPLEADO'),   'Juan Empleado',    'juan.emp@empresa.com',       '5599887766', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3JlbXAxMjM$4g2tF7hK9sGlM3qI6rU0oW8xA1eY5bC7nV9fH3iL6mP',  12000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000002', FALSE),
('c0000000-0000-0000-0000-000000000007', (SELECT id FROM rol WHERE nombre = 'RRHH'),       'Hugo RRHH',        'hugo.rrhh@empresa.com',      '5522334455', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3JycmgxMjM$3f1sE6gJ8rFkL2pH5qT9nV7wZ0dX4aB6mU8eG2hK5lO',  20000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000003', FALSE),
('c0000000-0000-0000-0000-000000000008', (SELECT id FROM rol WHERE nombre = 'CONTADURIA'), 'Paula Contadora',  'paula.cont@empresa.com',     '5544556677', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3Jjb24xMjM$2e0rD5fI7qEjK1oG4pS8mU6vY9cW3zA5lT7dF1gJ4kN',  22000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000004', FALSE),

-- Personal Sucursal Sur
('c0000000-0000-0000-0000-000000000009', (SELECT id FROM rol WHERE nombre = 'VENTAS'),     'Diego Ventas Sur', 'diego.ventas@empresa.com',   '5588776655', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3J2ZW43ODk$1d9qC4eH6pDiJ0nF3oR7lT5uX8bV2yZ4kS6cE0fI3jM',  15000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000005', TRUE),
('c0000000-0000-0000-0000-00000000000a', (SELECT id FROM rol WHERE nombre = 'EMPLEADO'),   'Elena Soporte',    'elena.sop@empresa.com',      '5577661122', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3JlbXA0NTY$0c8pB3dG5oChI9mE2nQ6kS4tW7aU1xY3jR5bD9eH2iL',  12500.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000006', FALSE),
('c0000000-0000-0000-0000-00000000000b', (SELECT id FROM rol WHERE nombre = 'RRHH'),       'Raúl RRHH Sur',    'raul.rrhh@empresa.com',      '5533445566', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3Jycmg0NTY$9b7oA2cF4nBgH8lD1mP5jR3sV6zT0wX2iQ4aC8dG1hK',  20000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000007', FALSE),
('c0000000-0000-0000-0000-00000000000c', (SELECT id FROM rol WHERE nombre = 'CONTADURIA'), 'Mateo Contador',   'mateo.cont@empresa.com',     '5566778899', '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHRmb3Jjb240NTY$8a6nZ1bE3mAfG7kC0lO4iQ2rU5yS9vW1hP3zB7cF0gJ',  22000.00, 'ACTIVO', NULL, 'b0000000-0000-0000-0000-000000000008', FALSE),

-- Clientes (sin credenciales ni sucursal)
('c0000000-0000-0000-0000-00000000000d', (SELECT id FROM rol WHERE nombre = 'CLIENTE'),    'Pedro Cliente',    'pedro.cliente@gmail.com',    '5577665544', NULL, NULL, 'ACTIVO', NULL, NULL, NULL),
('c0000000-0000-0000-0000-00000000000e', (SELECT id FROM rol WHERE nombre = 'CLIENTE'),    'Laura Cliente',    'laura.c@hotmail.com',        '5566554433', NULL, NULL, 'ACTIVO', NULL, NULL, NULL),
('c0000000-0000-0000-0000-00000000000f', (SELECT id FROM rol WHERE nombre = 'CLIENTE'),    'Carlos Mendoza',   'cmendoza@yahoo.com',         '5511998877', NULL, NULL, 'ACTIVO', NULL, NULL, NULL);

-- 5. Catálogo de movimientos internos
INSERT INTO movimiento_catalogo (id, nombre, tipo) VALUES
(1, 'Compra Papelería',  'COMPRA'),
(2, 'Pago de Licencias', 'COMPRA'),
(3, 'Venta Excedente',   'VENTA');

SELECT setval(pg_get_serial_sequence('movimiento_catalogo', 'id'), coalesce(max(id), 1), max(id) IS NOT null) FROM movimiento_catalogo;

-- 6. Movimientos internos en ambas sucursales
INSERT INTO movimiento_interno (id, id_area, id_movimiento, costo, motivo) VALUES
-- Sucursal Norte
(gen_random_uuid(), 'b0000000-0000-0000-0000-000000000001', 1, 1500.50, 'Resurtido de hojas y tintas trimestral'),
(gen_random_uuid(), 'b0000000-0000-0000-0000-000000000002', 2, 8500.00, 'Renovación de licencias de software de soporte'),
-- Sucursal Sur
(gen_random_uuid(), 'b0000000-0000-0000-0000-000000000005', 1, 1200.00, 'Insumos de mostrador Sucursal Sur'),
(gen_random_uuid(), 'b0000000-0000-0000-0000-000000000006', 3, 3200.00, 'Venta de monitores reacondicionados');

-- 7. Servicios
INSERT INTO servicio (id, nombre, descripcion, precio) VALUES
('d0000000-0000-0000-0000-000000000001', 'Mantenimiento Básico', 'Limpieza y revisión general del equipo', 500.00),
('d0000000-0000-0000-0000-000000000002', 'Formateo y SO',        'Respaldo, formateo e instalación de Windows/Linux', 800.00),
('d0000000-0000-0000-0000-000000000003', 'Soporte Remoto 1H',    'Asistencia remota por una hora', 300.00);

-- 8. Paquetes
INSERT INTO paquete (id, nombre, descripcion, precio) VALUES
('e0000000-0000-0000-0000-000000000001', 'Paquete Puesta a Punto', 'Mantenimiento completo y reinstalación de sistema', 1100.00),
('e0000000-0000-0000-0000-000000000002', 'Paquete Empresa PYME',   'Mantenimiento + 2 horas de soporte remoto', 950.00);

-- 9. Contenido de paquetes
INSERT INTO contenido_paquete (id_paquete, id_servicio) VALUES
('e0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000001'),
('e0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000002'),
('e0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000001'),
('e0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000003');

-- 10. Ventas (Se insertan primero en PENDIENTE para agregar detalles y luego cerrar las realizadas)
INSERT INTO venta (id, id_cliente, id_sucursal, estado) VALUES
('f0000000-0000-0000-0000-000000000001', 'c0000000-0000-0000-0000-00000000000d', 'a0000000-0000-0000-0000-000000000001', 'PENDIENTE'),
('f0000000-0000-0000-0000-000000000002', 'c0000000-0000-0000-0000-00000000000e', 'a0000000-0000-0000-0000-000000000001', 'PENDIENTE'),
('f0000000-0000-0000-0000-000000000003', 'c0000000-0000-0000-0000-00000000000f', 'a0000000-0000-0000-0000-000000000002', 'PENDIENTE');

-- 11. Detalles de venta (el trigger toma el precio actual si se omite o respeta el indicado)
INSERT INTO detalles_venta (id_venta, id_servicio, id_paquete, cantidad, precio) VALUES
-- Venta 1 (Norte - Realizada): 1 paquete Puesta a Punto + 1 Soporte Remoto
('f0000000-0000-0000-0000-000000000001', NULL, 'e0000000-0000-0000-0000-000000000001', 1, 1100.00),
('f0000000-0000-0000-0000-000000000001', 'd0000000-0000-0000-0000-000000000003', NULL, 1, 300.00),
-- Venta 2 (Norte - Pendiente para pruebas de edición/eliminación): 2 Mantenimientos Básicos
('f0000000-0000-0000-0000-000000000002', 'd0000000-0000-0000-0000-000000000001', NULL, 2, 500.00),
-- Venta 3 (Sur - Pendiente): 1 Paquete Empresa PYME
('f0000000-0000-0000-0000-000000000003', NULL, 'e0000000-0000-0000-0000-000000000002', 1, 950.00);

-- Cerrar la Venta 1 ahora que ya cuenta con renglones registrados
UPDATE venta SET estado = 'REALIZADO' WHERE id = 'f0000000-0000-0000-0000-000000000001';
