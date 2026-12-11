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


def load_recipient(request, partial=False):
    try:
        return RecipientSchema(partial=partial).load(request.model_dump(exclude_unset=True))
    except ValidationError as err:
        raise HTTPException(400, detail=err.messages)


@router.get("")
def list_customers():
    return [customer.serialize() for customer in RecipientService.list_customers()]


@router.get("/{customer_id}/recipients")
def list_recipients(customer_id: Id):
    require_customer(customer_id)
    return [recipient.serialize() for recipient in RecipientService.list_for_customer(customer_id)]


@router.post("/{customer_id}/recipients", status_code=201)
def create_recipient(customer_id: Id, request: RecipientRequest):
    data = load_recipient(request)
    require_customer(customer_id)
    return RecipientService.create(customer_id, **data).serialize()


@router.patch("/{customer_id}/recipients/{recipient_id}")
def update_recipient(customer_id: Id, recipient_id: Id, request: RecipientRequest):
    changes = load_recipient(request, partial=True)
    recipient = RecipientService.update(customer_id, recipient_id, changes)
    if recipient is None:
        raise HTTPException(404, "Recipient not found.")
    return recipient.serialize()
