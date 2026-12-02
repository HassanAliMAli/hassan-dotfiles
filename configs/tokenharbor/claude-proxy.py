#!/usr/bin/env python3
"""Loopback Anthropic-API alias proxy for Claude Desktop -> Token Harbor.

Claude Desktop's third-party gateway mode only accepts model IDs that look like
Anthropic models.  This proxy listens on loopback, rewrites a single alias
(default: claude-sonnet-5) to a Token Harbor model ID (default:
deepseek-v4.1-flash:free), and forwards the request to Token Harbor.

The API key is read from the protected key file on each request; it is never
written into this file or logged.
"""

from __future__ import annotations

import hmac
import http.client
import json
import os
import re
import signal
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

LISTEN_HOST = os.environ.get("TOKENHARBOR_PROXY_HOST", "127.0.0.1")
LISTEN_PORT = int(os.environ.get("TOKENHARBOR_PROXY_PORT", "8787"))
UPSTREAM_URL = os.environ.get("TOKENHARBOR_PROXY_UPSTREAM", "https://tokenharbor.ai")
TARGET_MODEL = os.environ.get("TOKENHARBOR_PROXY_TARGET_MODEL", "deepseek-v4.1-flash:free")
ALIAS_MODEL = os.environ.get("TOKENHARBOR_PROXY_ALIAS_MODEL", "claude-sonnet-5")
KEY_FILE = Path(
    os.environ.get("TOKENHARBOR_KEY_FILE", "~/.config/secrets/tokenharbor.key")
).expanduser()

ALIAS_RE = re.compile(rf"^{re.escape(ALIAS_MODEL)}(?:\[1m\])?$")
HOP_BY_HOP = {
    "connection",
    "keep-alive",
    "proxy-authenticate",
    "proxy-authorization",
    "te",
    "trailer",
    "transfer-encoding",
    "upgrade",
}
STRIPPED_REQUEST_HEADERS = HOP_BY_HOP | {
    "host",
    "content-length",
    "authorization",
    "x-api-key",
    "accept-encoding",
}

_upstream = urlsplit(UPSTREAM_URL)
UPSTREAM_SCHEME = _upstream.scheme or "https"
UPSTREAM_HOST = _upstream.hostname or "tokenharbor.ai"
UPSTREAM_PORT = _upstream.port or (443 if UPSTREAM_SCHEME == "https" else 80)
UPSTREAM_PREFIX = _upstream.path.rstrip("/")

_key_lock = threading.Lock()
_key_cache: tuple[int, str] | None = None


def read_key() -> str:
    """Return the Token Harbor key, cached by key-file mtime."""
    global _key_cache
    try:
        stat = KEY_FILE.stat()
    except OSError as exc:
        raise RuntimeError(f"Token Harbor key file is not readable: {KEY_FILE}") from exc

    with _key_lock:
        if _key_cache is not None and _key_cache[0] == stat.st_mtime_ns:
            return _key_cache[1]
        try:
            key = KEY_FILE.read_text(encoding="utf-8").strip()
        except OSError as exc:
            raise RuntimeError(f"Token Harbor key file is not readable: {KEY_FILE}") from exc
        if not key:
            raise RuntimeError(f"Token Harbor key file is empty: {KEY_FILE}")
        _key_cache = (stat.st_mtime_ns, key)
        return key


def rewrite_body(body: bytes, content_type: str) -> bytes:
    """Rewrite the configured alias to the target model, if present."""
    if not body or "application/json" not in content_type.lower():
        return body
    try:
        payload = json.loads(body)
    except (UnicodeDecodeError, json.JSONDecodeError):
        return body
    if not isinstance(payload, dict):
        return body
    model = payload.get("model")
    if isinstance(model, str) and ALIAS_RE.match(model.strip()):
        payload["model"] = TARGET_MODEL
        return json.dumps(payload, separators=(",", ":")).encode("utf-8")
    return body


class AliasProxyHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "TokenHarborAliasProxy/1.0"
    sys_version = ""

    def log_message(self, fmt: str, *args: object) -> None:
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))
        sys.stderr.flush()

    def do_GET(self) -> None:  # noqa: N802 (http.server API)
        if self.path == "/health":
            self._send_health()
            return
        self._proxy()

    def do_HEAD(self) -> None:  # noqa: N802
        self._proxy()

    def do_POST(self) -> None:  # noqa: N802
        self._proxy()

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(204)
        self.send_header("Content-Length", "0")
        self.send_header("Connection", "close")
        self.end_headers()
        self.close_connection = True

    def _send_health(self) -> None:
        try:
            read_key()
            key_readable = True
        except RuntimeError:
            key_readable = False
        body = json.dumps(
            {"ok": True, "key_readable": key_readable}, separators=(",", ":")
        ).encode("utf-8") + b"\n"
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(body)
        self.close_connection = True

    def _request_key(self) -> str:
        authorization = self.headers.get("Authorization", "")
        if authorization.lower().startswith("bearer "):
            return authorization[7:].strip()
        return self.headers.get("x-api-key", "").strip()

    def _proxy(self) -> None:
        try:
            key = read_key()
        except RuntimeError as exc:
            self._send_json_error(500, str(exc))
            return

        supplied = self._request_key()
        if not supplied or not hmac.compare_digest(supplied, key):
            self._send_json_error(401, "Unauthorized.")
            return

        content_length = self.headers.get("Content-Length")
        try:
            body = self.rfile.read(int(content_length)) if content_length else b""
        except (ValueError, OSError):
            self._send_json_error(400, "Invalid Content-Length.")
            return

        body = rewrite_body(body, self.headers.get("Content-Type", ""))

        headers: dict[str, str] = {}
        for name, value in self.headers.items():
            if name.lower() not in STRIPPED_REQUEST_HEADERS:
                headers[name] = value
        headers["Authorization"] = f"Bearer {key}"
        headers["Accept-Encoding"] = "identity"
        if body or self.command in {"POST", "PUT", "PATCH"}:
            headers["Content-Length"] = str(len(body))

        path = f"{UPSTREAM_PREFIX}{self.path}"
        connection: http.client.HTTPConnection | None = None
        try:
            if UPSTREAM_SCHEME == "https":
                connection = http.client.HTTPSConnection(
                    UPSTREAM_HOST, UPSTREAM_PORT, timeout=600
                )
            else:
                connection = http.client.HTTPConnection(
                    UPSTREAM_HOST, UPSTREAM_PORT, timeout=600
                )
            connection.request(self.command, path, body=body or None, headers=headers)
            response = connection.getresponse()
            self._relay(response)
        except (BrokenPipeError, ConnectionResetError):
            self.close_connection = True
        except Exception as exc:  # noqa: BLE001 - boundary: report a generic gateway error
            self.log_message("upstream error: %s", type(exc).__name__)
            try:
                self._send_json_error(502, "Token Harbor upstream request failed.")
            except (BrokenPipeError, ConnectionResetError):
                self.close_connection = True
        finally:
            if connection is not None:
                connection.close()

    def _relay(self, response: http.client.HTTPResponse) -> None:
        no_body = self.command == "HEAD" or response.status in (204, 304)
        self.send_response(response.status)
        for name, value in response.getheaders():
            lowered = name.lower()
            if lowered in HOP_BY_HOP or lowered in {"content-length", "connection"}:
                continue
            self.send_header(name, value)
        if no_body:
            self.send_header("Content-Length", "0")
        else:
            self.send_header("Transfer-Encoding", "chunked")
        self.send_header("Connection", "close")
        self.end_headers()
        self.close_connection = True

        if no_body:
            return

        try:
            while True:
                # read1() returns as soon as some bytes are available, which is
                # required for SSE streaming; read() can wait for a full buffer.
                chunk = response.read1(65536)
                if not chunk:
                    break
                self.wfile.write(f"{len(chunk):X}\r\n".encode("ascii"))
                self.wfile.write(chunk)
                self.wfile.write(b"\r\n")
                self.wfile.flush()
            self.wfile.write(b"0\r\n\r\n")
            self.wfile.flush()
        except (BrokenPipeError, ConnectionResetError):
            self.close_connection = True
        except Exception as exc:  # noqa: BLE001 - headers are already sent
            self.log_message("relay error: %s", type(exc).__name__)
            self.close_connection = True

    def _send_json_error(self, status: int, message: str) -> None:
        body = json.dumps({"error": message}, separators=(",", ":")).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(body)
        self.close_connection = True


class AliasProxyServer(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True


def main() -> int:
    server = AliasProxyServer((LISTEN_HOST, LISTEN_PORT), AliasProxyHandler)

    def stop(_signum: int, _frame: object) -> None:
        threading.Thread(target=server.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)

    print(
        f"TokenHarbor alias proxy listening on http://{LISTEN_HOST}:{LISTEN_PORT} "
        f"({ALIAS_MODEL} -> {TARGET_MODEL})",
        flush=True,
    )
    try:
        server.serve_forever()
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
