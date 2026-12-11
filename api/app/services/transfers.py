from sqlalchemy import func, select, update

from app.database import get_session
from app.models import Customer, Transfer
from app.services.fees import calculate_fee


class TransferService:
    @staticmethod
    def create(customer_id, recipient_id, amount):
        fee = calculate_fee(amount)
        transfer = Transfer(
            customer_id=customer_id,
            recipient_id=recipient_id,
            amount=amount,
            fee=fee,
            total=amount + fee,
        )
        with get_session() as session:
            session.add(transfer)
            session.commit()
            session.refresh(transfer)  # picks up id, status and created_at
        return transfer

    @staticmethod
    def get(transfer_id):
        with get_session() as session:
            return session.get(Transfer, transfer_id)

    @staticmethod
    def cancel(transfer_id):
        """Returns False if the transfer wasn't pending."""
        with get_session() as session:
            # one statement, so two requests can't both cancel it
            result = session.execute(
                update(Transfer)
                .where(Transfer.id == transfer_id, Transfer.status == "PENDING")
                .values(status="CANCELLED", status_changed_at=func.clock_timestamp())
            )
            session.commit()
            return result.rowcount == 1

    @staticmethod
    def customer_exists(customer_id):
        with get_session() as session:
            return session.get(Customer, customer_id) is not None

    @staticmethod
    def list_for_customer(customer_id, status=None):
        query = (
            select(Transfer)
            .where(Transfer.customer_id == customer_id)
            .order_by(Transfer.created_at.desc(), Transfer.id.desc())
        )
        if status:
            query = query.where(Transfer.status == status)
        with get_session() as session:
            return session.scalars(query).all()
