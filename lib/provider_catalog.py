"""Shared provider catalog: validation, rendering, and generated command data.

This module is the single implementation of the provider rules used by
``scripts/providers``, ``configs/provider-switch/bin/provider-switch``, and
``configs/provider-switch/bin/official-agents``. It reads no secrets; key
values are only ever handled by the caller that needs to send them.
"""

from __future__ import annotations

import json
import os
import re
import shutil
import tempfile
import time
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "providers" / "catalog.toml"

OFFICIAL_AGENTS = ("claude", "codex", "opencode", "qwen", "commandcode", "mimo", "gemini")
PROVIDER_AGENTS = ("claude", "codex", "opencode", "qwen", "commandcode", "mimo")

AGENT_PATHS = {
    "claude": ".claude/settings.json",
    "codex": ".codex/config.toml",
    "opencode": ".config/opencode/opencode.json",
    "qwen": ".qwen/settings.json",
    "commandcode": ".commandcode/config.json",
    "mimo": ".config/mimocode/mimocode.json",
    "gemini": ".gemini/settings.json",
}

RESERVED_IDS = {"default", "official", "openai", "provider-switch", "hdf", "none"}
ID_RE = re.compile(r"^[a-z][a-z0-9-]{0,31}$")
KEY_FILE_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*$")
ENV_KEY_RE = re.compile(r"^[A-Z][A-Z0-9_]*$")
MODEL_RE = re.compile(r"^\S+$")

CONTEXT_MIN = 1024
CONTEXT_MAX = 10_000_000

REQUIRED_FIELDS = {"name", "openai_base_url", "key_file", "env_key", "model", "context"}
OPTIONAL_FIELDS = {"anthropic_base_url", "claude_model", "claude_key_file"}
ALLOWED_FIELDS = REQUIRED_FIELDS | OPTIONAL_FIELDS

DEFAULT_HEADER = (
    "# Provider registry: source of truth for provider commands.\n"
    "# Add entries with: python3 scripts/providers add\n"
)


class ProviderError(ValueError):
    """A catalog entry or provider operation is invalid."""


def _validate_url(provider_id: str, field: str, value: object) -> str:
    if not isinstance(value, str) or not value.startswith(("http://", "https://")):
        raise ProviderError(f"{provider_id}: {field} must be an http(s) URL")
    if any(char.isspace() for char in value):
        raise ProviderError(f"{provider_id}: {field} must not contain whitespace")
    return value


def _validate_text(provider_id: str, field: str, value: object) -> str:
    if not isinstance(value, str) or not value.strip():
        raise ProviderError(f"{provider_id}: {field} must be a non-empty string")
    if any(char in value for char in "\r\n\t"):
        raise ProviderError(f"{provider_id}: {field} must be a single line")
    return value.strip()


def validate_provider(provider_id: str, spec: dict) -> dict:
    """Return a normalized copy of one provider entry or raise ProviderError."""
    if not isinstance(provider_id, str) or not ID_RE.match(provider_id):
        raise ProviderError(f"invalid provider id: {provider_id!r}")
    if provider_id in RESERVED_IDS:
        raise ProviderError(f"reserved provider id: {provider_id}")
    if not isinstance(spec, dict):
        raise ProviderError(f"{provider_id}: entry must be a table")

    unknown = set(spec) - ALLOWED_FIELDS
    if unknown:
        raise ProviderError(f"{provider_id}: unknown field(s): {', '.join(sorted(unknown))}")
    missing = REQUIRED_FIELDS - set(spec)
    if missing:
        raise ProviderError(f"{provider_id}: missing field(s): {', '.join(sorted(missing))}")

    normalized: dict = {"name": _validate_text(provider_id, "name", spec["name"])}
    if "anthropic_base_url" in spec:
        normalized["anthropic_base_url"] = _validate_url(
            provider_id, "anthropic_base_url", spec["anthropic_base_url"]
        )
    normalized["openai_base_url"] = _validate_url(
        provider_id, "openai_base_url", spec["openai_base_url"]
    )

    key_file = spec["key_file"]
    if (
        not isinstance(key_file, str)
        or not KEY_FILE_RE.match(key_file)
        or "/" in key_file
        or "\\" in key_file
    ):
        raise ProviderError(f"{provider_id}: key_file must be a bare file name")
    normalized["key_file"] = key_file

    env_key = spec["env_key"]
    if not isinstance(env_key, str) or not ENV_KEY_RE.match(env_key):
        raise ProviderError(f"{provider_id}: env_key must match {ENV_KEY_RE.pattern}")
    normalized["env_key"] = env_key

    model = spec["model"]
    if not isinstance(model, str) or not MODEL_RE.match(model):
        raise ProviderError(f"{provider_id}: model must be a non-empty model id")
    normalized["model"] = model

    if "claude_model" in spec:
        claude_model = spec["claude_model"]
        if not isinstance(claude_model, str) or not MODEL_RE.match(claude_model):
            raise ProviderError(f"{provider_id}: claude_model must be a non-empty model id")
        normalized["claude_model"] = claude_model

    if "claude_key_file" in spec:
        claude_key_file = spec["claude_key_file"]
        if (
            not isinstance(claude_key_file, str)
            or not KEY_FILE_RE.match(claude_key_file)
            or "/" in claude_key_file
            or "\\" in claude_key_file
        ):
            raise ProviderError(f"{provider_id}: claude_key_file must be a bare file name")
        normalized["claude_key_file"] = claude_key_file

    context = spec["context"]
    if isinstance(context, bool) or not isinstance(context, int) or not (
        CONTEXT_MIN <= context <= CONTEXT_MAX
    ):
        raise ProviderError(
            f"{provider_id}: context must be an integer between {CONTEXT_MIN} and {CONTEXT_MAX}"
        )
    normalized["context"] = context

    return normalized


def load_catalog(path: Path | None = None) -> dict[str, dict]:
    """Load and validate the catalog, preserving file order."""
    target = Path(path) if path is not None else CATALOG
    try:
        with target.open("rb") as handle:
            raw = tomllib.load(handle)
    except FileNotFoundError as exc:
        raise ProviderError(f"catalog not found: {target}") from exc
    except tomllib.TOMLDecodeError as exc:
        raise ProviderError(f"catalog is not valid TOML: {exc}") from exc

    unknown = set(raw) - {"providers"}
    if unknown:
        raise ProviderError(f"catalog: unknown top-level key(s): {', '.join(sorted(unknown))}")

    entries = raw.get("providers")
    if not isinstance(entries, dict) or not entries:
        raise ProviderError("catalog: missing non-empty [providers] table")

    providers: dict[str, dict] = {}
    seen_env: dict[str, str] = {}
    for provider_id, spec in entries.items():
        normalized = validate_provider(provider_id, spec)
        env_key = normalized["env_key"]
        if env_key in seen_env:
            raise ProviderError(
                f"duplicate env_key {env_key}: {seen_env[env_key]} and {provider_id}"
            )
        seen_env[env_key] = provider_id
        providers[provider_id] = normalized
    return providers


def key_path(spec: dict) -> Path:
    """The only supported location for a provider key."""
    return Path.home() / ".config" / "secrets" / spec["key_file"]


def agent_path(agent: str) -> Path:
    """The live settings file for an agent."""
    try:
        relative = AGENT_PATHS[agent]
    except KeyError as exc:
        raise ProviderError(f"unknown agent: {agent}") from exc
    return Path.home() / relative


def atomic_write(
    path: Path,
    text: str,
    *,
    mode: int | None = None,
    backup: bool = True,
) -> Path | None:
    """Write text atomically, preserving mode and backing up existing content."""
    target = Path(path)
    target.parent.mkdir(parents=True, exist_ok=True)

    existing_mode = None
    if target.exists():
        existing_mode = target.stat().st_mode & 0o777
        if target.read_text(encoding="utf-8") == text:
            if mode is not None and existing_mode != mode:
                os.chmod(target, mode)
            return None

    saved = None
    if target.exists() and backup:
        saved = target.with_name(target.name + ".bak." + time.strftime("%Y%m%d-%H%M%S"))
        while saved.exists():
            saved = saved.with_name(saved.name + ".1")
        shutil.copy2(target, saved)
        os.chmod(saved, 0o600)

    final_mode = mode if mode is not None else (existing_mode if existing_mode is not None else 0o644)
    fd, temporary = tempfile.mkstemp(prefix=".provider-catalog-", dir=target.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(text)
            handle.flush()
            os.fsync(handle.fileno())
        os.chmod(temporary, final_mode)
        os.replace(temporary, target)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)
    return saved


def _catalog_header(path: Path | None = None) -> str:
    """Preserve comment lines that precede the first provider table."""
    target = Path(path) if path is not None else CATALOG
    try:
        text = target.read_text(encoding="utf-8")
    except FileNotFoundError:
        return DEFAULT_HEADER
    header: list[str] = []
    for line in text.splitlines():
        if line.startswith("[") or line.strip():
            break
        header.append(line)
    while header and not header[-1].strip():
        header.pop()
    return "".join(line + "\n" for line in header)


def render_catalog(providers: dict[str, dict], path: Path | None = None) -> str:
    """Render providers as the canonical catalog file text."""
    blocks = []
    for provider_id, spec in providers.items():
        lines = [f"[providers.{provider_id}]"]
        lines.append(f"name = {json.dumps(spec['name'], ensure_ascii=False)}")
        if "anthropic_base_url" in spec:
            lines.append(
                f"anthropic_base_url = {json.dumps(spec['anthropic_base_url'], ensure_ascii=False)}"
            )
        lines.append(f"openai_base_url = {json.dumps(spec['openai_base_url'], ensure_ascii=False)}")
        lines.append(f"key_file = {json.dumps(spec['key_file'], ensure_ascii=False)}")
        lines.append(f"env_key = {json.dumps(spec['env_key'], ensure_ascii=False)}")
        lines.append(f"model = {json.dumps(spec['model'], ensure_ascii=False)}")
        if "claude_model" in spec:
            lines.append(f"claude_model = {json.dumps(spec['claude_model'], ensure_ascii=False)}")
        if "claude_key_file" in spec:
            lines.append(
                f"claude_key_file = {json.dumps(spec['claude_key_file'], ensure_ascii=False)}"
            )
        lines.append(f"context = {spec['context']}")
        blocks.append("\n".join(lines))
    header = _catalog_header(path)
    body = "\n\n".join(blocks) + "\n"
    if not header:
        return body
    return header if header.endswith("\n\n") else header + "\n" + body


def link_rows(providers: dict[str, dict]) -> list[tuple[str, str]]:
    """Every generated `source<TAB>target` row for manifest/links.tsv."""
    rows: list[tuple[str, str]] = []
    for provider_id, spec in providers.items():
        for agent in PROVIDER_AGENTS:
            # `<provider>-claude` can only work when the provider speaks the
            # Anthropic API. Generating it anyway creates a command that always
            # fails with "no anthropic_base_url".
            if agent == "claude" and not spec.get("anthropic_base_url"):
                continue
            rows.append(
                (
                    "configs/provider-switch/bin/provider-switch",
                    f"~/.local/bin/{provider_id}-{agent}",
                )
            )
    for agent in OFFICIAL_AGENTS + ("all",):
        rows.append(
            (
                "configs/provider-switch/bin/official-agents",
                f"~/.local/bin/default-{agent}",
            )
        )
    return rows


def desired_commands(providers: dict[str, dict]) -> set[str]:
    """Basenames that generated command links are allowed to own.

    Includes the legacy hand-maintained commands so a caller that only has this
    function cannot prune links the repo still ships.
    """
    return {row[1].rsplit("/", 1)[-1] for row in link_rows(providers)} | {
        f"default-{agent}" for agent in OFFICIAL_AGENTS
    } | {"default-all", "provider-switch", "official-agent", "official-all",
         "openai-codex"}


def env_map_text(providers: dict[str, dict]) -> str:
    """The private env map: `ENV_KEY<TAB>absolute key path` per provider."""
    return "".join(
        f"{spec['env_key']}\t{key_path(spec)}\n" for spec in providers.values()
    )
