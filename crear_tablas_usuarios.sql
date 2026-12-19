/* ============================================================
   Etapa 3 - CRUD de usuarios
   Amplia la tabla Usuarios y crea Domicilios y MetodosPago.
   Ejecutar en SSMS conectado como sa, DESPUES de crear_base_datos.sql.
   Se puede ejecutar varias veces sin romper nada.
   ============================================================ */

USE LoginDB;
GO

/* 1. La columna Usuario (que ya era el correo) pasa a llamarse Correo.
      SQL Server mostrara un aviso de "Caution" por el cambio de nombre: es normal. */
IF COL_LENGTH(N'dbo.Usuarios', N'Usuario') IS NOT NULL
   AND COL_LENGTH(N'dbo.Usuarios', N'Correo') IS NULL
    EXEC sp_rename N'dbo.Usuarios.Usuario', N'Correo', N'COLUMN';
GO

/* 2. Columnas nuevas (primero permiten NULL para no fallar con los usuarios que ya existen) */
IF COL_LENGTH(N'dbo.Usuarios', N'Nombre') IS NULL
    ALTER TABLE dbo.Usuarios ADD Nombre NVARCHAR(100) NULL;
IF COL_LENGTH(N'dbo.Usuarios', N'Telefono') IS NULL
    ALTER TABLE dbo.Usuarios ADD Telefono NVARCHAR(10) NULL;
IF COL_LENGTH(N'dbo.Usuarios', N'RFC') IS NULL
    ALTER TABLE dbo.Usuarios ADD RFC NVARCHAR(13) NULL;
IF COL_LENGTH(N'dbo.Usuarios', N'CURP') IS NULL
    ALTER TABLE dbo.Usuarios ADD CURP NVARCHAR(18) NULL;
GO

/* 3. Datos de los dos usuarios de prueba */
UPDATE dbo.Usuarios
SET Nombre = N'Juan Pérez', Telefono = N'5512345678',
    RFC = N'PEPJ800101AB3', CURP = N'PEPJ800101HDFRRN09'
WHERE Correo = N'juan@correo.com' AND Nombre IS NULL;

UPDATE dbo.Usuarios
SET Nombre = N'Ana López', Telefono = N'5598765432',
    RFC = N'LOGA850315XY7', CURP = N'LOGA850315MDFPPN05'
WHERE Correo = N'ana@correo.com' AND Nombre IS NULL;

/* 4. Si hubiera otros usuarios antiguos, se les pone un valor provisional
      (se corrige despues desde la aplicacion con el boton Editar) */
UPDATE dbo.Usuarios SET Nombre   = Correo WHERE Nombre IS NULL;
UPDATE dbo.Usuarios SET Telefono = N'0000000000' WHERE Telefono IS NULL;
UPDATE dbo.Usuarios SET RFC  = N'SIN' + RIGHT(N'0000000000' + CAST(Id AS NVARCHAR(10)), 10) WHERE RFC IS NULL;
UPDATE dbo.Usuarios SET CURP = N'SIN' + RIGHT(N'000000000000000' + CAST(Id AS NVARCHAR(15)), 15) WHERE CURP IS NULL;
GO

/* 5. Ahora todas las columnas nuevas son obligatorias */
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Usuarios') AND name = N'Nombre' AND is_nullable = 1)
    ALTER TABLE dbo.Usuarios ALTER COLUMN Nombre NVARCHAR(100) NOT NULL;
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Usuarios') AND name = N'Telefono' AND is_nullable = 1)
    ALTER TABLE dbo.Usuarios ALTER COLUMN Telefono NVARCHAR(10) NOT NULL;
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Usuarios') AND name = N'RFC' AND is_nullable = 1)
    ALTER TABLE dbo.Usuarios ALTER COLUMN RFC NVARCHAR(13) NOT NULL;
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'dbo.Usuarios') AND name = N'CURP' AND is_nullable = 1)
    ALTER TABLE dbo.Usuarios ALTER COLUMN CURP NVARCHAR(18) NOT NULL;
GO

/* 6. RFC y CURP no se pueden repetir (el correo ya era unico) */
IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'UQ_Usuarios_RFC')
    ALTER TABLE dbo.Usuarios ADD CONSTRAINT UQ_Usuarios_RFC UNIQUE (RFC);
IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = N'UQ_Usuarios_CURP')
    ALTER TABLE dbo.Usuarios ADD CONSTRAINT UQ_Usuarios_CURP UNIQUE (CURP);
GO

/* 7. Domicilios: un usuario puede tener n domicilios.
      Si se borra el usuario, se borran sus domicilios (ON DELETE CASCADE). */
IF OBJECT_ID(N'dbo.Domicilios', N'U') IS NULL
    CREATE TABLE dbo.Domicilios (
        Id           INT IDENTITY(1,1) PRIMARY KEY,
        UsuarioId    INT           NOT NULL,
        Calle        NVARCHAR(100) NOT NULL,
        NumExterior  NVARCHAR(10)  NOT NULL,
        NumInterior  NVARCHAR(10)  NULL,
        EntreCalles  NVARCHAR(150) NULL,
        Colonia      NVARCHAR(100) NOT NULL,
        CodigoPostal NVARCHAR(5)   NOT NULL,
        Municipio    NVARCHAR(100) NOT NULL,
        Ciudad       NVARCHAR(100) NOT NULL,
        Estado       NVARCHAR(50)  NOT NULL,
        CONSTRAINT FK_Domicilios_Usuarios FOREIGN KEY (UsuarioId)
            REFERENCES dbo.Usuarios (Id) ON DELETE CASCADE
    );
GO

/* 8. Metodos de pago: un usuario puede tener n.
      Solo se guardan los ultimos 4 digitos de la tarjeta (nunca el numero completo ni el CVV). */
IF OBJECT_ID(N'dbo.MetodosPago', N'U') IS NULL
    CREATE TABLE dbo.MetodosPago (
        Id          INT IDENTITY(1,1) PRIMARY KEY,
        UsuarioId   INT           NOT NULL,
        Tipo        NVARCHAR(30)  NOT NULL,
        Titular     NVARCHAR(100) NOT NULL,
        Ultimos4    NVARCHAR(4)   NOT NULL,
        Vencimiento NVARCHAR(5)   NOT NULL,   -- formato MM/AA
        CONSTRAINT FK_MetodosPago_Usuarios FOREIGN KEY (UsuarioId)
            REFERENCES dbo.Usuarios (Id) ON DELETE CASCADE
    );
GO

/* 9. Un domicilio y un metodo de pago de ejemplo para Juan */
IF NOT EXISTS (SELECT 1 FROM dbo.Domicilios d JOIN dbo.Usuarios u ON u.Id = d.UsuarioId WHERE u.Correo = N'juan@correo.com')
    INSERT INTO dbo.Domicilios (UsuarioId, Calle, NumExterior, NumInterior, EntreCalles, Colonia, CodigoPostal, Municipio, Ciudad, Estado)
    SELECT Id, N'Av. Reforma', N'123', N'4B', N'Calle Morelos y Calle Hidalgo', N'Centro', N'06000',
           N'Cuauhtémoc', N'Ciudad de México', N'Ciudad de México'
    FROM dbo.Usuarios WHERE Correo = N'juan@correo.com';

IF NOT EXISTS (SELECT 1 FROM dbo.MetodosPago m JOIN dbo.Usuarios u ON u.Id = m.UsuarioId WHERE u.Correo = N'juan@correo.com')
    INSERT INTO dbo.MetodosPago (UsuarioId, Tipo, Titular, Ultimos4, Vencimiento)
    SELECT Id, N'Tarjeta de débito', N'Juan Pérez', N'4242', N'12/29'
    FROM dbo.Usuarios WHERE Correo = N'juan@correo.com';
GO

/* 10. Permisos del usuario de la aplicacion (login_app): leer, crear, actualizar y borrar */
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Usuarios    TO login_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.Domicilios  TO login_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.MetodosPago TO login_app;
GO

/* 11. Verificacion */
SELECT Id, Nombre, Correo, Telefono, RFC, CURP FROM dbo.Usuarios;
SELECT * FROM dbo.Domicilios;
SELECT * FROM dbo.MetodosPago;
GO
