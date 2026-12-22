#!/usr/bin/env python3
"""Route Limelit's provider calls to the local LiteLLM proxy.

Limelit hardcodes https://api.anthropic.com and https://api.openai.com and has
no base-URL setting, but its Go HTTP client honours HTTPS_PROXY. This addon runs
inside mitmproxy, terminates Limelit's TLS, and re-issues each provider call as
plain HTTP to the loopback LiteLLM proxy, which serves 100MilionSeek on both the
Anthropic and the OpenAI wire protocols.

The Anthropic route needs more than a host rewrite, because neither side can
serve Anthropic's server-side web_search tool:

  * 100MilionSeek has no server-side search at all.
  * LiteLLM's interception can fake it, but it short-circuits a web-search-only
    request into a raw result dump, and it never attaches citations[] to the
    text block. Limelit reads citations only from that field, so it would store
    zero cited domains.

So this addon runs the search itself (Brave, the same provider LiteLLM is
configured with), hands the results to the model as prompt evidence, and
reports them back in the shape Limelit parses:

  request   web_search tool -> Brave search -> results appended to the prompt,
            tool removed, model retargeted to the 100MilionSeek alias
  response  the URLs actually fed to the model are attached as citations on the
            text block, and the query is reported as fan-out via a
            server_tool_use block

Nothing is invented: the citation list is exactly the search result set the
model was given, and the fan-out query is the query that was really run.

The API key Limelit sends is passed through untouched; this addon never reads,
logs or rewrites it.

Configuration is environment only, so the same file serves a test run and the
systemd unit:

  LIMELIT_ROUTE_LITELLM_HOST     default 127.0.0.1
  LIMELIT_ROUTE_LITELLM_PORT     default 8787
  LIMELIT_ROUTE_ANTHROPIC_MODEL  default claude-100milionseek
  LIMELIT_ROUTE_BRAVE_KEY        default ~/.config/secrets/brave.key
  LIMELIT_ROUTE_BRAVE_RESULTS    default 8
"""

import json
import logging
import os
import urllib.parse
import urllib.request

from mitmproxy import http

LITELLM_HOST = os.environ.get("LIMELIT_ROUTE_LITELLM_HOST", "127.0.0.1")
LITELLM_PORT = int(os.environ.get("LIMELIT_ROUTE_LITELLM_PORT", "8787"))
ANTHROPIC_MODEL = os.environ.get("LIMELIT_ROUTE_ANTHROPIC_MODEL", "claude-100milionseek")
BRAVE_KEY_FILE = os.path.expanduser(
    os.environ.get("LIMELIT_ROUTE_BRAVE_KEY", "~/.config/secrets/brave.key")
)
BRAVE_RESULTS = int(os.environ.get("LIMELIT_ROUTE_BRAVE_RESULTS", "8"))
BRAVE_URL = "https://api.search.brave.com/res/v1/web/search"

ANTHROPIC_HOST = "api.anthropic.com"
OPENAI_HOST = "api.openai.com"

log = logging.getLogger("limelit-llm-route")


def _brave_key():
    try:
        with open(BRAVE_KEY_FILE) as fh:
            return fh.read().strip()
    except OSError:
        return ""


def _brave_search(query):
    key = _brave_key()
    if not key:
        log.warning("no Brave key at %s; answering without search evidence", BRAVE_KEY_FILE)
        return []
    url = BRAVE_URL + "?" + urllib.parse.urlencode({"q": query, "count": BRAVE_RESULTS})
    req = urllib.request.Request(url, headers={
        "X-Subscription-Token": key,
        "Accept": "application/json",
    })
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            payload = json.load(resp)
    except Exception as exc:  # noqa: BLE001 - a failed search must not fail the answer
        log.warning("brave search failed: %s", exc)
        return []
    out = []
    for item in (payload.get("web") or {}).get("results") or []:
        u = item.get("url") or ""
        if u:
            out.append({
                "url": u,
                "title": item.get("title") or "",
                "snippet": item.get("description") or "",
            })
    return out


def _last_user_text(messages):
    for msg in reversed(messages):
        if isinstance(msg, dict) and msg.get("role") == "user":
            content = msg.get("content")
            if isinstance(content, str):
                return content
            if isinstance(content, list):
                parts = [c.get("text", "") for c in content
                         if isinstance(c, dict) and c.get("type") == "text"]
                return "\n".join(p for p in parts if p)
    return ""


def _is_web_search(tool):
    return isinstance(tool, dict) and str(tool.get("type", "")).startswith("web_search")


def request(flow: http.HTTPFlow) -> None:
    host = flow.request.pretty_host
    if host not in (ANTHROPIC_HOST, OPENAI_HOST):
        return

    if (host == ANTHROPIC_HOST and flow.request.method == "POST"
            and flow.request.path.endswith("/messages")):
        try:
            body = json.loads(flow.request.content or b"null")
        except (ValueError, TypeError):
            body = None

        if isinstance(body, dict):
            flow.metadata["limelit_route"] = "anthropic-messages"
            body["model"] = ANTHROPIC_MODEL
            tools = body.get("tools") or []
            if any(_is_web_search(t) for t in tools):
                query = _last_user_text(body.get("messages") or []).strip()
                results = _brave_search(query) if query else []
                flow.metadata["limelit_query"] = query
                flow.metadata["limelit_results"] = results
                # The model gets the evidence in the prompt instead of a tool
                # call it cannot make. Tools that are not web search are kept.
                body["tools"] = [t for t in tools if not _is_web_search(t)]
                if not body["tools"]:
                    body.pop("tools", None)
                if results:
                    evidence = "\n\n".join(
                        f"[{i}] {r['title']}\nURL: {r['url']}\n{r['snippet']}"
                        for i, r in enumerate(results, 1)
                    )
                    body["messages"] = list(body["messages"]) + [{
                        "role": "user",
                        "content": (
                            "Search results for the question above. Use them to answer, "
                            "and name the sources you rely on.\n\n" + evidence
                        ),
                    }]
                    log.info("grounded %r with %d results", query, len(results))
                else:
                    log.warning("no search results for %r", query)
            flow.request.content = json.dumps(body).encode()

    flow.request.scheme = "http"
    flow.request.host = LITELLM_HOST
    flow.request.port = LITELLM_PORT
    flow.request.headers["host"] = f"{LITELLM_HOST}:{LITELLM_PORT}"
    log.info("%s %s%s -> %s:%d", flow.request.method, host, flow.request.path,
             LITELLM_HOST, LITELLM_PORT)


def response(flow: http.HTTPFlow) -> None:
    if flow.metadata.get("limelit_route") != "anthropic-messages":
        return
    if flow.response is None or flow.response.status_code != 200:
        return
    if "json" not in flow.response.headers.get("content-type", ""):
        return

    results = flow.metadata.get("limelit_results") or []
    query = flow.metadata.get("limelit_query") or ""
    if not results:
        return

    try:
        payload = json.loads(flow.response.content)
    except (ValueError, TypeError):
        return
    if not isinstance(payload, dict) or not isinstance(payload.get("content"), list):
        return

    blocks = payload["content"]
    text_block = next((b for b in blocks
                       if isinstance(b, dict) and b.get("type") == "text"
                       and (b.get("text") or "").strip()), None)
    if text_block is None or text_block.get("citations"):
        return

    text_block["citations"] = [
        {"type": "web_search_result_location", "url": r["url"], "title": r["title"]}
        for r in results
    ]
    if query:
        blocks.insert(0, {
            "type": "server_tool_use",
            "id": "srvtoolu_brave",
            "name": "web_search",
            "input": {"query": query},
        })

    flow.response.content = json.dumps(payload).encode()
    flow.response.headers["content-length"] = str(len(flow.response.content))
    log.info("attached %d citations", len(results))
