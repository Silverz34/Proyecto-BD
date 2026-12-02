-- ============ ESQUEMA ============
ALTER TABLE usuario DROP CONSTRAINT IF EXISTS usuario_nombre_key;
ALTER TABLE area    DROP CONSTRAINT IF EXISTS area_nombre_key;

-- rol SUPERVISOR <-> supervisor=true ; rol EMPLEADO <-> supervisor=false
ALTER TABLE usuario ADD CONSTRAINT chk_usuario_supervisor_rol CHECK (
    id_rol NOT IN (3, 5)
    OR (id_rol = 3 AND supervisor IS TRUE)
    OR (id_rol = 5 AND supervisor IS FALSE)
);
-- el personal siempre debe poder iniciar sesión (los clientes no)
ALTER TABLE usuario ADD CONSTRAINT chk_usuario_password_personal
    CHECK (id_rol = 6 OR contrasena IS NOT NULL);

CREATE INDEX IF NOT EXISTS idx_detalles_servicio ON detalles_venta(id_servicio);
CREATE INDEX IF NOT EXISTS idx_detalles_paquete  ON detalles_venta(id_paquete);
CREATE INDEX IF NOT EXISTS idx_contenido_servicio ON contenido_paquete(id_servicio);

-- ============ VALIDACIONES DE VENTA ============
CREATE FUNCTION validar_venta() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
    IF TG_OP = 'INSERT' OR NEW.id_cliente IS DISTINCT FROM OLD.id_cliente THEN
        IF NOT EXISTS (
            SELECT 1 FROM usuario u JOIN rol r ON r.id = u.id_rol
            WHERE u.id = NEW.id_cliente AND r.nombre = 'CLIENTE'
        ) THEN
            RAISE EXCEPTION 'id_cliente % no corresponde a un cliente', NEW.id_cliente
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    IF TG_OP = 'UPDATE' AND NEW.estado = 'REALIZADO' AND OLD.estado <> 'REALIZADO' THEN
        IF NOT EXISTS (SELECT 1 FROM detalles_venta WHERE id_venta = NEW.id) THEN
            RAISE EXCEPTION 'una venta sin detalles no puede marcarse REALIZADO'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_venta_validar BEFORE INSERT OR UPDATE ON venta
FOR EACH ROW EXECUTE FUNCTION validar_venta();

-- ============ VISTAS ============
-- Se agregan id_cliente / id_sucursal AL FINAL (requisito de CREATE OR REPLACE)
-- para poder filtrar el historial de un cliente.
CREATE OR REPLACE VIEW v_venta_resumen WITH (security_invoker = true) AS
SELECT v.id, v.created_at, v.estado,
       s.nombre AS sucursal,
       c.nombre AS cliente,
       COALESCE(SUM(dv.cantidad * dv.precio), 0) AS total,
       v.id_cliente, v.id_sucursal
FROM venta v
JOIN sucursal s ON s.id = v.id_sucursal
JOIN usuario c ON c.id = v.id_cliente
LEFT JOIN detalles_venta dv ON dv.id_venta = v.id
GROUP BY v.id, s.nombre, c.nombre;

-- ============ ROLES ============
CREATE ROLE rol_supervisor NOLOGIN IN ROLE rol_empleado;
GRANT rol_supervisor TO api_user;

-- ---- rol_auth: resolver sesión, login y cambio de contraseña ----
GRANT USAGE ON SCHEMA public TO rol_auth;
GRANT SELECT (id_area) ON usuario TO rol_auth;
GRANT SELECT (id, tipo) ON area TO rol_auth;
GRANT EXECUTE ON FUNCTION usuario_actual() TO rol_auth;

CREATE POLICY rol_lectura_auth ON rol  FOR SELECT TO rol_auth USING (true);
CREATE POLICY area_lectura_auth ON area FOR SELECT TO rol_auth USING (true);

-- solo puede cambiar la contraseña del usuario de la sesión (app.user_id)
CREATE POLICY auth_cambiar_contrasena ON usuario FOR UPDATE TO rol_auth
    USING (id = usuario_actual())
    WITH CHECK (id = usuario_actual());

-- ---- RRHH ----
-- Es seguro: la política restringe el rol a EMPLEADO/SUPERVISOR y el CHECK de tabla
-- obliga a id_sucursal NULL para esos roles.
GRANT INSERT (contrasena, id_sucursal) ON usuario TO rol_rrhh;
GRANT UPDATE (id_sucursal)             ON usuario TO rol_rrhh;

DROP POLICY usuario_alta_rrhh ON usuario;
CREATE POLICY usuario_alta_rrhh ON usuario FOR INSERT TO rol_rrhh
    WITH CHECK (
        sucursal_de_area(id_area) = sucursal_actual()
        AND id_rol IN (SELECT id FROM rol WHERE nombre IN ('EMPLEADO', 'SUPERVISOR'))
    );

DROP POLICY usuario_edicion_rrhh ON usuario;
CREATE POLICY usuario_edicion_rrhh ON usuario FOR UPDATE TO rol_rrhh
    USING (id_area IS NOT NULL AND sucursal_de_area(id_area) = sucursal_actual()
           AND id <> usuario_actual())
    WITH CHECK (
        sucursal_de_area(id_area) = sucursal_actual()
        AND id_rol IN (SELECT id FROM rol WHERE nombre IN ('EMPLEADO', 'SUPERVISOR'))
    );

-- ============ DELETE ============
GRANT DELETE ON ALL TABLES IN SCHEMA public TO rol_ceo;   -- la política ceo_todo ya es FOR ALL

GRANT DELETE ON usuario TO rol_rrhh, rol_ventas;
CREATE POLICY usuario_baja_rrhh ON usuario FOR DELETE TO rol_rrhh
    USING (id_area IS NOT NULL AND sucursal_de_area(id_area) = sucursal_actual()
           AND id <> usuario_actual()
           AND id_rol IN (SELECT id FROM rol WHERE nombre IN ('EMPLEADO', 'SUPERVISOR')));
CREATE POLICY usuario_baja_cliente ON usuario FOR DELETE TO rol_ventas
    USING (id_rol IN (SELECT id FROM rol WHERE nombre = 'CLIENTE'));

-- detalles_venta se borra por ON DELETE CASCADE (los triggers de FK corren como dueño de la tabla)
GRANT DELETE ON venta TO rol_ventas, rol_gerente;
CREATE POLICY venta_borrar_ventas ON venta FOR DELETE TO rol_ventas
    USING (id_sucursal = sucursal_actual() AND estado <> 'REALIZADO');
CREATE POLICY venta_borrar_gerente ON venta FOR DELETE TO rol_gerente
    USING (id_sucursal = sucursal_actual() AND estado <> 'REALIZADO');

GRANT DELETE ON movimiento_interno TO rol_contaduria;
CREATE POLICY movimiento_borrar_contaduria ON movimiento_interno FOR DELETE TO rol_contaduria
    USING (sucursal_de_area(id_area) = sucursal_actual());
