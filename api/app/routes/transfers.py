from typing import Annotated, Any

from fastapi import APIRouter, HTTPException, Path
from marshmallow import ValidationError
from pydantic import BaseModel

from app.schemas.transfer import LARGEST_ID, TransferCreateSchema, TransferListSchema
from app.services.transfers import TransferService

router = APIRouter()

Id = Annotated[int, Path(ge=1, le=LARGEST_ID)]


# only names the fields, all checking happens in the marshmallow schema
class TransferRequest(BaseModel):
    customerId: Any = None
    recipientId: Any = None
    amount: Any = None


@router.post("/transfers", status_code=201)
def create_transfer(request: TransferRequest):
    try:
        data = TransferCreateSchema().load(request.model_dump(exclude_unset=True))
    except ValidationError as err:
        raise HTTPException(400, detail=err.messages)
    return TransferService.create(**data).serialize()


@router.get("/transfers/{transfer_id}")
def get_transfer(transfer_id: Id):
    transfer = TransferService.get(transfer_id)
    if transfer is None:
        raise HTTPException(404, "Transfer not found.")
    return transfer.serialize()


@router.patch("/transfers/{transfer_id}/cancel")
def cancel_transfer(transfer_id: Id):
    cancelled = TransferService.cancel(transfer_id)
    transfer = TransferService.get(transfer_id)
    if transfer is None:
        raise HTTPException(404, "Transfer not found.")
    if not cancelled:
        raise HTTPException(409, "Only a pending transfer can be cancelled.")
    return transfer.serialize()


@router.get("/customers/{customer_id}/transfers")
def list_transfers(customer_id: Id, status: str | None = None):
    try:
        filters = TransferListSchema().load({} if status is None else {"status": status})
    except ValidationError as err:
        raise HTTPException(400, detail=err.messages)
    if not TransferService.customer_exists(customer_id):
        raise HTTPException(404, "Customer not found.")
    return [transfer.serialize() for transfer in TransferService.list_for_customer(customer_id, **filters)]
