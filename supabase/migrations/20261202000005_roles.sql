
-- ROLES DE NEGOCIO
CREATE ROLE rol_empleado NOLOGIN;
CREATE ROLE rol_ventas NOLOGIN IN ROLE rol_empleado;
CREATE ROLE rol_rrhh NOLOGIN IN ROLE rol_empleado;
CREATE ROLE rol_contaduria NOLOGIN IN ROLE rol_empleado;
CREATE ROLE rol_gerente NOLOGIN IN ROLE rol_empleado;
CREATE ROLE rol_ceo NOLOGIN IN ROLE rol_empleado;
CREATE ROLE rol_supervisor NOLOGIN IN ROLE rol_empleado;



-- usuario de conexion a la API:
-- Sin permisos propios, sirve para cambiar entre roles
CREATE ROLE api_user LOGIN NOINHERIT NOBYPASSRLS;
GRANT rol_empleado, rol_supervisor,  rol_ventas, rol_rrhh, rol_contaduria, rol_gerente, rol_ceo TO api_user;

-- Usuario para la autorización de usuario
CREATE ROLE rol_auth NOLOGIN;
GRANT rol_auth TO api_user;
GRANT USAGE ON SCHEMA public TO rol_auth;
GRANT SELECT (id, correo, contrasena, estado, id_rol, id_area) ON usuario TO rol_auth;
GRANT SELECT (id, tipo) ON area TO rol_auth;
GRANT SELECT ON rol TO rol_auth;
GRANT UPDATE (contrasena, modified_at) ON usuario TO rol_auth;

-- Cerrar el acceso x defecto de Supabase
DO $$ BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM anon, authenticated;
    END IF;
END $$;


-- BASE: lo que todos pueden usar
GRANT USAGE ON SCHEMA public TO rol_empleado;
GRANT SELECT ON sucursal, area, rol TO rol_empleado;
GRANT SELECT (id, id_rol, nombre, correo, telefono, estado, id_sucursal, id_area, supervisor) ON usuario TO rol_empleado;
GRANT UPDATE (estado) ON usuario TO rol_empleado;
GRANT SELECT ON v_empleados_area, v_area TO rol_empleado;

-- rol_rrhh
GRANT SELECT (salario) ON usuario TO rol_rrhh;
GRANT SELECT ON v_usuario_detalle, v_sucursal TO rol_rrhh;
GRANT INSERT (id_rol, nombre, correo, telefono, contrasena, salario, estado, id_sucursal, id_area, supervisor)
   ON usuario TO rol_rrhh;
GRANT UPDATE (id_rol, nombre, correo, telefono, salario, estado, id_sucursal, id_area, supervisor)
      ON usuario TO rol_rrhh;
GRANT DELETE ON usuario TO rol_rrhh;


--ventas o atencion al cliente
GRANT SELECT ON venta, detalles_venta, servicio, paquete, contenido_paquete TO rol_ventas;
GRANT SELECT ON v_cliente, v_venta_resumen, v_detalle_venta, v_paquete_servicio, v_contenido_paquete TO rol_ventas;
GRANT INSERT (id_rol, nombre, correo, telefono) ON usuario TO rol_ventas;
GRANT UPDATE (nombre, correo, telefono, estado) ON usuario TO rol_ventas;
GRANT INSERT (id_cliente, id_sucursal) ON venta TO rol_ventas;
GRANT UPDATE (estado) ON venta TO rol_ventas, rol_gerente;
GRANT INSERT (id_venta, id_servicio, id_paquete, cantidad) ON detalles_venta TO rol_ventas;
GRANT UPDATE (cantidad) ON detalles_venta TO rol_ventas;
GRANT DELETE ON usuario TO rol_ventas;
GRANT DELETE ON venta TO rol_ventas, rol_gerente;


-- contaduria (solo edita costo y motivo)
GRANT SELECT ON movimiento_interno, movimiento_catalogo TO rol_contaduria;
GRANT UPDATE (costo, motivo) ON movimiento_interno TO rol_contaduria;
GRANT SELECT ON v_movimiento_detalle, v_movimientos_area TO rol_contaduria;
GRANT INSERT (id_area, id_movimiento, costo, motivo) ON movimiento_interno TO rol_contaduria;
GRANT DELETE ON movimiento_interno TO rol_contaduria;

--gerente
GRANT SELECT ON venta, detalles_venta, servicio, paquete, contenido_paquete, movimiento_interno, movimiento_catalogo TO rol_gerente;
GRANT SELECT ON v_sucursal,v_area, v_venta_resumen, v_detalle_venta,
                v_paquete_servicio, v_contenido_paquete, v_movimiento_detalle, v_movimientos_area TO rol_gerente;

--Ceo
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rol_ceo;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO rol_ceo;
