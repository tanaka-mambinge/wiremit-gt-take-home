from unittest import TestCase

from fastapi.testclient import TestClient

from app.database import SessionFactory, engine
from app.main import app


class TransferApiTests(TestCase):
    """Runs against the sample data. Everything a test writes is rolled back."""

    def setUp(self):
        connection = engine.connect()
        transaction = connection.begin()
        SessionFactory.configure(bind=connection, join_transaction_mode="create_savepoint")
        self.addCleanup(connection.close)
        self.addCleanup(transaction.rollback)
        self.addCleanup(SessionFactory.configure, bind=engine, join_transaction_mode="conservative_savepoint")
        self.client = TestClient(app)

    def create(self, **changes):
        body = {"customerId": 1, "recipientId": 1, "amount": "100.00", **changes}
        return self.client.post("/transfers", json=body)

    def test_creates_a_pending_transfer(self):
        response = self.create()

        self.assertEqual(response.status_code, 201)
        transfer = response.json()
        self.assertEqual(
            (transfer["amount"], transfer["fee"], transfer["total"], transfer["status"]),
            ("100.00", "3.00", "103.00", "PENDING"),
        )
        self.assertEqual(self.client.get(f"/transfers/{transfer['id']}").json(), transfer)

    def test_accepts_the_limits_and_plain_numbers(self):
        for amount in (10, 66.67, "1000.00"):
            with self.subTest(amount=amount):
                self.assertEqual(self.create(amount=amount).status_code, 201)

    def test_rejects_invalid_input(self):
        cases = [
            ({"amount": "9.99"}, "amount"),
            ({"amount": "1000.01"}, "amount"),
            ({"amount": "10.005"}, "amount"),
            ({"amount": "NaN"}, "amount"),
            ({"amount": "1e999999"}, "amount"),
            ({"amount": None}, "amount"),
            ({"customerId": 999}, "customerId"),
            ({"customerId": "1 OR 1=1"}, "customerId"),
            ({"recipientId": 4}, "recipientId"),  # belongs to customer 2
        ]
        for changes, field in cases:
            with self.subTest(changes=changes):
                response = self.create(**changes)
                self.assertEqual(response.status_code, 400)
                self.assertIn(field, response.json()["detail"])

    def test_rejects_missing_fields_and_broken_json(self):
        missing = self.client.post("/transfers", json={})
        broken = self.client.post("/transfers", content="{", headers={"Content-Type": "application/json"})

        self.assertEqual(missing.status_code, 400)
        self.assertEqual(set(missing.json()["detail"]), {"customerId", "recipientId", "amount"})
        self.assertEqual(broken.status_code, 400)

    def test_unknown_and_malformed_ids(self):
        self.assertEqual(self.client.get("/transfers/999999").status_code, 404)
        self.assertEqual(self.client.patch("/transfers/999999/cancel").status_code, 404)
        self.assertEqual(self.client.get("/transfers/abc").status_code, 400)

    def test_cancels_only_a_pending_transfer(self):
        transfer_id = self.create().json()["id"]

        first = self.client.patch(f"/transfers/{transfer_id}/cancel")
        second = self.client.patch(f"/transfers/{transfer_id}/cancel")

        self.assertEqual((first.status_code, first.json()["status"]), (200, "CANCELLED"))
        self.assertEqual(second.status_code, 409)

    def test_lists_newest_first_and_filters_by_status(self):
        newest = self.create().json()["id"]

        everything = self.client.get("/customers/1/transfers").json()
        paid = self.client.get("/customers/1/transfers?status=PAID").json()

        self.assertEqual(everything[0]["id"], newest)
        dates = [transfer["createdAt"] for transfer in everything]
        self.assertEqual(dates, sorted(dates, reverse=True))
        self.assertTrue(paid)
        self.assertEqual({transfer["status"] for transfer in paid}, {"PAID"})

    def test_list_errors(self):
        injection = self.client.get("/customers/1/transfers", params={"status": "PAID' OR '1'='1"})

        self.assertEqual(injection.status_code, 400)
        self.assertEqual(self.client.get("/customers/999/transfers").status_code, 404)
