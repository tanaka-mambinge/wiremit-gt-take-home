from unittest import TestCase, mock

from fastapi.testclient import TestClient
from sqlalchemy import create_engine

from app.main import app


class HealthTests(TestCase):
    def setUp(self):
        self.client = TestClient(app)

    def test_ok_when_the_database_answers(self):
        response = self.client.get("/health")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": "ok"})

    def test_error_when_the_database_cannot_be_reached(self):
        # nothing runs on port 1
        unreachable = create_engine("postgresql+psycopg://nobody@127.0.0.1:1/none")

        with mock.patch("app.routes.health.engine", unreachable):
            response = self.client.get("/health")

        self.assertEqual(response.status_code, 503)
