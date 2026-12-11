from marshmallow import Schema, ValidationError, fields, validate, validates, validates_schema

from app.config import transfer_rules
from app.database import get_session
from app.models import STATUSES, Customer, Recipient
from app.services.fees import CENT
from app.services.recipients import phone_digits

LARGEST_ID = 2**63 - 1


def id_field(name):
    return fields.Integer(
        data_key=name,
        required=True,
        strict=True,
        validate=validate.Range(min=1, max=LARGEST_ID, error=f"{name} is not a valid ID."),
        error_messages={
            "required": f"{name} is required.",
            "null": f"{name} is required.",
            "invalid": f"{name} must be a whole number.",
        },
    )


class QuoteSchema(Schema):
    amount = fields.Decimal(
        required=True,
        error_messages={
            "required": "amount is required.",
            "null": "amount is required.",
            "invalid": "amount must be a number.",
            "special": "amount must be a number.",
        },
    )

    @validates("amount")
    def validate_amount(self, value, **kwargs):
        lowest, highest = transfer_rules.minimum_amount, transfer_rules.maximum_amount
        if not lowest <= value <= highest:
            raise ValidationError(f"amount must be between {lowest} and {highest}.")
        if value % CENT != 0:
            raise ValidationError("amount can't have more than two decimal places.")


class TransferCreateSchema(QuoteSchema):
    customer_id = id_field("customerId")
    recipient_id = id_field("recipientId")

    # only runs once every field above is valid
    @validates_schema
    def validate_ownership(self, data, **kwargs):
        with get_session() as session:
            customer = session.get(Customer, data["customer_id"])
            if customer is None:
                raise ValidationError("Customer not found.", "customerId")
            recipient = session.get(Recipient, data["recipient_id"])
            if recipient is None or recipient.customer_id != customer.id:
                raise ValidationError("Choose a recipient saved for this customer.", "recipientId")
            if phone_digits(recipient.phone) == phone_digits(customer.phone):
                raise ValidationError("You can't send money to yourself.", "recipientId")


class TransferListSchema(Schema):
    status = fields.String(
        validate=validate.OneOf(STATUSES, error=f"status must be one of: {', '.join(STATUSES)}.")
    )
