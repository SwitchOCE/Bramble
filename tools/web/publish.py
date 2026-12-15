"""Publish a tested web build or restore a verified release via the playtest Worker.

    python3 tools/web/publish.py deploy build/site <full-main-sha>
    python3 tools/web/publish.py rollback <previous-full-sha>

The deploy key authorizes this one Worker. The only mutable object is live/index.html.
Its new ETag invalidates concurrent updates, even after a rollback.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import secrets
import subprocess
from http.client import HTTPMessage, HTTPSConnection
from pathlib import Path

LIVE = "live/index.html"
REVISION = re.compile(r"[a-f0-9]{40}")
OBJECT = re.compile(r"objects/[a-f0-9]{64}/[A-Za-z0-9][A-Za-z0-9_.-]*")


def assets(page: bytes) -> set[str]:
    # The package lists even the worklets and other paths Godot builds at run time.
    match = re.search(rb'<script\b[^>]*\bid="objects"[^>]*>(.*?)</script>', page, re.S)
    if not match:
        raise ValueError("Missing asset manifest")
    urls = json.loads(match[1])
    if (
        not isinstance(urls, list)
        or not urls
        or any(not isinstance(url, str) or not url.startswith("/") or not OBJECT.fullmatch(url[1:]) for url in urls)
    ):
        raise ValueError("Invalid asset manifest")
    return {url[1:] for url in urls}


def check_head(sha: str) -> None:
    head = subprocess.check_output(["git", "ls-remote", "--exit-code", "origin", "refs/heads/main"], text=True)
    if head.split()[0] != sha:
        raise RuntimeError("main has moved. Leaving the current release live.")


class Publisher:
    def __init__(self, origin: str, token: str):
        if not re.fullmatch(r"https://[A-Za-z0-9.-]+", origin):
            raise ValueError("Expected an HTTPS origin without a path")
        self.host = origin.removeprefix("https://")
        self.token = token

    def request(self, key: str, body: bytes | None = None, **headers: str) -> tuple[bytes, HTTPMessage]:
        # HTTPSConnection never follows redirects. The key stays on this origin.
        connection = HTTPSConnection(self.host, timeout=90)
        method = "GET" if body is None else "PUT"
        headers["Authorization"] = f"Bearer {self.token}"
        headers["User-Agent"] = "Bramble-Playtest/1.0"
        headers["Accept-Encoding"] = "identity"
        if body is not None:
            headers["Content-Length"] = str(len(body))
        try:
            connection.request(method, "/deploy/" + key, body=body, headers=headers)
            result = connection.getresponse()
            if result.status == 404 and method == "GET":
                raise FileNotFoundError(key)
            if result.status != 200 and not (method == "PUT" and result.status == 204):
                raise RuntimeError(f"{method} {key} failed with HTTP {result.status}")
            if result.headers.get("Content-Encoding", "identity") != "identity":
                raise ValueError("Expected raw stored bytes from the deployment endpoint")
            return result.read(), result.headers
        finally:
            connection.close()

    def read(self, key: str) -> bytes:
        return self.request(key)[0]

    def immutable(self, key: str, body: bytes) -> str:
        """Reuse unchanged objects. Verify both new uploads and existing bytes."""
        if not body:
            raise ValueError(f"Empty immutable object {key}")
        try:
            stored = self.read(key)
        except FileNotFoundError:
            self.request(key, body, **{"If-None-Match": "*"})
            stored = self.read(key)
        if stored != body:
            raise ValueError(f"Stored bytes mismatched for {key}")
        return hashlib.sha256(body).hexdigest()

    def stage(self, prefix: str, site: Path, page: bytes) -> None:
        inventory = {}
        for key in sorted(assets(page)):
            path = site / key
            if path.is_symlink() or path.parent.is_symlink() or (site / "objects").is_symlink():
                raise ValueError(f"Unexpected symlink for {key}")
            inventory[key] = self.immutable(key, path.read_bytes())
        inventory["index.html"] = self.immutable(prefix + "index.html", page)
        self.immutable(prefix + "sha256.json", json.dumps(inventory, sort_keys=True).encode())

    def verify(self, page: bytes, inventory: dict[str, str]) -> None:
        if inventory.pop("index.html") != hashlib.sha256(page).hexdigest() or inventory.keys() != assets(page):
            raise ValueError("Invalid release inventory")
        for key, digest in inventory.items():
            if hashlib.sha256(self.read(key)).hexdigest() != digest:
                raise ValueError(f"Invalid stored asset {key}")

    def publish(self, revision: str, source: str, site: Path | None, run: int = 0) -> None:
        if not REVISION.fullmatch(revision) or (site is not None and source != revision):
            raise ValueError("Expected the full release SHA and a matching deployment checkout")
        try:
            _, current = self.request(LIVE)
        except FileNotFoundError:
            condition = {"If-None-Match": "*"}
            previous = 0
        else:
            if not re.fullmatch(r'"[^"]+"', current.get("ETag", "")):
                raise ValueError("Missing or invalid live ETag")
            condition = {"If-Match": current["ETag"]}
            previous = int(current.get("X-Run", "0"))
        if run and run <= previous:
            raise RuntimeError("A newer or equal workflow run already published")

        prefix = f"releases/{revision}/"
        # A second export of the same commit may differ. Always restore the exact
        # verified bytes once the first release's inventory has been committed.
        try:
            receipt = self.read(prefix + "sha256.json")
        except FileNotFoundError:
            if site is None:
                raise
            receipt = None
            page = (site / "index.html").read_bytes()
        else:
            page = self.read(prefix + "index.html")
        if revision.encode() not in page:
            raise ValueError("Missing revision in the release page")
        if receipt is None:
            self.stage(prefix, site, page)
        else:
            self.verify(page, json.loads(receipt))

        # A unique marker prevents an A -> B -> A rollback from restoring the ETag
        # a concurrent publisher saw when it started. Never retry with a fresh ETag.
        marker = f"\n<!-- deployment {secrets.token_hex(16)} -->\n".encode()
        check_head(source)
        self.request(LIVE, page + marker, **condition, **{"X-Revision": revision, "X-Run": str(run or previous)})


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(required=True)
    deploy = commands.add_parser("deploy")
    deploy.add_argument("site", type=Path)
    deploy.add_argument("revision")
    rollback = commands.add_parser("rollback")
    rollback.set_defaults(site=None)
    rollback.add_argument("revision")
    args = parser.parse_args()
    if not REVISION.fullmatch(args.revision):
        parser.error("use a full, lowercase commit SHA")
    for name in ("PLAYTEST_ORIGIN", "PLAYTEST_DEPLOY_KEY"):
        if not os.getenv(name):
            parser.error(f"{name} is required")

    source = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    check_head(source)
    publisher = Publisher(os.environ["PLAYTEST_ORIGIN"], os.environ["PLAYTEST_DEPLOY_KEY"])
    publisher.publish(args.revision, source, args.site, int(os.getenv("GITHUB_RUN_NUMBER", "0")))
    print(f"Promoted verified release {args.revision}")


if __name__ == "__main__":
    main()
