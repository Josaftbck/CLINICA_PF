from pydantic import BaseModel


class LoginRequest(BaseModel):
    usuario: str
    password: str


class LoginResponse(BaseModel):
    access_token: str
    token_type: str = 'bearer'
    expires_in: int
    usuario: str
    nombre_completo: str
    rol: str


class UsuarioActual(BaseModel):
    id_usuario: int
    usuario: str
    nombre_completo: str
    correo: str | None = None
    rol: str
    rol_nombre: str
