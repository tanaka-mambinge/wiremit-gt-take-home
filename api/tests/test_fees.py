from decimal import Decimal
from unittest import TestCase

from app.services.fees import calculate_fee


class CalculateFeeTests(TestCase):
    def assert_fees(self, cases):
        for amount, expected in cases:
            with self.subTest(amount=amount):
                self.assertEqual(calculate_fee(Decimal(amount)), Decimal(expected))

    def test_examples_from_the_brief(self):
        self.assert_fees([
            ("10.00", "2.00"),
            ("50.00", "2.00"),
            ("66.67", "2.00"),
            ("100.00", "3.00"),
            ("1000.00", "30.00"),
        ])

    def test_rounds_to_the_nearest_cent(self):
        self.assert_fees([
            ("66.83", "2.00"),   # 2.0049
            ("66.84", "2.01"),   # 2.0052
            ("101.50", "3.05"),  # 3.045, half a cent goes up
        ])
