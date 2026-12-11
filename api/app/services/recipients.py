from marshmallow import ValidationError
from sqlalchemy import select

from app.database import get_session
from app.models import Customer, Recipient


def phone_digits(phone):
    return "".join(character for character in phone if character.isdigit())


def validate_recipient_phone(customer, phone):
    if phone_digits(phone) == phone_digits(customer.phone):
        raise ValidationError({"phone": ["That is your own number."]})


class RecipientService:
    @staticmethod
    def list_customers():
        with get_session() as session:
            return session.scalars(select(Customer).order_by(Customer.id)).all()

    @staticmethod
    def list_for_customer(customer_id):
        query = (
            select(Recipient)
            .where(Recipient.customer_id == customer_id)
            .order_by(Recipient.pinned.desc(), Recipient.full_name, Recipient.id)
        )
        with get_session() as session:
            return session.scalars(query).all()

    @staticmethod
    def create(customer_id, full_name, phone, pinned=False):
        recipient = Recipient(
            customer_id=customer_id,
            full_name=full_name.strip(),
            phone=phone.strip(),
            pinned=pinned,
        )
        with get_session() as session:
            customer = session.get(Customer, customer_id)
            if customer is None:
                return None
            validate_recipient_phone(customer, phone)
            session.add(recipient)
            session.commit()
        return recipient

    @staticmethod
    def update(customer_id, recipient_id, changes):
        """Returns None if this customer has no such recipient."""
        with get_session() as session:
            recipient = session.get(Recipient, recipient_id)
            if recipient is None or recipient.customer_id != customer_id:
                return None
            customer = session.get(Customer, customer_id)
            validate_recipient_phone(customer, changes.get("phone", recipient.phone))
            for name, value in changes.items():
                setattr(recipient, name, value.strip() if isinstance(value, str) else value)
            session.commit()
        return recipient
