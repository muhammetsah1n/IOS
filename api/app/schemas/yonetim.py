from typing import Literal

from pydantic import BaseModel, ConfigDict


class RolIstegi(BaseModel):
    model_config = ConfigDict(json_schema_extra={"example": {"rol": "admin"}})

    rol: Literal["admin", "kullanici"]
