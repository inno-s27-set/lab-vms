import unittest
from datetime import datetime, timezone
from unittest.mock import AsyncMock, patch

import httpx

import main


class ApplicationTest(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.saved = {"id": 1, "message": "hello", "created_at": datetime.now(timezone.utc)}
        self.connection = AsyncMock()
        cursor = AsyncMock()
        cursor.fetchone.return_value = self.saved
        cursor.fetchall.return_value = [self.saved]
        self.connection.execute.return_value = cursor

        async def connection():
            yield self.connection

        main.app.dependency_overrides[main.database] = connection
        self.event_client = AsyncMock()
        main.app.state.event_client = self.event_client
        self.client = httpx.AsyncClient(transport=httpx.ASGITransport(app=main.app), base_url="http://test")

    async def asyncTearDown(self):
        await self.client.aclose()
        main.app.dependency_overrides.clear()
        del main.app.state.event_client

    async def test_log_delivery_failure_keeps_committed_record(self):
        # With credentials absent, delivery fails and must remain diagnostic only.
        with patch.dict(main.os.environ, {}, clear=True), self.assertLogs("uvicorn.error", level="WARNING"):
            response = await self.client.post("/records", json={"message": "hello"})
        self.assertEqual(response.status_code, 201)
        self.connection.commit.assert_awaited_once()
        self.assertEqual(response.json()["id"], 1)
        response = await self.client.get("/records")
        self.assertEqual(response.json()[0]["message"], "hello")

    async def test_invalid_record_does_not_write(self):
        response = await self.client.post("/records", json={"message": ""})
        self.assertEqual(response.status_code, 422)
        self.connection.execute.assert_not_awaited()
        self.connection.commit.assert_not_awaited()

    async def test_database_failure_is_not_reported_as_a_success(self):
        self.connection.commit.side_effect = RuntimeError("database unavailable")
        with patch.object(main, "deliver_event", new_callable=AsyncMock) as deliver:
            with self.assertRaisesRegex(RuntimeError, "database unavailable"):
                await self.client.post("/records", json={"message": "hello"})
            deliver.assert_not_awaited()

    async def test_event_is_sent_after_commit(self):
        async def delivered(url, *, auth, json):
            self.connection.commit.assert_awaited_once()
            self.assertEqual(json[0]["record_id"], 1)
            self.assertEqual(json[0]["event"], "record.created")
            self.assertEqual(json[0]["message"], "hello")
            return httpx.Response(200, request=httpx.Request("POST", url))

        self.event_client.post.side_effect = delivered
        with patch.dict(main.os.environ, {
            "OPENOBSERVE_URL": "http://observe.test/api/default/lab/_json",
            "OPENOBSERVE_EMAIL": "student@lab.invalid",
            "OPENOBSERVE_PASSWORD": "test-only",
        }):
            response = await self.client.post("/records", json={"message": "hello"})
        self.assertEqual(response.status_code, 201)
        self.event_client.post.assert_awaited_once()


if __name__ == "__main__":
    unittest.main()
