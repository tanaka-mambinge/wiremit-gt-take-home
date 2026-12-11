from sqlalchemy import select

from app.database import get_session
from app.models import Customer, Recipient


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
            for name, value in changes.items():
                setattr(recipient, name, value.strip() if isinstance(value, str) else value)
            session.commit()
        return recipient
