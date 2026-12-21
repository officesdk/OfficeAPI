<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo-light.svg" alt="OfficeAPI" width="260">
</picture>

### Let your AI agent edit the PowerPoint, Word and Excel files you already have

It changes only what you asked for, keeps tracked changes and comments, and previews slides close to what PowerPoint
shows. On your machine. No Office needed.

[Start 14-day free trial](https://officeapi.ai/account/register/) · [Get started](#get-started) · [Pricing](#pricing) · [How it compares](https://officeapi.ai/compare/) · [Docs](https://officeapi.ai/docs/) · [officeapi.ai](https://officeapi.ai/)

Works with Claude Code · Cursor · Claude Desktop · any MCP client · your own scripts

</div>

> "Translate the slide text into German and fix every text box that overflows."

<table>
  <tr>
    <th width="50%">After the translation</th>
    <th width="50%">After the agent's fix</th>
  </tr>
  <tr>
    <td><img src="assets/demo-de-overflow.png" alt="Slide 1 after the German translation: the two-line title runs into the subtitle"></td>
    <td><img src="assets/demo-de-fixed.png" alt="Slide 1 after the fix: the title has room for two lines and the subtitle is clear"></td>
  </tr>
  <tr>
    <td><code>slide 1 "Title": error text-overflow</code><br>1 of 2 lines fit.</td>
    <td><code>4 slide(s): 0 error(s), 0 warning(s), 0 info</code></td>
  </tr>
</table>

Real renders and layout reports from OfficeAPI 2612.1.0. The deck, the scripts and the reports are in the
[example (.zip, 1.5 MB)](https://officeapi.ai/demo/officeapi-example.zip): open them in PowerPoint and compare.

## What it does

- **Your agent writes an Office.js script.** `PowerPoint.run`, `Word.run` and `Excel.run`: Microsoft's JavaScript API
  for Office add-ins, which large models already know. OfficeAPI applies it to the file you gave it. What the script
  did not touch stays as it was; if a script fails, every change is rolled back.
- **OfficeAPI draws every page.** Slides, documents and workbooks render to PNG or PDF with its own layout engine. No
  Microsoft Office, no LibreOffice.
- **It lists what is wrong, and where.** For slides and Word documents, a layout report names each problem (text
  overflow, overlap, off-slide shapes, missing fonts) and where it is, so the agent fixes it before it hands the file
  back.

It runs on your machine as a command-line tool and as an MCP server (`officeapi mcp`). Your files are processed
locally and never uploaded. It also converts old .doc, .xls and .ppt files and exports PDF (see
[Format conversion](#format-conversion)). macOS, Linux and Windows.

## Get started

1. **Start the free trial.** Sign up at [officeapi.ai](https://officeapi.ai/account/register/) with Google or GitHub: the 14-day trial starts right away, no card needed. Create an API key on your account page.
2. **Install** (macOS and Linux; Windows: see [below](#windows-manual-install)):

   ```sh
   curl -fsSL https://officeapi.ai/install.sh | sh
   ```

   The script downloads the build for your system from this repository's Releases, checks it against `SHA256SUMS` and installs `officeapi` into `~/.local/bin`. It does not install fonts. Then run `officeapi fonts install` once: it downloads the 20 MB font pack that rendering, PDF output and layout checks use (see [Fonts](#fonts)).
3. **Activate**: run `officeapi auth login` and paste your key, or `officeapi auth login --key <key>`. On CI and servers, set `OFFICEAPI_API_KEY` instead.
4. **Connect your AI** (Claude Code shown; other clients [here](#mcp-server-setup)):

   ```sh
   claude mcp add officeapi -- officeapi mcp
   ```

Check everything with `officeapi info`: it shows the version, licence, fonts and supported conversions.

## Pricing

| | |
|---|---|
| **Subscription** (command line and MCP server) | $10 a month or $100 a year. Per person, on all your own machines; a team buys one per member. 14 days free, no card. [Details](https://officeapi.ai/pricing/) |
| **SDK licence** (the engine inside your own product, or machines that are never online) | From $1,199, by email: [help@officeapi.ai](mailto:help@officeapi.ai). [Details](https://officeapi.ai/integrate/#sdk) |

## Contents

- [Quick start](#quick-start)
- [MCP server setup](#mcp-server-setup)
- [Format conversion](#format-conversion)
- [Install](#install)
- [System requirements](#system-requirements)
- [Fonts](#fonts)
- [Licensing and activation](#licensing-and-activation)
- [Versions, pinning and upgrades](#versions-pinning-and-upgrades)
- [Troubleshooting](#troubleshooting)
- [Support and links](#support-and-links)

## Quick start

Edit a workbook with an Office.js script, the same code an Office add-in runs:

```sh
cat > add-note.js <<'EOF'
await Excel.run(async (context) => {
  const sheet = context.workbook.worksheets.getActiveWorksheet();
  sheet.getRange("A1").values = [["Checked by OfficeAPI"]];
  await context.sync();
  return "done";
});
EOF
officeapi run budget.xlsx add-note.js --save budget-checked.xlsx
```

Without `--save`, `run` writes nothing and only prints the script's return value.

Convert, render and read:

```sh
officeapi info                                   # version, license, fonts and supported conversions
officeapi info report.doc                        # format, encryption, possible targets

officeapi convert report.doc report.docx         # legacy → OOXML
officeapi convert report.docx report.pdf         # needs fonts
officeapi convert slides.pptx slides.odp
officeapi convert invoice.pdf invoice.docx       # layout is rebuilt (lossy)
officeapi convert data.xlsx data.pdf --overwrite # replace an existing output

officeapi render slides.pptx --pages 1-3 --width 1280 --out-dir previews
                                                 # writes previews/slides-pptx-p1.png ... (needs fonts)
officeapi text contract.pdf > contract.txt

officeapi decrypt locked.xlsx open.xlsx --password 'secret'
officeapi convert plain.docx locked.docx --output-password 'secret'
```

Behavior worth knowing:

- Existing output files are never overwritten unless you pass `--overwrite`.
- Lossy or one-way conversions print `note: ...` lines on stderr; converter warnings print `warning: ...`. The exit
  code is still 0.
- `--json` (before or after the command) prints one JSON object on stdout, for example
  `{"ok": false, "error": {"code": 3, "kind": "license_not_activated", "message": "...", "hint": "...", "url": "..."}}`
  on failure.
- `--work-dir <DIR>` sets where intermediate files go.
- `OFFICEAPI_LOG=debug` writes logs to stderr.

Run `officeapi <command> --help` for all options.

## MCP server setup

`officeapi mcp` runs an MCP server over stdin / stdout (`--stdio` names that transport; it is the only one and may be
omitted). Tools: `detect`, `convert`, `render`, `extract_text`, `capabilities`, plus the AI editing tools `edit_open`,
`edit_run`, `edit_outline`, `edit_inspect`, `edit_render`, `edit_save`, `edit_api_reference` and `edit_close`.

| Tool | What it does | Annotations |
|---|---|---|
| `detect` | format, encryption and possible conversions of a file | read-only |
| `convert` | convert between office formats, PDF and OFD; results flag `lossy` / `one_way` | writes a file; replaces one only with `overwrite: true` |
| `render` | render pages to PNG (inline, or into `out_dir`) | writes PNGs only with `out_dir` |
| `extract_text` | plain text, paged with `offset` | read-only |
| `capabilities` | conversion matrix, fonts, license state, allowed roots; needs no license | read-only |
| `edit_open` | open a document (`path`) or a blank one (`family`: word, excel or slide); returns a `session` | read-only (files) |
| `edit_run` | run an Office.js script (`Word.run`, `Excel.run`, `PowerPoint.run`) in the session; rolled back on error | changes the session only |
| `edit_outline`, `edit_inspect`, `edit_render` | structure, layout problems, PNG pages of the edited document | read-only |
| `edit_save` | save the session as OOXML, ODF, UOF, PDF or OFD of the same family | writes a file; replaces one only with `overwrite: true` |
| `edit_api_reference` | the supported Office.js API: an index without `topic`, a class with `topic`; answers of at most 20,000 characters, continued with `offset` | read-only |
| `edit_close` | close the session (unsaved changes are dropped) | |

Every tool carries MCP annotations and a title, and works on local files only (`openWorldHint: false`); the server
itself contacts officeapi.ai for the subscription check and GitHub once for the font pack. Output directories that do not exist yet are created inside the allowed roots. The server's
instructions describe the editing workflow: `edit_open` → `edit_run` → `edit_save` (check with `edit_render` /
`edit_inspect`), reading `edit_api_reference` first.

- **`--root <DIR>`** (repeatable) limits which directories the tools may read and write. The default is the server's
  current directory, which desktop apps do not let you choose, so always pass `--root` there. Relative paths in tool
  calls are resolved against the first root.
- The server starts without a license. Tools that need one return error code 3 (with a link) or 53. After you run
  `officeapi auth login` in a terminal, the next tool call succeeds; no restart is needed.
- The server reads the same saved credentials, offline certificates and fonts as the CLI. The first render or PDF /
  OFD export downloads the font pack in the background and returns `fonts_downloading`; retry about 30 seconds later.
  Run `officeapi fonts install` beforehand to skip that wait.
- If you have already run `officeapi auth login`, the `env` block below is optional. Desktop apps often do not inherit
  variables from your shell profile, so if you set `OFFICEAPI_DATA_DIR`, `OFFICEAPI_FONT_DIR` or `OFFICEAPI_FONT_URL`
  in your shell, set them in the MCP config too.
- Use the absolute path of the executable; GUI apps usually do not see your shell `PATH`.
- `--max-jobs <N>` limits concurrent conversions (default 2).

In the examples, replace `/path/to/...` with real paths. On Windows use paths such as
`C:\\Users\\<name>\\AppData\\Local\\Programs\\OfficeAPI\\officeapi.exe` (backslashes doubled in JSON).

### Claude Desktop

Edit `claude_desktop_config.json` (Settings → Developer → Edit Config; on macOS it is
`~/Library/Application Support/Claude/claude_desktop_config.json`, on Windows `%APPDATA%\Claude\claude_desktop_config.json`),
then restart Claude Desktop:

```json
{
  "mcpServers": {
    "officeapi": {
      "command": "/path/to/officeapi",
      "args": ["mcp", "--stdio", "--root", "/path/to/documents"],
      "env": {
        "OFFICEAPI_API_KEY": "<your-api-key>"
      }
    }
  }
}
```

Leave out `OFFICEAPI_API_KEY` if you activated with `officeapi auth login` or `officeapi auth activate`; a key in this
file is stored in plain text.

### Cursor

Global: `~/.cursor/mcp.json`; per project: `.cursor/mcp.json` in the project. `${workspaceFolder}` is the project
root and `${env:NAME}` reads an environment variable:

```json
{
  "mcpServers": {
    "officeapi": {
      "type": "stdio",
      "command": "/path/to/officeapi",
      "args": ["mcp", "--stdio", "--root", "${workspaceFolder}"],
      "env": {
        "OFFICEAPI_API_KEY": "${env:OFFICEAPI_API_KEY}"
      }
    }
  }
}
```

### Claude Code

```sh
claude mcp add officeapi -- officeapi mcp --root ~/docs
```

Other MCP clients that start stdio servers work the same way: command `officeapi`, arguments
`mcp --root <DIR>` (or `mcp --stdio --root <DIR>`).

## Format conversion

Old and open formats to OOXML, Office to PDF, and PDF back to editable Office documents (the layout is rebuilt, so
this direction is lossy). Run `officeapi info` to see every conversion your build supports.

| Input | Output |
|---|---|
| docx, doc, rtf, odt | docx, odt, pdf |
| xlsx, xls, ods | xlsx, ods, pdf |
| pptx, ppt, odp | pptx, odp, pdf |
| pdf | docx, xlsx, pptx, odt, ods, odp |

Formats are always taken from the file extensions. Multi-step routes (for example doc → pdf) run automatically.

<details>
<summary>Full conversion matrix, including UOF and OFD</summary>

| Input | Output |
|---|---|
| docx, doc, rtf, odt, uot | docx, odt, uot, pdf, ofd |
| xlsx, xls, ods, uos | xlsx, ods, uos, pdf, ofd |
| pptx, ppt, odp, uop | pptx, odp, uop, pdf, ofd |
| pdf, ofd | docx, xlsx, pptx, odt, ods, odp, uot, uos, uop, and ofd / pdf |

Multi-step routes such as pptx → ofd and ofd → docx also run automatically. Example:

```sh
officeapi convert invoice.pdf invoice.ofd
```

</details>

## Install

Every OfficeAPI CLI release (tags `v<version>`) on the [Releases page](https://github.com/officesdk/OfficeAPI/releases)
has these files:

| Platform | File |
|---|---|
| macOS, Apple silicon | `officeapi-macos-aarch64.tar.gz` |
| macOS, Intel | `officeapi-macos-x86_64.tar.gz` |
| Linux x86_64 (glibc) | `officeapi-linux-x86_64.tar.gz` |
| Linux ARM64 (glibc) | `officeapi-linux-aarch64.tar.gz` |
| Windows x86_64 | `officeapi-windows-x86_64.zip` |
| Windows ARM64 | `officeapi-windows-aarch64.zip` |
| Checksums for all files above | `SHA256SUMS` |

Each archive contains only the executable (`officeapi`, or `officeapi.exe` on Windows) and a short `README.md`. File
names carry no version number, so `https://github.com/officesdk/OfficeAPI/releases/latest/download/<file>` always
points to the latest regular release. The font pack is a separate release; see [Fonts](#fonts).

### macOS and Linux: install script

```sh
curl -fsSL https://officeapi.ai/install.sh | sh
```

To download the script to a temporary file first and run it only if the download succeeded with HTTP status 200:

```sh
f=$(mktemp) &&
  status=$(curl --proto '=https' --tlsv1.2 -sS -o "$f" -w '%{http_code}' https://officeapi.ai/install.sh) &&
  [ "$status" = 200 ] &&
  sh "$f"
rm -f "$f"
```

The script is served directly by officeapi.ai over HTTPS, so this command does not follow redirects. To read the
script before running it, use `less "$f" && sh "$f"` instead of `sh "$f"`.

The script:

- downloads the archive for your OS and CPU from GitHub Releases and verifies it against `SHA256SUMS`;
- installs `officeapi` into `~/.local/bin` and tells you how to add that directory to `PATH` if it is not there yet;
- on Linux, checks the system before downloading: musl-based systems (Alpine) and glibc older than 2.30 are rejected,
  and a missing `libfontconfig.so.1` / `libfreetype.so.6` produces a warning with the install command;
- does not install fonts. Run `officeapi fonts install` once afterwards (see [Fonts](#fonts)).

Environment variables (set them for `sh`, for example `curl -fsSL https://officeapi.ai/install.sh | OFFICEAPI_VERSION=2612 sh`):

| Variable | Default | Meaning |
|---|---|---|
| `OFFICEAPI_VERSION` | `latest` | `latest`: the latest regular release. A full version such as `2612.1.0` (or an exception fix such as `2612.1.1-rc.1`): exactly that release. A month `YYMM` such as `2612`: the newest release whose version month is at most that month, including exception fixes. See [Versions](#versions-pinning-and-upgrades). |
| `OFFICEAPI_INSTALL_DIR` | `~/.local/bin` | Install directory |
| `OFFICEAPI_GITHUB_REPO` | `officesdk/OfficeAPI` | Repository to download from |
| `OFFICEAPI_DOWNLOAD_URL` | `https://github.com/<repo>/releases` | Download base, for mirrors |
| `OFFICEAPI_SKIP_ENV_CHECK` | unset | `1` skips the Linux system checks |

When a full version is requested, the script also checks that the downloaded executable reports that version before
installing it. `sh -s -- --print-version` (or `sh "$f" --print-version`) only prints which version would be installed.

### macOS and Linux: manual install

```sh
FILE=officeapi-linux-x86_64.tar.gz          # pick the file for your platform
BASE=https://github.com/officesdk/OfficeAPI/releases/latest/download   # or .../releases/download/v2612.1.0

# Each step runs only if the previous one succeeded; nothing is installed unless the checksum matches.
curl -fsSLO "$BASE/$FILE" &&
  curl -fsSLO "$BASE/SHA256SUMS" &&
  grep " $FILE\$" SHA256SUMS >"$FILE.sha256" &&
  { sha256sum -c "$FILE.sha256" 2>/dev/null || shasum -a 256 -c "$FILE.sha256"; } &&
  tar -xzf "$FILE" officeapi &&
  mkdir -p ~/.local/bin && mv officeapi ~/.local/bin/ &&
  ~/.local/bin/officeapi --version
```

If `officeapi` is not found, add the directory to `PATH`, for example in `~/.zshrc` (macOS) or `~/.bashrc` /
`~/.profile` (Linux):

```sh
export PATH="$HOME/.local/bin:$PATH"
```

### Windows: manual install

The install script does not install on Windows; it points to the zip archives on the Releases page. In PowerShell (use `officeapi-windows-aarch64.zip` on ARM64):

```powershell
# Paste the whole block: any failure, including a checksum mismatch, stops it before anything is installed.
& {
  $ErrorActionPreference = "Stop"
  $File = "officeapi-windows-x86_64.zip"
  $Base = "https://github.com/officesdk/OfficeAPI/releases/latest/download"
  Invoke-WebRequest "$Base/$File" -OutFile $File
  Invoke-WebRequest "$Base/SHA256SUMS" -OutFile SHA256SUMS

  $Line = Select-String -Path SHA256SUMS -Pattern " $([regex]::Escape($File))$"
  if (-not $Line) { throw "SHA256SUMS has no entry for $File" }
  $Expected = $Line.Line.Split(" ")[0]
  $Actual = (Get-FileHash $File -Algorithm SHA256).Hash.ToLower()
  if ($Actual -ne $Expected) { throw "SHA-256 mismatch for ${File}: $Actual, expected $Expected" }

  # Extract to a folder of your choice and add it to the user PATH
  $Dir = "$env:LOCALAPPDATA\Programs\OfficeAPI"
  Expand-Archive $File -DestinationPath $Dir -Force
  $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
  [Environment]::SetEnvironmentVariable("Path", "$UserPath;$Dir", "User")
}
```

Open a new terminal and run `officeapi --version`.

## System requirements

| OS | Versions | CPU |
|---|---|---|
| macOS | 11 or later on Apple silicon; 10.13 or later on Intel | arm64, x86_64 |
| Linux | glibc 2.30 or later: Debian 11+, Ubuntu 20.04+, RHEL / Rocky Linux / AlmaLinux 9+, Amazon Linux 2023 | x86_64, aarch64 |
| Windows | Windows 10 or later | x86_64, ARM64 |

Linux notes:

- The Linux executables are dynamically linked against glibc. musl-based distributions such as Alpine Linux are not
  supported; use a glibc-based image (for example `debian:bookworm-slim`) in containers.
- `officeapi` needs the fontconfig and FreeType libraries:

  | Distribution | Command |
  |---|---|
  | Debian / Ubuntu | `sudo apt-get install -y libfontconfig1 libfreetype6` |
  | RHEL / Rocky / Alma / Amazon Linux 2023 | `sudo dnf install -y fontconfig freetype` |

- RHEL / CentOS 7 and 8, Amazon Linux 2, Debian 10 and Ubuntu 18.04 ship an older glibc and are not supported.

The macOS executables are signed and notarized, and the Windows executables are code-signed.

Online activation needs HTTPS access to `https://officeapi.ai` (see [Licensing](#licensing-and-activation)). Offline
certificates never use the network. The one-time font download needs access to GitHub, or a mirror (see [Fonts](#fonts)).

## Fonts

The release archives contain **no fonts**. OfficeAPI uses its own font pack plus any directories you list in
`OFFICEAPI_FONT_DIR` (see below), not the fonts installed on the system. These operations need fonts:

- converting to PDF or OFD (including OFD → PDF);
- `officeapi render` and the MCP `render` / `edit_render` tools;
- `convert --outline-recognition` (PDF / OFD → pptx / xlsx for PDFs whose text is drawn as outlines).

Other conversions and text extraction work without fonts.

They use the base font pack **officeapi-fonts-v1** (Carlito, Noto Sans SC, Noto Sans Symbols 2, unmodified; SIL Open
Font License 1.1; 19.7 MB). It is published as its own release,
[`officeapi-fonts-v1`](https://github.com/officesdk/OfficeAPI/releases/tag/officeapi-fonts-v1), separate from the
OfficeAPI releases:

| | |
|---|---|
| URL | <https://github.com/officesdk/OfficeAPI/releases/download/officeapi-fonts-v1/officeapi-fonts-v1.zip> |
| Size | 19651829 bytes |
| SHA-256 | `00c94af83681c0049170bee3c1564fd1095410d639b3d506e6debb4f96fcb799` |
| Licenses | SIL Open Font License 1.1, included in the archive under `officeapi-fonts-v1/LICENSES/` |

OfficeAPI installs the pack for you:

- The first command that needs fonts downloads the pack, checks its size and SHA-256 and installs it into your data
  directory (macOS `~/Library/Application Support/officeapi/fonts/`, Linux `$XDG_DATA_HOME/officeapi/fonts/` or
  `~/.local/share/officeapi/fonts/`, Windows `%LOCALAPPDATA%\officeapi\fonts\`; `OFFICEAPI_DATA_DIR` moves it), then
  continues. Progress goes to stderr.
- The MCP server downloads in the background: the first call that needs fonts returns the error kind
  `fonts_downloading` with a hint to retry. Retry it about 30 seconds later; no restart is needed.
- Layout checks (`inspect()` in scripts, MCP `edit_inspect`) need the pack installed: run `officeapi fonts install`
  once after installing (otherwise they fail with `no font manager`).
- `officeapi fonts install` downloads it right away. `officeapi fonts status` shows where the fonts come from and
  whether automatic download is on.
- `OFFICEAPI_FONT_AUTO_DOWNLOAD=0` turns the automatic download off. `OFFICEAPI_FONT_URL` points at another mirror
  (also `http://` for intranet mirrors); the size and SHA-256 are still checked. Proxies come from `HTTPS_PROXY` /
  `ALL_PROXY` / `NO_PROXY`. Nothing but the font pack download is sent.

On a machine without access to GitHub, download the zip elsewhere, copy it over and install it from the file (the size
and SHA-256 are checked the same way):

```sh
officeapi fonts install --archive officeapi-fonts-v1.zip
```

How fonts are found:

1. `../fonts/officeapi-fonts-v1` or `fonts/officeapi-fonts-v1` next to the executable (the plugin package layout);
2. otherwise `OFFICEAPI_FONT_DIR`. It can list several directories, separated by `:` on macOS / Linux and `;` on
   Windows; earlier directories take precedence. Directories are searched recursively for ttf / ttc / otf / otc files.
   Use it to add your own fonts (for example the fonts your documents use);
3. then the pack installed in the data directory (`officeapi fonts install` or the automatic download).

Without usable fonts the commands that need them fail with exit code 1 (`kind` `fonts_missing`, or
`fonts_unavailable` when the download fails) and say what to do.

`officeapi info` shows the font status. A directory listed in `OFFICEAPI_FONT_DIR` that does not exist is an error
(exit code 1).

## Licensing and activation

OfficeAPI is proprietary software; its use is governed by the [OfficeAPI Terms of Service](https://officeapi.ai/terms/)
(see [LICENSE](LICENSE)). Notices and license texts for the open-source components in the binaries are in
[`THIRD_PARTY_NOTICES.txt`](THIRD_PARTY_NOTICES.txt), also at <https://officeapi.ai/third-party-notices.txt>.

The release builds need a license for every capability command. `officeapi --help`, `officeapi --version`,
`officeapi info` (without a file), `officeapi auth ...`, `officeapi fonts ...` and the MCP `capabilities` tool work
without one.

| Capability | Commands and MCP tools |
|---|---|
| Format (`format`) | `convert`, `render`, `text`, `info <file>`, `encrypt`, `decrypt`; MCP `detect`, `convert`, `render`, `extract_text` |
| AI editing (`ai_editor`) | `run`; MCP `edit_*` tools |

Most users activate with an API key (online subscription). Offline certificates are covered at the end of this
section.

### Online subscription (API key)

1. Get an API key at <https://officeapi.ai/account/>. Accounts created with Google or GitHub start with a 14-day
   free trial; no card is required. Plans and prices: <https://officeapi.ai/pricing/>.
2. Activate:

   ```sh
   officeapi auth login                 # paste the key; input is hidden (a piped key is read from stdin)
   officeapi auth login --key <KEY>     # non-interactive; the key ends up in your shell history
   ```

   The key is checked with the license service before it is saved (if the service cannot be reached, the key is
   saved anyway, the command exits with code 53, and activation completes on the next call that reaches it). It is
   stored in `credentials.json` in the configuration directory (`OFFICEAPI_CONFIG_DIR`, else
   `$XDG_CONFIG_HOME/officeapi`, else `%APPDATA%\officeapi` on Windows, else `~/.config/officeapi`). On macOS / Linux
   the file must be readable only by you (mode 0600).
3. In CI and containers, set the environment variable `OFFICEAPI_API_KEY` instead; it takes precedence over the saved
   key.

How it works:

- OfficeAPI exchanges the key for a short-lived license certificate at `https://officeapi.ai/api/cli/verify` and
  caches it locally. When the service cannot be reached, the cached certificate keeps working until it expires (at
  most 12 hours).
- Each version can be used with a subscription for 12 months from its build (release) date. From 30 days before that
  date the CLI prints a reminder on stderr; after it, the CLI exits with code 3 (`license_version_expired`) and a
  download link. Upgrade to a newer version to continue.
- `officeapi auth logout` removes the saved key and the cached online license; offline certificates are kept.

### Checking the status

```sh
officeapi auth status          # human-readable
officeapi auth status --json   # machine-readable
```

Exit code 0 means activated, 3 means something needs your attention (the message includes a link), 53 means the
license service could not be reached and there is no valid cached certificate. With a subscription, `auth status`
always contacts the license service.

### Offline certificates

If your order came with an offline certificate file (`officeapi-OSC-….okl`), activate it with
`officeapi auth activate <file>`; it never uses the network. For machines that are never online, ask about
[SDK licensing](https://officeapi.ai/integrate/#sdk).

<details>
<summary>Using offline certificates</summary>

An offline license is a certificate file (`officeapi-OSC-….okl`) from your order email. It never uses the network. It
covers every version whose version month (`YYMM`) is not later than the certificate's `maxVersion`, permanently.

```sh
officeapi auth activate officeapi-OSC-XXXX.okl   # validates and saves the certificate(s)
```

In CI and containers you can pass the certificate instead of activating it:

- `OFFICEAPI_LICENSE`: the certificate text (several certificates allowed);
- `OFFICEAPI_LICENSE_FILE`: path to a certificate file.

If an offline license source is present (`OFFICEAPI_LICENSE`, `OFFICEAPI_LICENSE_FILE` or a saved certificate),
OfficeAPI uses it and does **not** fall back to the online subscription. To switch back to the subscription, run
`officeapi auth deactivate` or unset those variables.

`auth activate` merges the file with certificates saved before (at most 16) and leaves the original file untouched;
keep it as a backup.

**Removing offline certificates**

Removing a certificate stops OfficeAPI from using it on this computer. Keep the original certificate file if you may
need it again.

```sh
officeapi auth deactivate OSC-XXXX     # removes one certificate (by OSC number or lid); shows it and asks first
officeapi auth deactivate              # shows all saved certificates and asks before removing them
officeapi auth deactivate --yes        # removes all saved certificates without asking
```

</details>

## Versions, pinning and upgrades

Calendar versions (`YYMM.MINOR.PATCH`). With a subscription, use `latest` and upgrade regularly; in CI, pin a full
version.

<details>
<summary>Version scheme, pinning and upgrades</summary>

Versions are calendar versions `YYMM.MINOR.PATCH`: `YYMM` is the UTC year and month of the release, `MINOR` counts
feature releases and `PATCH` fix releases within that month. Example: `2612.1.0` is a feature release from December
2026; a fix release for it in the same month would be `2612.1.1`. There is no version for a month without a release.

- `latest` (`releases/latest`, the install script default) is the newest regular release.
- Exception fixes such as `2612.1.1-rc.1` are published only for severe problems (security, data loss) on an older
  month line. They are marked as pre-releases and never become `latest`. Install them only if you stay on that month
  line, for example because of an offline certificate.
- Installing by month (`OFFICEAPI_VERSION=2612`) picks the newest release whose version month is at most that month,
  including exception fixes. If that month has no release, the newest earlier one is used.

Which version to use:

| You have | Recommendation |
|---|---|
| Online subscription | Use `latest` and upgrade regularly: each version works with a subscription for 12 months from its release date. |
| Offline certificate | Install by the `maxVersion` month of your certificate (`OFFICEAPI_VERSION=<YYMM>`) or pin a full version. Do not use `latest`: a newer version outside your certificate exits with code 3 (`license_version_not_covered`). |
| CI pipelines and Dockerfiles | Pin a full version, for example `OFFICEAPI_VERSION=2612.1.0` or `.../releases/download/v2612.1.0/<file>`, and keep `SHA256SUMS` verification. Run `officeapi fonts install` in the image build so the first job does not download fonts. |

To upgrade, run the install script again (or download the new archive and replace the executable), then check
`officeapi --version`. Saved credentials, certificates and fonts are kept.

Releases are never deleted. A release that turns out to be broken is changed to a pre-release, so `latest` falls back
to the previous version.

</details>

## Troubleshooting

### Exit codes

On failure, stderr shows `error: <message>`, often followed by `hint: <what to do>` and `see: <link>`.

<details>
<summary>All exit codes</summary>

| Code | Meaning | `kind` in `--json` output |
|---|---|---|
| 0 | Success | — |
| 1 | General failure: read / write error, no usable fonts or font download failed, conversion failed, script failed, internal license check error | `failed`, `fonts_missing`, `fonts_unavailable`, `script_failed`, `build_invalid`, `license_error` |
| 2 | Invalid command-line arguments | `usage` |
| 3 | The license needs your attention (not activated, key invalid or revoked, trial or subscription ended, payment failed, account disabled, plan lacks the capability, wrong system clock, this version expired, offline certificate invalid / revoked / not covering this version). The message includes a link. | `license_not_activated`, `license_key_invalid`, `license_key_revoked`, `license_trial_ended`, `license_subscription_ended`, `license_payment_failed`, `license_account_disabled`, `license_not_in_plan`, `license_clock_wrong`, `license_version_expired`, `license_test_key`, `license_credentials_insecure`, `license_invalid`, `license_revoked`, `license_wrong_product`, `license_version_not_covered`, `license_source_unreadable` |
| 10 | Invalid input or arguments: content does not match the extension, output has no extension or is a directory, output already exists, script calls the wrong document type, more than 16 offline certificates | `invalid_input`, `path_denied`, `license_too_many_certificates` |
| 11 | The file is encrypted and the password is missing or wrong | `encrypted` |
| 12 | Unsupported: conversion direction, writing doc / xls / ppt / rtf, rendering PDF / OFD | `unsupported` |
| 53 | Online subscription: the license service is unreachable, returned an unexpected answer or rate-limited the request, and there is no valid cached certificate | `license_service_unreachable`, `license_service_unavailable`, `license_rate_limited`, `license_unreachable` |

</details>

### Fonts missing or not downloaded

Font-dependent commands (to PDF / OFD, `render`, `--outline-recognition`) exit with code 1 when no usable fonts are
found (`fonts_missing`) or the download failed (`fonts_unavailable`). Run `officeapi fonts status` to see where fonts
come from and whether automatic download is on, then:

- run `officeapi fonts install`;
- no access to GitHub: set `OFFICEAPI_FONT_URL` to a mirror of `officeapi-fonts-v1.zip`, or copy the zip over and run
  `officeapi fonts install --archive officeapi-fonts-v1.zip`;
- behind a proxy: set `HTTPS_PROXY` (see [below](#exit-code-53-and-proxies)).

Over MCP, `fonts_downloading` means the download is running; retry the call about 30 seconds later.

A layout check (`inspect()` in a script, or MCP `edit_inspect`) that fails with `no font manager` also means the font
pack is not installed yet: run `officeapi fonts install`, then run the check again.

### License errors

- `license_not_activated`: run `officeapi auth login`, set `OFFICEAPI_API_KEY`, or activate an offline certificate.
- `license_trial_ended` / `license_subscription_ended` / `license_payment_failed`: subscribe or renew on the website;
  the key stays the same.
- `license_not_in_plan`: your plan does not include the capability (for example AI editing); see
  <https://officeapi.ai/pricing/>.
- `license_version_expired` (subscription) or `license_version_not_covered` (offline): install a version that is
  covered; the message links to it.
- `license_clock_wrong`: set the correct system date and time, then try again.
- `license_credentials_insecure`: run `chmod 600` on the credentials file shown in the message, or use
  `OFFICEAPI_API_KEY`.
- An offline certificate fails but you want to use your subscription: run `officeapi auth deactivate` or unset
  `OFFICEAPI_LICENSE` / `OFFICEAPI_LICENSE_FILE`.

### Exit code 53 and proxies

The online subscription needs HTTPS access to `https://officeapi.ai`. Behind a proxy:

- OfficeAPI reads only the environment variables `HTTPS_PROXY`, `ALL_PROXY` and `NO_PROXY`. It does not read the
  operating system's proxy settings and does not support PAC files or NTLM authentication.
- Only HTTP(S) proxies are supported (`http://proxy.example:8080`); `socks5://` is not.
- TLS-inspecting proxies work if their root certificate is in the system trust store.
- Requests time out after 10 seconds.

When the service is temporarily unreachable, a cached certificate keeps working until it expires. Offline licenses
never need the network.

### Linux: `GLIBC_2.xx not found`, Alpine, missing libraries

- `version 'GLIBC_2.xx' not found`: the system glibc is older than 2.30. Use a supported distribution (see
  [System requirements](#system-requirements)).
- Alpine / musl: not supported. Use a glibc-based image such as `debian:bookworm-slim`.
- `libfontconfig.so.1` or `libfreetype.so.6: cannot open shared object file`: install the libraries listed in
  [System requirements](#system-requirements).

### macOS / Windows security prompts

Release executables are signed (and notarized on macOS), so no prompt is expected. If macOS still blocks an executable
you copied from elsewhere, check its signature with `codesign -dv --verbose=2 "$(command -v officeapi)"` and download
it again from the Releases page.

## Support and links

- Website: <https://officeapi.ai/>
- Documentation: <https://officeapi.ai/docs/>
- Account and API keys: <https://officeapi.ai/account/>
- Plans and pricing: <https://officeapi.ai/pricing/>
- Downloads: [Releases](https://github.com/officesdk/OfficeAPI/releases); install script `https://officeapi.ai/install.sh`
- Font pack: [release `officeapi-fonts-v1`](https://github.com/officesdk/OfficeAPI/releases/tag/officeapi-fonts-v1)
- Terms: <https://officeapi.ai/terms/> ([LICENSE](LICENSE)); privacy: <https://officeapi.ai/privacy/>; open-source
  licenses: [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) (<https://officeapi.ai/third-party-notices.txt>)
- Support: [help@officeapi.ai](mailto:help@officeapi.ai) ([SUPPORT.md](SUPPORT.md)); security reports:
  [SECURITY.md](SECURITY.md)
