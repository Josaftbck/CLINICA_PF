from fastapi import HTTPException, status

from app.core.config import settings
from app.core.security import create_access_token, verify_password
from app.modules.auth.repository import AuthRepository
from app.modules.auth.schemas import LoginRequest, LoginResponse, UsuarioActual


class AuthService:
    def __init__(self, repository: AuthRepository | None = None):
        self.repository = repository or AuthRepository()

    def login_user(
        self,
        payload: LoginRequest,
        *,
        ip_address: str | None = None,
        user_agent: str | None = None,
    ) -> LoginResponse:
        usuario = self.repository.login_usuario(payload.usuario)

        if not usuario or not verify_password(payload.password, usuario['HashPassword']):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail='Usuario o contraseña inválidos',
                headers={'WWW-Authenticate': 'Bearer'},
            )

        token, jti, expira_en = create_access_token(
            subject=str(usuario['IdUsuario']),
            extra_claims={'usuario': usuario['Usuario'], 'rol': usuario['RolCodigo']},
        )
        self.repository.registrar_sesion_usuario(
            id_usuario=int(usuario['IdUsuario']),
            jti_token=jti,
            ip_address=ip_address,
            user_agent=user_agent,
            expira_en=expira_en,
        )

        return LoginResponse(
            access_token=token,
            expires_in=settings.JWT_EXPIRE_MINUTES * 60,
            usuario=usuario['Usuario'],
            nombre_completo=usuario['NombreCompleto'],
            rol=usuario['RolCodigo'],
        )

    def obtener_usuario_actual(self, token_payload: dict) -> UsuarioActual:
        usuario = self.repository.obtener_usuario_por_sesion(
            id_usuario=int(token_payload['sub']),
            jti_token=token_payload['jti'],
        )
        if usuario is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail='Sesión inválida o expirada',
                headers={'WWW-Authenticate': 'Bearer'},
            )

        return UsuarioActual(
            id_usuario=usuario['IdUsuario'],
            usuario=usuario['Usuario'],
            nombre_completo=usuario['NombreCompleto'],
            correo=usuario['Correo'],
            rol=usuario['RolCodigo'],
            rol_nombre=usuario['RolNombre'],
        )
