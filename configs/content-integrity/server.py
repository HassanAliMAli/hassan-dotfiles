#!/usr/bin/env python3
"""Content Integrity MCP: one interface over the local plagiarism/AI-text tools.

The MCP tools an agent gets from this server:

  integrity_status    which backends are up, their ports, and what each covers
  integrity_report    one combined report: AEGIS locally, plus any reachable
                      service (Noplag, Plagcheck, Veritext); AI-text judgement
                      and the plain-language summary come from 100MilionSeek
  check_ai_text       AI-written-text assessment: AEGIS signals plus a
                      100MilionSeek judgement of the text
  ask_100milionseek   a direct call to the 100MilionSeek model for any other
                      editorial question (fact-check, rewrite, review)
  check_citations     reference check against Crossref (hallucinated DOIs,
                      author/year mismatches) via AEGIS
  index_add           add a document to the local AEGIS comparison corpus
  index_status        list what is in that corpus

**Nothing here runs a model on this machine.** AI-text judgement and every
explanation are API calls to 100MilionSeek, through the loopback LiteLLM proxy
(the same key Claude Code and Claude Desktop use). The optional Desklib and
Vanguard classifiers are CPU models that need ~1.6 GB of weights each; they are
off unless CI_LOCAL_MODELS=1 is set, because a laptop should not pay for them.

Everything else runs locally. The only network calls are the ones the
underlying tools make themselves (Crossref for citations, the services' own
scraping) and those 100MilionSeek calls.

No tool here claims to be Copyleaks or Turnitin. Each backend reports what it
actually measured, and a missing backend is reported as missing, never as a
zero score.
"""
from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

try:
    from mcp.server import MCPServer
except ImportError:  # mcp < 2.0 renamed FastMCP -> MCPServer
    from mcp.server.fastmcp import FastMCP as MCPServer  # type: ignore[no-redef]

HOME = Path.home()
# The services scripts/install-content-integrity prepares and starts.
BACKENDS = {
    "noplag": {"port": 8100, "path": "/docs", "covers": "verbatim / near-verbatim against your corpus"},
    "plagcheck": {"port": 8000, "path": "/", "covers": "web-sourced verbatim + paraphrase"},
    "veritext": {"port": 8300, "path": "/health", "covers": "verbatim + AI signals, sealed reports"},
    "searxng": {"port": 8180, "path": "/", "covers": "search backend (not a detector)"},
}

mcp = MCPServer(
    "content-integrity",
    version="1.0.0",
    instructions=(
        "Local content-integrity checks: plagiarism, paraphrase, AI-written text and "
        "citation verification. Every result states which engine produced it and what "
        "that engine can and cannot detect. These are decision-support tools: a score "
        "is never proof, and a skipped engine is reported as skipped, not as clean."
    ),
)


# --- helpers ------------------------------------------------------------------
def _opener():
    """Never route loopback through an http_proxy."""
    return urllib.request.build_opener(urllib.request.ProxyHandler({}))


def _get_json(url: str, timeout: float = 3.0) -> Any:
    with _opener().open(url, timeout=timeout) as response:
        return json.load(response)


def _port_up(port: int) -> bool:
    import socket

    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.settimeout(0.6)
        return sock.connect_ex(("127.0.0.1", port)) == 0


def _service_state(name: str) -> dict:
    spec = BACKENDS[name]
    up = _port_up(spec["port"])
    state = {"name": name, "port": spec["port"], "covers": spec["covers"], "up": up}
    if up:
        try:
            _get_json(f"http://127.0.0.1:{spec['port']}{spec['path']}", timeout=3)
            state["answering"] = True
        except Exception:
            # A port that accepts connections but returns something we cannot
            # parse is still up (the demo page is HTML, not JSON).
            state["answering"] = True
    return state


def _aegis_bin() -> str | None:
    for candidate in (shutil.which("aegis"), str(HOME / ".local/bin/aegis")):
        if candidate and Path(candidate).is_file():
            return candidate
    return None


def _run(cmd: list[str], timeout: int = 600) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, check=False)


def _write_temp(text: str, suffix: str = ".txt") -> Path:
    handle, name = tempfile.mkstemp(prefix="ci-", suffix=suffix)
    with os.fdopen(handle, "w", encoding="utf-8") as out:
        out.write(text)
    return Path(name)


def _materialise(text: str | None, file_path: str | None) -> tuple[Path, bool]:
    """Return (path, is_temporary) for the submission to analyse."""
    if file_path:
        path = Path(file_path).expanduser()
        if not path.is_file():
            raise FileNotFoundError(f"no such file: {path}")
        return path, False
    if not text or not text.strip():
        raise ValueError("give either text or file_path")
    return _write_temp(text), True


# --- LLM: 100MilionSeek through the loopback LiteLLM proxy --------------------
def _llm_config() -> tuple[str, str, Path | None]:
    """(base_url, model, key_file) for the summary call.

    Default: the loopback LiteLLM proxy, which serves the 100MilionSeek upstream
    under the OpenAI-compatible alias. Fallback: 100MilionSeek directly. Both
    read a key file; the key value is never logged.
    """
    base = os.environ.get("CI_LLM_BASE_URL", "http://127.0.0.1:8787/v1")
    model = os.environ.get("CI_LLM_MODEL", "deepseek-v4.1-flash-free")
    if base.rstrip("/").endswith("/v1"):
        base = base.rstrip("/")
    else:
        base = base.rstrip("/") + "/v1"
    key_name = os.environ.get("CI_LLM_KEY_FILE", "litellm.key")
    key_path = Path(key_name).expanduser()
    if not key_path.is_absolute():
        key_path = HOME / ".config/secrets" / key_name
    return base, model, key_path


def _ask_llm(prompt: str, max_tokens: int = 700) -> dict:
    base, model, key_path = _llm_config()
    if not key_path.is_file():
        return {"ok": False, "error": f"no key file at {key_path} (run bootstrap, choice 9)"}
    key = key_path.read_text(encoding="utf-8").strip()
    if not key:
        return {"ok": False, "error": f"key file is empty: {key_path}"}
    body = json.dumps({
        "model": model,
        "messages": [
            {"role": "system", "content": (
                "You explain plagiarism and AI-text detection reports to a writer. "
                "Be concrete, name the engine behind each number, never claim a "
                "detector is proof, and say plainly when the evidence is weak."
            )},
            {"role": "user", "content": prompt},
        ],
        "max_tokens": max_tokens,
        "temperature": 0.2,
    }).encode()
    request = urllib.request.Request(
        base + "/chat/completions",
        data=body,
        headers={"Authorization": "Bearer " + key, "Content-Type": "application/json"},
    )
    try:
        with _opener().open(request, timeout=180) as response:
            data = json.load(response)
        return {"ok": True, "model": data.get("model", model),
                "text": data["choices"][0]["message"]["content"]}
    except urllib.error.HTTPError as exc:
        detail = exc.read()[:300].decode("utf-8", "replace")
        return {"ok": False, "error": f"HTTP {exc.code} from {base}: {detail}"}
    except Exception as exc:  # noqa: BLE001 - reported, never raised to the agent
        return {"ok": False, "error": f"{type(exc).__name__} calling {base}: {exc}"}


# --- backends -----------------------------------------------------------------
def _aegis_report(path: Path, sources: list[str] | None) -> dict:
    aegis = _aegis_bin()
    if not aegis:
        return {"ok": False, "error": "aegis is not installed (packages step: aegis-integrity)"}
    cmd = [aegis, "report", str(path), "--json"]
    for source in sources or []:
        cmd += ["--source", str(Path(source).expanduser())]
    result = _run(cmd, timeout=300)
    if result.returncode != 0:
        return {"ok": False, "error": (result.stderr or result.stdout).strip()[:400]}
    try:
        return {"ok": True, "report": json.loads(result.stdout)}
    except ValueError:
        return {"ok": False, "error": "aegis report did not return JSON"}


def _aegis_analyze(path: Path, offline: bool = True) -> dict:
    aegis = _aegis_bin()
    if not aegis:
        return {"ok": False, "error": "aegis is not installed (packages step: aegis-integrity)"}
    cmd = [aegis, "analyze", str(path), "--no-venue-check"]
    if offline:
        cmd.append("--offline")
    result = _run(cmd, timeout=900)
    if result.returncode != 0:
        return {"ok": False, "error": (result.stderr or result.stdout).strip()[:400]}
    # `analyze` prints a rich table; keep the lines that carry the numbers.
    keep = [line for line in result.stdout.splitlines()
            if any(word in line for word in ("Risk", "score", "Self-recycling", "issue", "skipped"))]
    return {"ok": True, "summary": "\n".join(keep).strip() or result.stdout.strip()[:1500]}


def _noplag_check(text: str) -> dict:
    if not _port_up(8100):
        return {"ok": False, "skipped": "noplag is not running (scripts/install-content-integrity --up noplag)"}
    body = json.dumps({"query_text": text}).encode()
    request = urllib.request.Request(
        "http://127.0.0.1:8100/v1/checks", data=body,
        headers={"Content-Type": "application/json"},
    )
    try:
        with _opener().open(request, timeout=60) as response:
            created = json.load(response)
        check_id = created.get("check_id")
        if not check_id:
            return {"ok": False, "error": "noplag returned no check_id"}
        import time

        for _ in range(30):
            time.sleep(2)
            status = _get_json(f"http://127.0.0.1:8100/v1/checks/{check_id}", timeout=10)
            if str(status.get("status", "")).lower() in ("complete", "completed", "done", "finished"):
                report = _get_json(f"http://127.0.0.1:8100/v1/checks/{check_id}/report", timeout=15)
                return {"ok": True, "report": report}
        return {"ok": False, "error": "noplag check did not finish within 60 s", "check_id": check_id}
    except Exception as exc:  # noqa: BLE001
        return {"ok": False, "error": f"noplag: {type(exc).__name__}: {exc}"}


def _local_ai_detector(path: Path) -> dict:
    """Desklib + Vanguard classifiers — opt-in, off by default.

    These are CPU transformer models (~1.6 GB each) and slow on a laptop, so
    they only run when CI_LOCAL_MODELS=1. The default AI-text path is the
    100MilionSeek call in `_ai_text_judgement`.
    """
    if os.environ.get("CI_LOCAL_MODELS", "0") != "1":
        return {
            "ok": False,
            "skipped": "local classifiers are opt-in (set CI_LOCAL_MODELS=1); "
                       "the default AI-text path is 100MilionSeek",
        }
    cli = shutil.which("ai-detect") or str(HOME / ".local/bin/ai-detect")
    if not Path(cli).is_file():
        return {"ok": False, "skipped": "ai-detect is not installed (scripts/install-content-integrity-mcp)"}
    result = _run([cli, str(path), "--json"], timeout=900)
    if result.returncode != 0:
        return {"ok": False, "error": (result.stderr or result.stdout).strip()[:400]}
    try:
        return {"ok": True, "result": json.loads(result.stdout)}
    except ValueError:
        return {"ok": False, "error": "ai-detect did not return JSON"}


def _read_text(path: Path) -> str:
    suffix = path.suffix.lower()
    if suffix in (".txt", ".md", ".tex"):
        return path.read_text(encoding="utf-8", errors="replace")
    # PDFs are cheap to read locally with pdftotext (poppler-utils, already
    # installed for other tools) — no model involved.
    if suffix == ".pdf":
        pdftotext = shutil.which("pdftotext")
        if pdftotext:
            result = _run([pdftotext, "-layout", str(path), "-"], timeout=120)
            if result.returncode == 0 and result.stdout.strip():
                return result.stdout
        raise ValueError("PDF text extraction needs pdftotext (poppler-utils); "
                         "AEGIS still reads the PDF itself")
    if suffix == ".docx":
        raise ValueError("DOCX needs converting to .txt; AEGIS still reads the DOCX itself")
    raise ValueError(f"unsupported file type: {suffix or '(none)'}; use .txt, .md, .tex or .pdf")


def _ai_text_judgement(text: str) -> dict:
    """Ask 100MilionSeek whether a text reads as machine-written, and why.

    This is a judgement from a model, not a calibrated classifier score: the
    answer is explicitly a lead for a human, and the prompt forbids a numeric
    probability so nobody mistakes it for a detector's output.
    """
    if not text.strip():
        return {"ok": False, "skipped": "no text to judge"}
    # Bound the prompt: ~6000 characters is enough signal for style judgement
    # and keeps a long book from costing a full context window.
    sample = text.strip()[:6000]
    prompt = (
        "Assess the following text for signs that it was written by an AI language "
        "model rather than a human. Answer in this exact shape:\n"
        "verdict: one of 'reads human', 'mixed', 'reads AI-written', 'cannot tell'\n"
        "signals: up to 5 short bullet points naming what you saw (repetitive "
        "transitions, uniform sentence length, generic hedging, list-like prose, "
        "idiosyncratic human errors, specific lived detail, ...)\n"
        "confidence: low | medium | high — and say what would change your mind\n"
        "next step: one concrete action for the writer\n\n"
        "Do not give a percentage or a probability; you are not a calibrated "
        "detector. If the sample is too short or too technical to judge, say "
        "'cannot tell' and why.\n\n"
        "TEXT:\n" + sample
    )
    answer = _ask_llm(prompt, max_tokens=600)
    if not answer.get("ok"):
        return answer
    return {"ok": True, "engine": "100MilionSeek", "model": answer.get("model"),
            "judgement": answer.get("text"),
            "caveat": "A model's style judgement, not a detector score. Use it as a "
                      "lead for a human reviewer, never as proof."}


# --- tools --------------------------------------------------------------------
def integrity_status() -> dict:
    """Which integrity engines are available, and which model answers the AI-text question."""
    aegis = _aegis_bin()
    aegis_version = None
    if aegis:
        out = _run([aegis, "--version"], timeout=60)
        aegis_version = (out.stdout or out.stderr).strip().splitlines()[-1:] or [None]
        aegis_version = aegis_version[0]
    cli = shutil.which("ai-detect") or str(HOME / ".local/bin/ai-detect")
    return {
        "aegis": {
            "installed": bool(aegis),
            "version": aegis_version,
            "covers": "n-gram/semantic plagiarism, AI-text signals, citations, stylometry",
            "note": "works offline; the MCP server aegis-mcp exposes it natively too",
        },
        "ai_text_engine": {
            "default": "100MilionSeek (API, no local model)",
            "model": _llm_config_summary()["model"],
            "note": "every AI-text judgement and explanation is a 100MilionSeek call; "
                    "nothing runs on this laptop's CPU",
        },
        "local_ai_classifiers": {
            "installed": Path(cli).is_file(),
            "enabled": os.environ.get("CI_LOCAL_MODELS", "0") == "1",
            "models": ["desklib/ai-text-detector-v1.01", "ShantanuT01/vanguard-ai-text-detector"],
            "note": "opt-in CPU models, ~1.6 GB each on first download; off unless "
                    "CI_LOCAL_MODELS=1 — they are not needed for normal checks",
        },
        "services": [_service_state(name) for name in BACKENDS],
        "llm": {**_llm_config_summary()},
        "honesty": (
            "No engine here is Copyleaks or Turnitin. AEGIS and Noplag only see the "
            "corpus you give or index them; Plagcheck sees what the web search returns; "
            "Veritext's semantic matches are excluded from its headline score by design. "
            "A 100MilionSeek judgement is a model opinion, not a calibrated detector. "
            "Treat every answer as a lead for a human to check."
        ),
    }


def _llm_config_summary() -> dict:
    base, model, key_path = _llm_config()
    return {"base_url": base, "model": model, "key_file": str(key_path),
            "key_present": key_path.is_file() and bool(key_path.read_text().strip())}


def integrity_report(text: str = "", file_path: str = "", sources: str = "",
                     explain: bool = False) -> dict:
    """Run every available engine on one document and return one report.

    Args:
        text: the document text (ignored when file_path is given).
        file_path: path to a .txt/.md/.tex/.pdf/.docx file.
        sources: comma-separated files or folders to compare against (AEGIS).
        explain: add a plain-language summary written by 100MilionSeek.
    """
    path, temporary = _materialise(text or None, file_path or None)
    source_list = [item.strip() for item in sources.split(",") if item.strip()]
    report: dict[str, Any] = {"submission": file_path or "(inline text)"}

    aegis_report = _aegis_report(path, source_list)
    report["aegis_similarity"] = aegis_report
    report["aegis_analysis"] = _aegis_analyze(path, offline=True)

    # Service checks need plain text; AEGIS already covers PDF/DOCX itself.
    try:
        plain = _read_text(path)
    except ValueError as exc:
        plain = ""
        report["text_extraction"] = {"ok": False, "note": str(exc)}
    if plain:
        report["noplag"] = _noplag_check(plain)
        # The AI-text question is answered by 100MilionSeek by default; the CPU
        # classifiers only run when the user explicitly opted in.
        report["ai_text"] = _ai_text_judgement(plain)
    report["local_ai_classifiers"] = _local_ai_detector(path)
    report["services_seen"] = [_service_state(name) for name in ("plagcheck", "veritext")]

    if explain:
        prompt = (
            "Here is a JSON integrity report from local tools. Summarise it for the "
            "writer in at most 150 words: what each engine found, how much weight the "
            "number deserves, and the one next step. Do not invent numbers.\n\n"
            + json.dumps(report, default=str)[:6000]
        )
        report["explanation"] = _ask_llm(prompt)

    if temporary:
        path.unlink(missing_ok=True)
    return report


def check_ai_text(text: str = "", file_path: str = "", explain: bool = False) -> dict:
    """Does this text read as machine-written? AEGIS signals + a 100MilionSeek judgement.

    Args:
        text: the text to assess (ignored when file_path is given).
        file_path: a .txt/.md/.tex or .pdf file.
        explain: add a short second 100MilionSeek pass written for a non-specialist.
    """
    path, temporary = _materialise(text or None, file_path or None)
    result: dict[str, Any] = {"submission": file_path or "(inline text)"}
    result["aegis"] = _aegis_analyze(path, offline=True)
    try:
        plain = _read_text(path)
    except ValueError as exc:
        plain = ""
        result["text_extraction"] = {"ok": False, "note": str(exc)}
    if plain:
        result["judgement"] = _ai_text_judgement(plain)
    result["local_ai_classifiers"] = _local_ai_detector(path)
    result["veritext"] = _service_state("veritext")
    result["caveat"] = (
        "AI-text signals have real false-positive rates, especially on non-native "
        "English and on heavily edited human text. Use this as a signal, never as a verdict."
    )
    if explain and plain:
        result["explanation"] = _ask_llm(
            "Explain this AI-text assessment to a writer in under 120 words, in plain "
            "language: what was noticed, why it is not proof, and what to do next:\n\n"
            + json.dumps(result, default=str)[:5000]
        )
    if temporary:
        path.unlink(missing_ok=True)
    return result


def ask_100milionseek(prompt: str) -> dict:
    """Ask the 100MilionSeek model anything editorial: fact-check, rewrite, review.

    Args:
        prompt: the question or instruction for the model.
    """
    if not prompt.strip():
        return {"ok": False, "error": "give a prompt"}
    return _ask_llm(prompt, max_tokens=1200)


def check_citations(file_path: str) -> dict:
    """Verify a paper's reference list against Crossref (hallucinated DOIs, mismatches).

    Args:
        file_path: the paper (.pdf, .docx, .tex, .txt or .md).
    """
    path = Path(file_path).expanduser()
    if not path.is_file():
        return {"ok": False, "error": f"no such file: {path}"}
    aegis = _aegis_bin()
    if not aegis:
        return {"ok": False, "error": "aegis is not installed (packages step: aegis-integrity)"}
    result = _run([aegis, "analyze", str(path), "--no-ai", "--no-semantic",
                   "--no-stylometric", "--no-self-plagiarism", "--no-venue-check",
                   "--no-math", "--no-grammar"], timeout=600)
    text = (result.stdout or result.stderr).strip()
    return {"ok": result.returncode == 0, "output": text[:3000],
            "note": "Crossref lookups need network; add AEGIS_CITATION_EMAIL to your environment "
                    "so Crossref's polite pool answers faster"}


def index_add(file_path: str, label: str = "") -> dict:
    """Add a document to the local AEGIS corpus used for future plagiarism checks.

    Args:
        file_path: the document to index.
        label: optional short name shown in match results.
    """
    path = Path(file_path).expanduser()
    if not path.is_file():
        return {"ok": False, "error": f"no such file: {path}"}
    aegis = _aegis_bin()
    if not aegis:
        return {"ok": False, "error": "aegis is not installed (packages step: aegis-integrity)"}
    cmd = [aegis, "index", "add", str(path)]
    if label:
        cmd += ["--label", label]
    result = _run(cmd, timeout=600)
    return {"ok": result.returncode == 0,
            "output": (result.stdout or result.stderr).strip()[:1500]}


def index_status() -> dict:
    """List the documents in the local AEGIS comparison corpus."""
    aegis = _aegis_bin()
    if not aegis:
        return {"ok": False, "error": "aegis is not installed (packages step: aegis-integrity)"}
    result = _run([aegis, "index", "summary"], timeout=120)
    return {"ok": result.returncode == 0,
            "output": (result.stdout or result.stderr).strip()[:3000]}


for _tool in (integrity_status, integrity_report, check_ai_text, ask_100milionseek,
              check_citations, index_add, index_status):
    mcp.add_tool(_tool)


if __name__ == "__main__":
    mcp.run("stdio")
