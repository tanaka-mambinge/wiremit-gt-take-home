"""The tables themselves are created by db/schema.sql."""

from datetime import datetime
from decimal import Decimal

from sqlalchemy import BigInteger, DateTime, ForeignKey, Numeric, func
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

STATUSES = ("PENDING", "PAID", "FAILED", "CANCELLED")


class Base(DeclarativeBase):
    pass


class Customer(Base):
    __tablename__ = "customers"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    full_name: Mapped[str]
    phone: Mapped[str]

    def serialize(self):
        return {"id": self.id, "fullName": self.full_name, "phone": self.phone}


class Recipient(Base):
    __tablename__ = "recipients"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    customer_id: Mapped[int] = mapped_column(ForeignKey("customers.id"))
    full_name: Mapped[str]
    phone: Mapped[str]
    pinned: Mapped[bool] = mapped_column(server_default="false")

    def serialize(self):
        return {"id": self.id, "fullName": self.full_name, "phone": self.phone, "pinned": self.pinned}


class Transfer(Base):
    __tablename__ = "transfers"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    customer_id: Mapped[int] = mapped_column(ForeignKey("customers.id"))
    recipient_id: Mapped[int] = mapped_column(ForeignKey("recipients.id"))
    amount: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    fee: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    total: Mapped[Decimal] = mapped_column(Numeric(12, 2))
    status: Mapped[str] = mapped_column(server_default="PENDING")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    status_changed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    def serialize(self):
        return {
            "id": self.id,
            "customerId": self.customer_id,
            "recipientId": self.recipient_id,
            # money goes out as text so nothing turns it into a float
            "amount": f"{self.amount:.2f}",
            "fee": f"{self.fee:.2f}",
            "total": f"{self.total:.2f}",
            "status": self.status,
            "createdAt": self.created_at.isoformat(),
            "statusChangedAt": self.status_changed_at.isoformat() if self.status_changed_at is not None else None,
        }
