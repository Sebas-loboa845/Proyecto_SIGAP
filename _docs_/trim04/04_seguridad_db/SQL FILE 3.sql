USE db_sigap;

SELECT SHA2('SIGAP_Prueba_2026', 256) AS hash_sha256;

USE db_sigap;

SELECT
    SHA2('SIGAP_Prueba_2026', 256) =
    '590057ef4966756cd28ea7479a140e3c1e401804f301d583afd5a1f519a23bcf'
    AS contrasena_correcta;
    
    SELECT
    id_usuario,
    correo,
    CASE
        WHEN contrasena REGEXP '^[A-Fa-f0-9]{64}$'
        THEN 'SHA-256'
        ELSE 'OTRO FORMATO'
    END AS tipo_hash
FROM usuario;

USE db_sigap;

SELECT COUNT(*) AS total_usuarios
FROM usuario;

SELECT * FROM rol;

SELECT COUNT(*) AS total_usuarios
FROM db_sigap.usuario;