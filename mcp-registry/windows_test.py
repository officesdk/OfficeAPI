"""Test the windows-x64 .mcpb on Windows: unpack it, check the program's version, and start it with
bundle_drive.py. Prints the sha256 of the tested file, which `sync-registry.sh upload` asks for.

usage: python -I windows_test.py <officeapi-mcp-windows-x64.mcpb> <version> <new work dir>
"""
import hashlib, os, re, subprocess, sys, zipfile

sys.stdout.reconfigure(encoding="utf-8")
mcpb, version, work = os.path.abspath(sys.argv[1]), sys.argv[2], os.path.abspath(sys.argv[3])
here = os.path.dirname(os.path.abspath(__file__))
with open(mcpb, "rb") as f:
    sha256 = hashlib.sha256(f.read()).hexdigest()

os.makedirs(work)  # must be new
root = os.path.join(work, "Claude Extensions 扩展")  # a space and non-ASCII, as in real profiles
env = dict(os.environ)
# Empty profile directories: nothing already on this machine (fonts, licence) can help the test.
for name, sub in {"USERPROFILE": "home", "LOCALAPPDATA": "local", "APPDATA": "roaming",
                  "TEMP": "tmp", "TMP": "tmp", "OFFICEAPI_CONFIG_DIR": "cfg"}.items():
    env[name] = os.path.join(work, sub)
    os.makedirs(env[name], exist_ok=True)
env.pop("OFFICEAPI_LICENSE_FILE", None)
workspace = os.path.join(work, "Documents 文档")
os.makedirs(workspace)
with zipfile.ZipFile(mcpb) as z:
    z.extractall(root)

def run(*cmd):
    r = subprocess.run(cmd, env=env, stdout=subprocess.PIPE, timeout=600)
    out = r.stdout.decode("utf-8", "replace").replace("\r\n", "\n")
    print(out, flush=True)
    if r.returncode != 0:
        sys.exit(f"windows_test: {os.path.basename(cmd[0])} exited with {r.returncode}")
    return out.splitlines()

def is_valid_version_output(lines, expected):
    """Accept both legacy `officeapi <VERSION>` and `officeapi <VERSION> (build YYYY.MM.N)`."""
    pattern = (
        rf"officeapi {re.escape(expected)}"
        r"(?: \(build 20(?:2[6-9]|[3-9][0-9])\.(?:0[1-9]|1[0-2])\.[1-9][0-9]*\))?"
    )
    return len(lines) == 1 and re.fullmatch(pattern, lines[0]) is not None

ver_lines = run(os.path.join(root, "bin", "officeapi.exe"), "--version")
if not is_valid_version_output(ver_lines, version):
    sys.exit(f"windows_test: the bundled program is not {version} (got {ver_lines!r})")
lines = run(sys.executable, "-I", os.path.join(here, "bundle_drive.py"), root, workspace)
if "MANIFEST TOOLS MATCH True" not in lines:
    sys.exit("windows_test: the tool list changed: update manifest.json")
if "EXIT 0" not in lines:
    sys.exit("windows_test: the MCP server did not exit cleanly")
print("WINDOWS OK", sha256)
if "GITHUB_OUTPUT" in os.environ:
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
        f.write(f"sha256={sha256}\n")
