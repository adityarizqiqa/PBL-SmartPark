"""Skema lahan parkir."""

from __future__ import annotations

from pydantic import BaseModel, ConfigDict, Field


class AreaOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    code: str
    name: str
    capacity: int
    is_active: bool


class AreaCreate(BaseModel):
    code: str = Field(min_length=1, max_length=32)
    name: str = Field(min_length=1, max_length=100)
    capacity: int = Field(default=0, ge=0)


class AreaUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=100)
    capacity: int | None = Field(default=None, ge=0)
    is_active: bool | None = None
