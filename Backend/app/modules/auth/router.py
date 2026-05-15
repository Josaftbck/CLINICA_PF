from fastapi import APIRouter, Depends, Request

from app.core.security import decode_access_token
from app.modules.auth.schemas import LoginRequest, LoginResponse, UsuarioActual
from app.modules.auth.service import AuthService

router = APIRouter(prefix='/auth', tags=['Auth'])
auth_service = AuthService()


@router.post('/login', response_model=LoginResponse)
def login(payload: LoginRequest, request: Request):
    return auth_service.login_user(
        payload,
        ip_address=request.client.host if request.client else None,
        user_agent=request.headers.get('user-agent'),
    )


@router.get('/me', response_model=UsuarioActual)
def me(token_payload: dict = Depends(decode_access_token)):
    return auth_service.obtener_usuario_actual(token_payload)
