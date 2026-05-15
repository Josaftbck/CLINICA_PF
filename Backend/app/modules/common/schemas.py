from typing import Any

from pydantic import BaseModel, Field


class EstadoActivoRequest(BaseModel):
    activo: bool


class JsonPayload(BaseModel):
    model_config = {'extra': 'allow'}

    def as_dict(self) -> dict[str, Any]:
        return self.model_dump(exclude_unset=True)


class PasswordUpdateRequest(BaseModel):
    password: str = Field(..., min_length=6, max_length=120)
