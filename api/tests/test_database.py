from unittest import TestCase

from app.config import Settings
from app.database import database_url


class DatabaseUrlTests(TestCase):
    def test_password_with_special_characters(self):
        settings = Settings(
            postgres_user="user", postgres_password="p@ss:w/rd#1", postgres_db="db", postgres_host="server"
        )

        url = database_url(settings)

        self.assertEqual((url.host, url.password), ("server", "p@ss:w/rd#1"))
