from decimal import ROUND_HALF_UP, Decimal

from app.config import transfer_rules

CENT = Decimal("0.01")


def calculate_fee(amount: Decimal) -> Decimal:
    fee = max(amount * transfer_rules.fee_rate, transfer_rules.minimum_fee)
    return fee.quantize(CENT, rounding=ROUND_HALF_UP)
