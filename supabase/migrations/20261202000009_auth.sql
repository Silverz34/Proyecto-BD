CREATE OR REPLACE FUNCTION obtener_credenciales_login(p_correo text)
RETURNS TABLE (
    id uuid,
    nombre varchar,
    contrasena text,
    estado estado_usuario,
    rol_pg text
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public AS $$
    SELECT u.id,
           u.nombre,
           u.contrasena,
           u.estado,
           'rol_' || LOWER(r.nombre) AS rol_pg
    FROM usuario u
    JOIN rol r ON r.id = u.id_rol
    WHERE LOWER(u.correo) = LOWER(TRIM(p_correo))
      AND r.nombre <> 'CLIENTE';
$$;

REVOKE EXECUTE ON FUNCTION obtener_credenciales_login(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION obtener_credenciales_login(text) TO api_user;
