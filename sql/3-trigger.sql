
-- AYUDA a la actualizacion en las fechas para el registro de AUDITORIAS

CREATE FUNCTION set_modified_at() RETURNS trigger AS $$
BEGIN
	NEW.modified_at = CURRENT_TIMESTAMP;
	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE t text;
BEGIN
	FOR t IN SELECT table_name FROM information_schema.columns
	         WHERE table_schema = 'public' AND column_name = 'modified_at'
	LOOP
		EXECUTE format('CREATE TRIGGER trg_%I_modified BEFORE UPDATE ON %I
		                FOR EACH ROW EXECUTE FUNCTION set_modified_at()', t, t);
	END LOOP;
END $$;


-- TRIGGER DE PRECIO, copia el precio del catalogo
CREATE FUNCTION fijar_precio_detalle() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
	NEW.precio := CASE
		WHEN NEW.id_servicio IS NOT NULL THEN (SELECT precio FROM servicio WHERE id = NEW.id_servicio)
		ELSE (SELECT precio FROM paquete WHERE id = NEW.id_paquete)
	END;
	RETURN NEW;
END;
$$;

CREATE TRIGGER trg_detalle_precio BEFORE INSERT ON detalles_venta
FOR EACH ROW EXECUTE FUNCTION fijar_precio_detalle();

-- COHERENCIA entre el rol y la estructura del usuario (se valida por NOMBRE de rol, no por id)
CREATE FUNCTION validar_usuario_rol() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
	v_rol text;
BEGIN
	SELECT nombre INTO v_rol FROM rol WHERE id = NEW.id_rol;
	IF v_rol IS NULL THEN
		RAISE EXCEPTION 'Rol no válido' USING ERRCODE = 'check_violation';
	END IF;

	IF v_rol = 'CEO' THEN
		IF NEW.id_sucursal IS NOT NULL OR NEW.id_area IS NOT NULL OR NEW.supervisor IS NOT NULL THEN
			RAISE EXCEPTION 'El CEO no pertenece a una sucursal ni a un área' USING ERRCODE = 'check_violation';
		END IF;
	ELSIF v_rol = 'CLIENTE' THEN
		IF NEW.id_sucursal IS NOT NULL OR NEW.id_area IS NOT NULL OR NEW.supervisor IS NOT NULL
		   OR NEW.salario IS NOT NULL OR NEW.contrasena IS NOT NULL THEN
			RAISE EXCEPTION 'Un cliente no tiene sucursal, área, salario ni contraseña' USING ERRCODE = 'check_violation';
		END IF;
	ELSIF v_rol = 'GERENTE' THEN
		IF NEW.id_sucursal IS NULL OR NEW.id_area IS NOT NULL OR NEW.supervisor IS NOT NULL THEN
			RAISE EXCEPTION 'El gerente debe tener sucursal, sin área ni bandera de supervisor' USING ERRCODE = 'check_violation';
		END IF;
	ELSE  -- RRHH, VENTAS, CONTADURIA, EMPLEADO
		IF NEW.id_area IS NULL OR NEW.id_sucursal IS NOT NULL OR NEW.supervisor IS NULL THEN
			RAISE EXCEPTION 'El personal debe tener área (sin sucursal propia) y supervisor verdadero o falso'
				USING ERRCODE = 'check_violation';
		END IF;
	END IF;

	IF v_rol <> 'CLIENTE' AND NEW.salario IS NULL THEN
		RAISE EXCEPTION 'El personal debe tener salario' USING ERRCODE = 'check_violation';
	END IF;

	RETURN NEW;
END;
$$;

CREATE TRIGGER trg_usuario_rol
BEFORE INSERT OR UPDATE OF id_rol, id_sucursal, id_area, supervisor, salario, contrasena ON usuario
FOR EACH ROW EXECUTE FUNCTION validar_usuario_rol();
