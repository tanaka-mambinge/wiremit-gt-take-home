from datetime import datetime
from unittest import TestCase

from fastapi.testclient import TestClient
from psycopg.errors import CheckViolation
from sqlalchemy.exc import IntegrityError

from app.database import SessionFactory, engine
from app.main import app
from app.models import Recipient, Transfer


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
        self.assertIsNone(transfer["statusChangedAt"])
        self.assertEqual(self.client.get(f"/transfers/{transfer['id']}").json(), transfer)

    def test_accepts_the_limits_and_plain_numbers(self):
        for amount in (10, 66.67, "1000.00"):
            with self.subTest(amount=amount):
                self.assertEqual(self.create(amount=amount).status_code, 201)

    def test_rejects_a_transfer_to_the_customers_own_number(self):
        with SessionFactory() as session:
            recipient = Recipient(customer_id=1, full_name="Sam Test", phone="263 (77) 000-0001")
            session.add(recipient)
            session.commit()

        response = self.create(recipientId=recipient.id)

        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json(), {"detail": {"recipientId": ["You can't send money to yourself."]}})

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
        transfer = first.json()
        self.assertGreaterEqual(
            datetime.fromisoformat(transfer["statusChangedAt"]), datetime.fromisoformat(transfer["createdAt"])
        )
        self.assertEqual(second.status_code, 409)

    def test_database_rejects_a_timestamp_that_does_not_match_status(self):
        transfer_id = self.create().json()["id"]

        for status in ("PENDING", "PAID"):
            with self.subTest(status=status), SessionFactory() as session:
                transfer = session.get(Transfer, transfer_id)
                transfer.status = status
                transfer.status_changed_at = transfer.created_at if status == "PENDING" else None

                with self.assertRaises(IntegrityError) as error:
                    session.flush()
                self.assertIsInstance(error.exception.orig, CheckViolation)

    def test_lists_newest_first_and_filters_by_status(self):
        newest = self.create().json()["id"]

        everything = self.client.get("/customers/1/transfers").json()
        paid = self.client.get("/customers/1/transfers?status=PAID").json()

        self.assertEqual(everything[0]["id"], newest)
        dates = [transfer["createdAt"] for transfer in everything]
        self.assertEqual(dates, sorted(dates, reverse=True))
        self.assertTrue(paid)
        self.assertEqual({transfer["status"] for transfer in paid}, {"PAID"})

    def test_quotes_a_fee_without_saving(self):
        before = len(self.client.get("/customers/1/transfers").json())

        quote = self.client.post("/transfers/quote", json={"amount": "100"})

        self.assertEqual(quote.json(), {"amount": "100.00", "fee": "3.00", "total": "103.00"})
        self.assertEqual(len(self.client.get("/customers/1/transfers").json()), before)
        self.assertEqual(self.client.post("/transfers/quote", json={"amount": "5"}).status_code, 400)

    def test_adds_and_edits_a_recipient(self):
        created = self.client.post("/customers/1/recipients", json={"fullName": " Sam Test ", "phone": "+263 77 000 0000"})
        recipient = created.json()
        url = f"/customers/1/recipients/{recipient['id']}"

        self.assertEqual((created.status_code, recipient["fullName"], recipient["pinned"]), (201, "Sam Test", False))
        self.assertTrue(self.client.patch(url, json={"pinned": True}).json()["pinned"])
        self.assertEqual(self.client.patch(url, json={"fullName": "  "}).status_code, 400)
        self.assertEqual(self.client.patch(url.replace("/1/", "/2/"), json={"pinned": False}).status_code, 404)

    def test_rejects_adding_or_editing_a_recipient_with_the_customers_own_number(self):
        phone = "263 (77) 000-0001"
        created = self.client.post("/customers/1/recipients", json={"fullName": "Sam Test", "phone": phone})
        edited = self.client.patch("/customers/1/recipients/1", json={"phone": phone})

        for response in (created, edited):
            self.assertEqual(response.status_code, 400)
            self.assertEqual(response.json(), {"detail": {"phone": ["That is your own number."]}})

    def test_docs_match_what_the_api_does(self):
        docs = self.client.get("/openapi.json").json()
        create = docs["paths"]["/transfers"]["post"]["responses"]

        self.assertEqual(set(create), {"201", "400"})
        self.assertEqual(
            docs["components"]["schemas"]["TransferRequest"]["required"],
            ["customerId", "recipientId", "amount"],
        )
        self.assertNotIn('"422"', self.client.get("/openapi.json").text)

    def test_list_errors(self):
        injection = self.client.get("/customers/1/transfers", params={"status": "PAID' OR '1'='1"})

        self.assertEqual(injection.status_code, 400)
        self.assertEqual(self.client.get("/customers/999/transfers").status_code, 404)
