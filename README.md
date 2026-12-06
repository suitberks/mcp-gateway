## mcp-gateway

The single public entry point for personal MCP servers: `https://mcp.kalutskii.com`.
A Caddy reverse proxy deployed on Dokploy; Traefik terminates TLS and forwards here.

---

### Sources

| Path | Server | What it exposes |
|---|---|---|
| `/telegram/mcp`, `/telegram/<code>/mcp` | Dokploy app `telegram` (`telegram-mcp-0fezvp`), fork `suitberks/telegram-mcp` branch `scopes` | Telegram scopes, read-only: `/telegram/mcp` is the catalog of every scope (`list_scopes`), `/telegram/<code>/mcp` serves one scope. Scopes live in the server's `scopes.toml` (a Dokploy file mount) |

Sources have no public domain of their own; they are reachable only through this gateway.

### Clients

| Client | How it authenticates | Local secret (macOS Keychain) |
|---|---|---|
| Claude Code | `Authorization: Bearer` via `headersHelper` | `mcp-gateway-claude-token` |
| Codex | `Authorization: Bearer` from `MCP_GATEWAY_CODEX_TOKEN` | `mcp-gateway-codex-token` |
| agy | `Authorization: Bearer` via `mcp-proxy` launcher | `mcp-gateway-agy-token` |
| ChatGPT | secret path `/<source>/<secret>/...`, e.g. `/telegram/<secret>/<code>/mcp` (no header support) | `mcp-gateway-chatgpt-secret` |

The gateway checks the client token, then calls the source with the source's own token.
Unknown paths, tokens and secrets all get `404`. To revoke a client, rotate its variable in Dokploy.

### Adding a source

1. Deploy the MCP server as a Dokploy app without a domain.
2. Add its upstream token to `.env.example` and to the Dokploy environment.
3. Add a block to `Caddyfile` next to the existing one, and a row to the tables above.
4. Run `just test`, then redeploy the gateway in Dokploy.

### Commands

```
just test       # build the image and check every route against a stand-in upstream
just validate   # validate the Caddyfile
just fmt        # format the Caddyfile
```
