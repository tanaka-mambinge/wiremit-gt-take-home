from dataclasses import dataclass
from decimal import Decimal

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Values that differ per machine, read from environment variables."""

    database_url: str


@dataclass(frozen=True)
class TransferRules:
    """Business rules, the same everywhere.

    db/schema.sql checks the limits and minimum fee too, so change both together.
    """

    currency: str = "USD"
    minimum_amount: Decimal = Decimal("10.00")
    maximum_amount: Decimal = Decimal("1000.00")
    fee_rate: Decimal = Decimal("0.03")
    minimum_fee: Decimal = Decimal("2.00")


transfer_rules = TransferRules()
