from typing import Any

from fastapi import APIRouter, HTTPException
from marshmallow import ValidationError
from pydantic import BaseModel, ConfigDict

from app.routes.transfers import Id
from app.schemas.recipient import RecipientSchema
from app.services.recipients import RecipientService
from app.services.transfers import TransferService

router = APIRouter(prefix="/customers")


class RecipientRequest(BaseModel):
    model_config = ConfigDict(
        json_schema_extra={"examples": [{"fullName": "Rudo Moyo", "phone": "+263771234567"}]}
    )

    fullName: Any = None
    phone: Any = None
    pinned: Any = None


def require_customer(customer_id):
    if not TransferService.customer_exists(customer_id):
        raise HTTPException(404, "Customer not found.")


@router.get("")
def list_customers():
    return [customer.serialize() for customer in RecipientService.list_customers()]


@router.get("/{customer_id}/recipients")
def list_recipients(customer_id: Id):
    require_customer(customer_id)
    return [recipient.serialize() for recipient in RecipientService.list_for_customer(customer_id)]


@router.post("/{customer_id}/recipients", status_code=201)
def create_recipient(customer_id: Id, request: RecipientRequest):
    try:
        data = RecipientSchema().load(request.model_dump(exclude_unset=True))
        recipient = RecipientService.create(customer_id, **data)
    except ValidationError as err:
        raise HTTPException(400, detail=err.messages)
    if recipient is None:
        raise HTTPException(404, "Customer not found.")
    return recipient.serialize()


@router.patch("/{customer_id}/recipients/{recipient_id}")
def update_recipient(customer_id: Id, recipient_id: Id, request: RecipientRequest):
    try:
        changes = RecipientSchema(partial=True).load(request.model_dump(exclude_unset=True))
        recipient = RecipientService.update(customer_id, recipient_id, changes)
    except ValidationError as err:
        raise HTTPException(400, detail=err.messages)
    if recipient is None:
        raise HTTPException(404, "Recipient not found.")
    return recipient.serialize()
