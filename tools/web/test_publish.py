"""Exercise publication against a simulated Worker. No credentials or network."""

import hashlib
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

from tools.web import publish

FIRST = "a" * 40
SECOND = "b" * 40
ENGINE = f"objects/{'f' * 64}/index.wasm"


class Worker:
    """Only the HTTPS connection is replaced. Exercise the actual request protocol."""

    def __init__(self):
        self.objects = {}
        self.writes = []

    def request(self, method, path, body, headers):
        if headers["Authorization"] != "Bearer test" or not path.startswith("/deploy/"):
            raise AssertionError("Wrong authorization or deployment path")
        if headers["User-Agent"] != "Bramble-Playtest/1.0" or headers["Accept-Encoding"] != "identity":
            raise AssertionError("The deployment route must return the original bytes")
        key = path.removeprefix("/deploy/")
        data, metadata = self.objects.get(key, (b"", {}))
        etag = f'"{hashlib.sha256(data).hexdigest()}"'
        if method == "GET":
            status = 200 if key in self.objects else 404
            self.response = SimpleNamespace(status=status, headers={"ETag": etag, **metadata}, read=lambda: data)
            return
        if method != "PUT" or headers["Content-Length"] != str(len(body)):
            raise AssertionError("Expected a fixed-size PUT")
        condition = {"If-Match": etag} if key in self.objects else {"If-None-Match": "*"}
        if not condition.items() <= headers.items():
            self.response = SimpleNamespace(status=412)
            return
        metadata = {k: headers[k] for k in ("X-Revision", "X-Run")} if key == publish.LIVE else {}
        self.objects[key] = (body, metadata)
        self.writes.append(key)
        self.response = SimpleNamespace(status=204, headers={}, read=bytes)

    def getresponse(self):
        return self.response

    def close(self):
        pass


class PublishTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.site = Path(tmp.name)
        (self.site / ENGINE).parent.mkdir(parents=True)
        (self.site / ENGINE).write_bytes(b"engine")
        self.worker = Worker()
        connection = patch.object(publish, "HTTPSConnection", return_value=self.worker)
        connection.start()
        self.addCleanup(connection.stop)
        self.store = publish.Publisher("https://example.invalid", "test")
        head = patch.object(publish, "check_head")
        self.check = head.start()
        self.addCleanup(head.stop)
        self.deploy(FIRST, 1)
        self.first_live = self.worker.objects[publish.LIVE]

    def deploy(self, revision, run):
        pack = f"objects/{revision.ljust(64, '0')}/part.pck"
        (self.site / pack).parent.mkdir(exist_ok=True)
        (self.site / pack).write_bytes(revision.encode())
        page = (
            f'<title>{revision}</title><script id="objects" type="application/json">["/{ENGINE}", "/{pack}"]</script>'
        )
        (self.site / "index.html").write_text(page)
        try:
            self.store.publish(revision, revision, self.site, run)
        finally:
            (self.site / pack).unlink()

    def test_reuse_and_rollback(self):
        self.deploy(SECOND, 2)
        self.assertEqual(self.worker.writes.count(ENGINE), 1)
        self.assertEqual(self.worker.objects[publish.LIVE][1]["X-Revision"], SECOND)
        self.store.publish(FIRST, SECOND, None, 3)
        restored, meta = self.worker.objects[publish.LIVE]
        self.assertTrue(restored.startswith(self.store.read(f"releases/{FIRST}/index.html")))
        self.assertEqual(meta, {"X-Revision": FIRST, "X-Run": "3"})
        self.assertNotEqual(restored, self.first_live[0], "rolling back must invalidate outstanding ETags")
        with self.assertRaisesRegex(RuntimeError, "newer"):
            self.deploy(SECOND, 2)
        self.assertEqual(self.worker.objects[publish.LIVE][0], restored)

    def test_failed_upload(self):
        request = self.worker.request

        def fail_put(method, *args, **kwargs):
            if method == "PUT":
                raise OSError("upload failed")
            request(method, *args, **kwargs)

        with patch.object(self.worker, "request", side_effect=fail_put), self.assertRaises(OSError):
            self.deploy(SECOND, 2)
        self.assertEqual(self.worker.objects[publish.LIVE], self.first_live)

    def test_redirect_does_not_forward_bearer(self):
        redirect = SimpleNamespace(status=307, headers={"Location": "https://example.org/"})
        with patch.object(self.worker, "getresponse", return_value=redirect) as response:
            with self.assertRaisesRegex(RuntimeError, "HTTP 307"):
                self.deploy(SECOND, 2)
            response.assert_called_once()

    def test_same_commit_restores_first_verified_export(self):
        (self.site / ENGINE).write_bytes(b"changed export")
        self.deploy(FIRST, 2)
        self.assertEqual(self.worker.writes.count(ENGINE), 1)
        self.assertEqual(self.worker.objects[ENGINE][0], b"engine")
        self.assertEqual(self.worker.objects[publish.LIVE][1], {"X-Revision": FIRST, "X-Run": "2"})

    def test_origin_must_be_https_with_no_path(self):
        for origin in ("http://example.invalid", "https://example.invalid/test", "https://test@other.invalid"):
            with self.subTest(origin=origin), self.assertRaises(ValueError):
                publish.Publisher(origin, "test")

    def test_missing_file_cannot_publish(self):
        (self.site / ENGINE).unlink()
        with self.assertRaises(FileNotFoundError):
            self.deploy(SECOND, 2)
        self.assertEqual(self.worker.objects[publish.LIVE], self.first_live)

    def test_manifest_is_restricted_to_the_packaged_objects(self):
        for url in ("/../private", f"/objects/{'a' * 64}/../../private", "https://example.com", ""):
            with self.subTest(url=url), self.assertRaises(ValueError):
                publish.assets(f'<script id="objects">["{url}"]</script>'.encode())

    def test_remote_bytes_do_not_match(self):
        self.worker.objects[ENGINE] = (b"corrupt", {})
        with self.assertRaisesRegex(ValueError, "mismatched"):
            self.deploy(SECOND, 2)
        self.assertEqual(self.worker.objects[publish.LIVE], self.first_live)

    def test_rollback_checks_every_asset(self):
        self.deploy(SECOND, 2)
        self.worker.objects[ENGINE] = (b"corrupt", {})
        with self.assertRaisesRegex(ValueError, "Invalid stored asset"):
            self.store.publish(FIRST, SECOND, None, 3)
        self.assertEqual(self.worker.objects[publish.LIVE][1]["X-Revision"], SECOND)

    def test_superseded_before_promotion(self):
        self.check.side_effect = RuntimeError("main moved")
        with self.assertRaisesRegex(RuntimeError, "main moved"):
            self.deploy(SECOND, 2)
        self.assertEqual(self.worker.objects[publish.LIVE], self.first_live)

    def test_concurrent_promotion_wins(self):
        winner = (b"newer revision", {"X-Run": "3"})

        def race(_source):
            self.worker.objects[publish.LIVE] = winner

        self.check.side_effect = race
        with self.assertRaisesRegex(RuntimeError, "HTTP 412"):
            self.deploy(SECOND, 2)
        self.assertEqual(self.worker.objects[publish.LIVE], winner)

    def test_wrong_checkout_and_missing_revision(self):
        with self.assertRaisesRegex(ValueError, "matching"):
            self.store.publish(SECOND, FIRST, self.site)
        with self.assertRaisesRegex(ValueError, "Missing revision"):
            self.store.publish(SECOND, SECOND, self.site)
        self.assertEqual(self.worker.objects[publish.LIVE], self.first_live)
