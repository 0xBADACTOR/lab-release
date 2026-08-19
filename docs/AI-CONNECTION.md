# Connecting an AI assistant to the lab

The Lab Toolkit was built to be run *with* an AI agent (we use
[Hermes Agent](https://hermes-agent.nousresearch.com) — an open-source
terminal-native agent by Nous Research). This guide covers:

1. **what accounts you need (and who they're with)**
2. **the CHAT LINK** — a terminal chat window that talks to your agent
   (the "HERMES CHAT" menu option) — how the pipe actually works
3. **the MCP route** — your agent controls the lab's missions as tools
4. **the OPS window** — watching the agent work, live

---

## 1. Accounts — what you actually need

| What | Who with | Why | Cost |
|------|----------|-----|------|
| **Hermes Agent** | Nous Research — https://hermes-agent.nousresearch.com | the agent itself (runs on any Linux box/VPS) | free, open source |
| **An LLM provider** | one of: OpenRouter, Anthropic, OpenAI, Google, DeepSeek, xAI… (or Nous Portal) | the model brain behind the agent | free tiers + paid tiers; local models = $0 |
| **The remote host** | your VPS provider / spare PC (DigitalOcean, Hetzner, a home box…) | where Hermes runs 24/7 | a few $/mo |
| **SSH access** | your own Kali + the remote host | the tunnel that carries the chat link | free |
| **Tailscale** (optional) | tailscale.com | a private mesh network between your machines | free tier |
| **GitHub** (optional) | github.com | cloning the lab / publishing your own copy | free |

**The short version:** to run the full setup you need (a) a machine that runs
Hermes, (b) one LLM provider account with a key (or a Nous Portal
subscription), and (c) SSH from your Kali to that machine. Everything else is
free. No account is needed for the chat link itself — the link is just an
OpenAI-compatible HTTP endpoint with an arbitrary token.

---

## 2. The CHAT LINK (how HERMES CHAT works)

The pipe has three parts:

```
┌─────────────┐   reverse SSH tunnel    ┌──────────────────────┐
│  your Kali  │ ◄──────────────────────► │  the host running    │
│  lab-chat   │  kali:8645 → host:8645  │  Hermes Agent        │
└─────────────┘                          │  hermes proxy :8645  │
                                        └──────────────────────┘
```

### Step 1 — on the host (the machine running Hermes Agent)

```bash
# start Hermes' OpenAI-compatible proxy (any bearer token works;
# it attaches your real LLM credentials automatically)
hermes proxy start --host 127.0.0.1 --port 8645
```

### Step 2 — the tunnel (from the host, to your Kali)

```bash
# pushes the host's port 8645 through to your Kali's localhost
ssh -N -R 8645:127.0.0.1:8645 -o ServerAliveInterval=30 user@<your-kali-ip>
```

Now `http://127.0.0.1:8645` on your Kali **is** the proxy. Verify:

```bash
curl http://127.0.0.1:8645/v1/models        # → 200 + a model list
```

### Step 3 — the client

`lab-chat` (menu option **27 · HERMES CHAT**) already points at
`http://127.0.0.1:8645`. If your endpoint differs, edit the top of
`~/bin/lab-chat`:

```python
URL   = "http://127.0.0.1:8645/v1/chat/completions"   # your proxy
MODEL = "z-ai/glm-5.3"                                 # your model id
TOKEN = "shed-lab"                                     # any string
```

Type a message at `you ▸`, get the reply at `hermes ▸`. `/exit` leaves.

### Gotchas that WILL bite you

- **Python 403s:** plain `urllib`/`requests` calls get rejected by the proxy
  unless you send a real `User-Agent` header — `lab-chat` sets
  `hermes-chat/1.0 (security-shed; terminal)`. If you write your own client,
  do the same.
- **The model id** is whatever `/v1/models` returns on your proxy — the
  example above (`z-ai/glm-5.3`) is a Nous Portal model; yours will differ.
- **The tunnel dies** when the SSH drops. Keepalives help
  (`ServerAliveInterval=30`); re-run Step 2 to reconnect.
- **Proxy not on the default port?** the `--port` flag changes it — update
  `URL` in `lab-chat` to match.

---

## 3. The MCP route (agent drives the lab as tools)

Instead of chatting, your agent can **call the lab directly** — run missions,
check status, clean up — through [MCP](https://modelcontextprotocol.io)
(Model Context Protocol). Hermes Agent has a built-in MCP client: any server
you list in its config becomes first-class tools with the
`mcp_<server>_<tool>` naming.

### 3a. Point Hermes at the lab

In `~/.hermes/config.yaml` on the host:

```yaml
mcp_servers:
  lab:
    command: "python3"
    args: ["/home/user/bin/lab-mcp"]      # the lab's MCP server (below)
    timeout: 120
```

Restart Hermes. The lab's tools appear automatically (e.g.
`mcp_lab_status`, `mcp_lab_mission`).

### 3b. A reference `lab-mcp` server

A minimal stdio MCP server that exposes the lab's core actions (needs
`pip install mcp` on the host):

```python
#!/usr/bin/env python3
"""ShedLabs lab-mcp — lets an MCP agent drive the lab toolkit."""
import json, subprocess, sys
from mcp.server import Server
from mcp.types import Tool, TextContent

app = Server("shedlab")

@app.list_tools()
async def list_tools():
    return [
        Tool(name="status", description="lab status: sessions, menus, link",
             inputSchema={"type": "object", "properties": {}}),
        Tool(name="mission", description="run a guided lab mission by number (1-27)",
             inputSchema={"type": "object",
                          "properties": {"number": {"type": "integer"}},
                          "required": ["number"]}),
        Tool(name="clean", description="back to normal: kill listeners/tor/proxies",
             inputSchema={"type": "object", "properties": {}}),
        Tool(name="chat", description="send a message to the HERMES chat pipe",
             inputSchema={"type": "object",
                          "properties": {"message": {"type": "string"}},
                          "required": ["message"]}),
    ]

@app.call_tool()
async def call_tool(name: str, arguments: dict):
    if name == "status":
        out = subprocess.run(["bash", "-lc", "lab status 2>&1 | head -20"],
                             capture_output=True, text=True).stdout
    elif name == "mission":
        out = subprocess.run(["bash", "-lc", f"lab menu --run {arguments['number']} 2>&1 | head -30"],
                             capture_output=True, text=True).stdout
    elif name == "clean":
        out = subprocess.run(["bash", "-lc", "lab clean 2>&1 | tail -10"],
                             capture_output=True, text=True).stdout
    else:
        out = f"chat: {arguments.get('message', '')}"
    return [TextContent(type="text", text=out)]

def main():
    import anyio
    async def run():
        async with app.run_stdio():
            await anyio.sleep(3600 * 24 * 7)
    anyio.run(run)

if __name__ == "__main__":
    main()
```

The lab also exposes plain subcommands (`lab status`, `lab clean`, plus every
menu mission as `lab menu --run N`) so any agent — MCP or not — can script it
over SSH exactly like the OPS window does.

---

## 4. The OPS window — watch the agent work

Two helpers make agent work *visible* on the lab desktop:

```bash
ops-ensure            # opens the OPS terminal + stamps [AGENT CONNECTED]
ops-ensure bye        # stamps [AGENT DISCONNECTED] when you wrap up
ops_run "<command>"   # types the command into the OPS window, live,
                      # and returns the output to the agent
```

Route agent commands through `ops_run` and every keystroke plays out on
screen — camera-ready, no mystery. Menu option **26 · WATCH ME WORK** opens
the same window.

---

## 5. TL;DR

1. **Accounts:** Hermes Agent (free) + one LLM provider key (or Nous Portal)
   + the host machine. That's it.
2. **Chat:** `hermes proxy start` on the host → SSH `-R 8645` tunnel to the
   Kali → `lab-chat` (menu 27). Verified: `curl 127.0.0.1:8645/v1/models`.
3. **MCP:** list `lab-mcp` in Hermes' `mcp_servers` → agent gets
   `mcp_lab_*` tools.
4. **Visible:** `ops_run` types the agent's commands into the OPS window.
5. **Watch the UA:** Python clients need a real `User-Agent` or the proxy
   403s them.
