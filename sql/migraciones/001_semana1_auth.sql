USE ClinicaIntegralOLTP;
GO

IF NOT EXISTS (SELECT 1 FROM seg.Usuarios WHERE Usuario = 'admin')
BEGIN
    INSERT INTO seg.Usuarios (IdRol, Usuario, HashPassword, NombreCompleto, Correo, Telefono)
    SELECT
        r.IdRol,
        'admin',
        '$pbkdf2-sha256$29000$shZCiBECgPDe.39PqbUWgg$GZIh4pEPGt8ijRb7RnxKFmtKKk49xwZaPOercgfOUq8',
        'Administrador del Sistema',
        'admin@clinica.local',
        NULL
    FROM seg.Roles r
    WHERE r.Codigo = 'ADMIN';
END;
GO

CREATE OR ALTER PROCEDURE seg.sp_LoginUsuario
    @Usuario NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.IdUsuario,
        u.Usuario,
        u.HashPassword,
        u.NombreCompleto,
        u.Correo,
        u.IdRol,
        r.Codigo AS RolCodigo,
        r.Nombre AS RolNombre
    FROM seg.Usuarios u
    INNER JOIN seg.Roles r ON r.IdRol = u.IdRol
    WHERE u.Usuario = @Usuario
      AND u.Activo = 1
      AND r.Activo = 1;
END;
GO

CREATE OR ALTER PROCEDURE seg.sp_RegistrarSesionUsuario
    @IdUsuario BIGINT,
    @JtiToken NVARCHAR(120),
    @IpAddress NVARCHAR(50) = NULL,
    @UserAgent NVARCHAR(300) = NULL,
    @ExpiraEn DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM seg.Usuarios
        WHERE IdUsuario = @IdUsuario
          AND Activo = 1
    )
    BEGIN
        RAISERROR('USUARIO_NO_VALIDO', 16, 1);
        RETURN;
    END

    INSERT INTO seg.SesionesUsuario (IdUsuario, JtiToken, IpAddress, UserAgent, ExpiraEn)
    VALUES (@IdUsuario, @JtiToken, @IpAddress, @UserAgent, @ExpiraEn);

    SELECT CAST(SCOPE_IDENTITY() AS BIGINT) AS IdSesion;
END;
GO

CREATE OR ALTER PROCEDURE seg.sp_ObtenerUsuarioActual
    @IdUsuario BIGINT,
    @JtiToken NVARCHAR(120)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.IdUsuario,
        u.Usuario,
        u.NombreCompleto,
        u.Correo,
        u.IdRol,
        r.Codigo AS RolCodigo,
        r.Nombre AS RolNombre
    FROM seg.SesionesUsuario s
    INNER JOIN seg.Usuarios u ON u.IdUsuario = s.IdUsuario
    INNER JOIN seg.Roles r ON r.IdRol = u.IdRol
    WHERE s.IdUsuario = @IdUsuario
      AND s.JtiToken = @JtiToken
      AND s.RevocadoEn IS NULL
      AND s.ExpiraEn > SYSDATETIME()
      AND u.Activo = 1
      AND r.Activo = 1;
END;
GO
