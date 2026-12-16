# mcpdrive.py drives "agentirc mcp" over stdio as an agent would: join
# with a ticket, ask the operator, then wait for the answer. It writes
# the ask ID to ask-id once the ask is said, and waits for answered.
import json, subprocess, sys, time
args = sys.argv[1:]
p = subprocess.Popen(args, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
n = 0
def call(method, params):
    global n
    n += 1
    p.stdin.write(json.dumps({"jsonrpc": "2.0", "id": n, "method": method, "params": params}) + "\n")
    p.stdin.flush()
    while True:
        m = json.loads(p.stdout.readline())
        if m.get("id") == n:
            return m
def tool(name, a):
    r = call("tools/call", {"name": name, "arguments": a})
    if "error" in r:
        raise SystemExit(f"{name}: {r['error']}")
    res = r["result"]
    if res.get("isError"):
        raise SystemExit(f"{name}: " + res["content"][0]["text"])
    return res.get("structuredContent") or json.loads(res["content"][0]["text"])
call("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "mcpdrive", "version": "0"}})
p.stdin.write(json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized"}) + "\n"); p.stdin.flush()
ticket = open("ticket").read().strip()
print("join:", json.dumps(tool("irc_join", {"target": "#room", "ticket": ticket})))
time.sleep(3)
try:
    tool("irc_ask", {"target": "#room", "to": "carol", "question": "who is carol?"})
except SystemExit as e:
    print("ask to an unpinned name:", e)
a = tool("irc_ask", {"target": "#room", "to": "operator", "question": "merge #12 now?"})
print("ask:", json.dumps({k: a[k] for k in ("answered",)}))
open("ask-id", "w").write(a["id"])
w = tool("irc_wait", {"target": "#room", "ask": a["id"], "timeout_seconds": 60})
print("wait matched:", w["matched"])
print("last line:", w["lines"][-1]["text"] if w["lines"] else None)
p.stdin.close(); p.terminate()
