from fastapi import APIRouter

router = APIRouter(prefix='/bi', tags=['BI'])

@router.get('/health')
def health_bi():
    return {'message': 'bi ok'}
