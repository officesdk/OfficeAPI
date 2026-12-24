"""Start an unpacked .mcpb the way an MCPB host does (manifest mcp_config + user_config
substitution), then: initialize, tools/list, capabilities, edit_open(family=slide), edit_outline, edit_close.

usage: python3 -I bundle_drive.py <unpacked dir> <workspace dir> [api_key]
"""
import atexit, json, os, re, subprocess, sys, threading, time

sys.stdout.reconfigure(encoding="utf-8")
WINDOWS = sys.platform == "win32"

root, workspace = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
api_key = sys.argv[3] if len(sys.argv) > 3 else None
m = json.load(open(os.path.join(root, "manifest.json"), encoding="utf-8"))
cfg = dict(m["server"]["mcp_config"])
ov = cfg.pop("platform_overrides", {}).get(sys.platform, {})
cfg.update({k: v for k, v in ov.items() if k != "env"})
cfg["env"] = {**cfg.get("env", {}), **ov.get("env", {})}
user = {k: v.get("default") for k, v in m.get("user_config", {}).items() if "default" in v}
user["workspace"] = workspace
if api_key is not None:
    user["api_key"] = api_key
var = {"__dirname": root, "HOME": os.path.expanduser("~"), **{f"user_config.{k}": str(v) for k, v in user.items()}}
sub = lambda s: re.sub(r"\$\{([^}]+)\}", lambda x: var.get(x.group(1), x.group(0)), s)
cmd = [sub(cfg["command"])] + [sub(a) for a in cfg.get("args", [])]
if WINDOWS:
    keep = ("PATH", "SYSTEMROOT", "SYSTEMDRIVE", "PROCESSOR_ARCHITECTURE", "USERNAME", "USERPROFILE",
            "LOCALAPPDATA", "APPDATA", "TEMP", "TMP")
    env = {k: os.environ[k] for k in keep if k in os.environ}
else:
    env = {"PATH": "/usr/bin:/bin", "HOME": os.environ["HOME"], "TMPDIR": os.environ.get("TMPDIR", "/tmp")}
for k in ("OFFICEAPI_CONFIG_DIR", "OFFICEAPI_LICENSE_FILE"):  # test-only licence, never in the bundle
    if k in os.environ:
        env[k] = os.environ[k]
env.update({k: sub(v) for k, v in cfg["env"].items()})
shown = {k: ("<empty>" if v == "" else "<set>") if k == "OFFICEAPI_API_KEY" else v for k, v in env.items()}
print("CMD", cmd)
print("ENV", shown)
cwd = os.path.join(os.environ["SYSTEMROOT"], "System32") if WINDOWS else "/"
p = subprocess.Popen(cmd, cwd=cwd, env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE)
atexit.register(p.kill)
watchdog = threading.Timer(300, p.kill)  # a hung server fails the test instead of blocking it
watchdog.daemon = True
watchdog.start()
seq = 0
def rpc(method, params=None, notify=False):
    global seq
    msg = {"jsonrpc": "2.0", "method": method, **({"params": params} if params is not None else {})}
    if not notify:
        seq += 1; msg["id"] = seq
    p.stdin.write((json.dumps(msg) + "\n").encode()); p.stdin.flush()
    while not notify:
        line = p.stdout.readline()
        if not line: raise SystemExit("server closed")
        r = json.loads(line)
        if r.get("id") == seq: return r
def call(name, args):
    t0 = time.time()
    r = rpc("tools/call", {"name": name, "arguments": args})["result"]
    text = "".join(c.get("text", "") for c in r.get("content", []) if c.get("type") == "text")
    try: j = json.loads(text)
    except Exception: j = {"raw": text[:500]}
    print(f"--- {name} {json.dumps(args)} isError={r.get('isError', False)} {time.time()-t0:.1f}s")
    return j
init = rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "mcpb-check", "version": "0"}})["result"]
print("INIT", init["serverInfo"], init["protocolVersion"])
rpc("notifications/initialized", notify=True)
tools = rpc("tools/list")["result"]["tools"]
names = sorted(t["name"] for t in tools)
print("TOOLS", len(names), names)
declared = sorted(t["name"] for t in m.get("tools", []))
print("MANIFEST TOOLS MATCH", names == declared)
caps = call("capabilities", {})
print("  fonts", json.dumps(caps.get("fonts")))
lic = dict(caps.get("license", {})); lic.pop("certificates", None)
print("  license", json.dumps({k: lic.get(k) for k in ("activated", "mode", "source", "sources")}))
print("  roots", caps.get("roots"))
o = call("edit_open", {"family": "slide"})
sid = o.get("session") or o.get("session_id")
print("  ok", o.get("ok"), "session", sid, "keys", sorted(o)[:12])
if not o.get("ok"): print("  ", json.dumps(o)[:800])
if sid:
    ol = call("edit_outline", {"session": sid})
    print("  ok", ol.get("ok"), json.dumps(ol)[:300])
    c = call("edit_close", {"session": sid})
    print("  ok", c.get("ok"), json.dumps(c)[:300])
p.stdin.close(); p.wait(timeout=30)
print("EXIT", p.returncode)
