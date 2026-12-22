# Openference profiles

Openference is available alongside the existing Token Harbor configuration via
`of-claude`, `of-codex`, and `of-opencode`. The provider's OpenAI-compatible endpoint is
`https://api.openference.com/v1`; Claude Code uses the host without `/v1`.
See the [integration guides](https://openference.com/docs).

Create an API key in the Openference dashboard, then save it privately in
`~/.config/secrets/openference.key` (directory mode 700, file mode 600). Do
not put the key in this repository. After the links have been installed by the
bootstrap, run `of-claude`, `of-codex`, or `of-opencode`. The wrappers read the key for that
process and do not change the default provider.

In OpenCode, start `of-opencode` and use `/models` to select
`openference/DeepSeek-V4.1-Flash-1017-Free` or switch providers. Connect
OpenAI first with `/connect` and choose the appropriate OpenAI sign-in method.
The Openference key is available to that OpenCode process. To return to the
configured Token Harbor default, start `th-opencode`.

In Codex, `of-codex` selects Openference for that launch. To use OpenAI,
sign in with `codex login`, then start `codex -c model_provider=openai -m MODEL`,
replacing `MODEL` with an OpenAI model available to the account. Plain `codex`
uses the current Token Harbor configuration, so it is not the OpenAI switch.
Claude Code uses the Anthropic protocol; OpenAI is not configured as a direct
provider here. `of-claude` selects Openference and `th-claude` selects Token
Harbor.

The configured OpenCode model and the Codex and Claude wrapper default is
`DeepSeek-V4.1-Flash-1017-Free`, listed as free through 31 December 2026;
check the current catalog and account access before use. In OpenCode, select
it explicitly as described above.
According to Openference's free-model documentation, accounts without a plan
need at least $1 in credit balance to access free models. Free-model calls do
not consume that balance. Accounts on a plan do not need this extra balance.
For Codex or Claude Code, select another exact catalog name by setting
`OPENFERENCE_MODEL`, for example `OPENFERENCE_MODEL='GLM-5.3' of-codex`.
OpenCode's model picker only lists models configured for that provider.
Other models may incur charges. The free model requires streaming.

The provider renderer, secrets check, and shims steps of bootstrap are still
unfinished. The links step can install these wrappers; adding this profile
does not implement those pending steps. No live inference has been verified.
