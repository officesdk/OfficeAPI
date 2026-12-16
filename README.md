<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo-light.svg" alt="OfficeAPI" width="300">
</picture>

### Word, Excel and PowerPoint for code and AI.

One executable that converts, renders and edits Office documents on your own machine.<br>
No Microsoft Office, no LibreOffice.

[Get started](#get-started) · [What it does](#what-it-does) · [MCP](#mcp-server-setup) · [Pricing](#pricing) · [Docs](https://officeapi.ai/docs/) · [officeapi.ai](https://officeapi.ai/)

</div>

## What it does

- **Convert**: legacy and open formats to OOXML (doc, xls, ppt, rtf, ODF, UOF → docx, xlsx, pptx), Office to PDF and OFD, PDF and OFD back to editable Office documents, PDF ↔ OFD.
- **Render and read**: render pages to PNG, extract plain text, encrypt and decrypt docx / xlsx / pptx.
- **Edit with Office.js**: your code or your AI writes standard `Word.run` / `Excel.run` / `PowerPoint.run` scripts, the API large models already know, and OfficeAPI applies them to the original file. Over MCP, the AI can then render the result and get a list of layout issues (text overflow, overlap, off-slide shapes, missing fonts) to fix before it hands the file back.

It runs as a command-line tool and as an MCP server (`officeapi mcp`) for Claude, Cursor and other AI clients. Run `officeapi info` to see every conversion your build supports.

| Input | Output |
|---|---|
| docx, doc, rtf, odt, uot | docx, odt, uot, pdf, ofd |
| xlsx, xls, ods, uos | xlsx, ods, uos, pdf, ofd |
| pptx, ppt, odp, uop | pptx, odp, uop, pdf, ofd |
| pdf, ofd | docx, xlsx, pptx, odt, ods, odp, uot, uos, uop, and ofd / pdf |

## Get started

1. **Start the free trial.** Sign up at [officeapi.ai](https://officeapi.ai/account/register/) with Google or GitHub. The 14-day trial starts right away, with every feature and no card. Create an API key on your account page.
2. **Install** (macOS and Linux; Windows: see [below](#windows-manual-install)):

   ```sh
   curl -fsSL https://officeapi.ai/install.sh | sh
   ```

   The script downloads the build for your system from this repository's Releases, checks it against `SHA256SUMS`, installs `officeapi` into `~/.local/bin`, and installs the font pack it needs for PDF output and rendering.
3. **Activate**: run `officeapi auth login` and paste your key. On CI and servers, set `OFFICEAPI_API_KEY` instead.
4. **Connect your AI** (Claude Code shown; other clients [here](#mcp-server-setup)):

   ```sh
   claude mcp add officeapi -- officeapi mcp
   ```

Check everything with `officeapi info`: it shows the version, licence, fonts and supported conversions.

## Contents

- [Install](#install)
- [System requirements](#system-requirements)
- [Fonts](#fonts)
- [Licensing and activation](#licensing-and-activation)
- [Quick start](#quick-start)
- [MCP server setup](#mcp-server-setup)
- [Versions, pinning and upgrades](#versions-pinning-and-upgrades)
- [Troubleshooting](#troubleshooting)
- [Pricing](#pricing)
- [Support and links](#support-and-links)

## Install

Every release on the [Releases page](https://github.com/officesdk/OfficeAPI/releases) has these files:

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
points to the latest regular release.

### macOS and Linux: install script

```sh
curl -fsSL https://officeapi.ai/install.sh | sh
```

The script:

- downloads the archive for your OS and CPU from GitHub Releases and verifies it against `SHA256SUMS`;
- installs `officeapi` into `~/.local/bin` and tells you how to add that directory to `PATH` if it is not there yet;
- installs the font pack okfont-basic-v1 into `~/.local/fonts/okfont-basic-v1`, where `officeapi` finds it without
  any setup (see [Fonts](#fonts));
- on Linux, checks the system before downloading: musl-based systems (Alpine) and glibc older than 2.30 are rejected,
  and a missing `libfontconfig.so.1` / `libfreetype.so.6` produces a warning with the install command.

Environment variables (set them for `sh`, for example `curl -fsSL https://officeapi.ai/install.sh | OFFICEAPI_VERSION=2612 sh`):

| Variable | Default | Meaning |
|---|---|---|
| `OFFICEAPI_VERSION` | `latest` | `latest`: the latest regular release. A full version such as `2612.0.1` (or an exception fix such as `2612.0.2-rc.1`): exactly that release. A month `YYMM` such as `2612`: the newest release whose version month is at most that month, including exception fixes. See [Versions](#versions-pinning-and-upgrades). |
| `OFFICEAPI_INSTALL_DIR` | `~/.local/bin` | Install directory |
| `OFFICEAPI_SKIP_FONTS` | unset | `1` skips the font pack |
| `OFFICEAPI_SKIP_ENV_CHECK` | unset | `1` skips the Linux system checks |

`sh -s -- --print-version` only prints which version would be installed.

### macOS and Linux: manual install

```sh
FILE=officeapi-linux-x86_64.tar.gz          # pick the file for your platform
BASE=https://github.com/officesdk/OfficeAPI/releases/latest/download   # or .../releases/download/v2612.0.1
curl -fsSLO "$BASE/$FILE"
curl -fsSLO "$BASE/SHA256SUMS"

# Verify: prints "<file>: OK"
grep " $FILE\$" SHA256SUMS | sha256sum -c -           # Linux
grep " $FILE\$" SHA256SUMS | shasum -a 256 -c -       # macOS

tar -xzf "$FILE" officeapi
mkdir -p ~/.local/bin
mv officeapi ~/.local/bin/
officeapi --version
```

If `officeapi` is not found, add the directory to `PATH`, for example in `~/.zshrc` (macOS) or `~/.bashrc` /
`~/.profile` (Linux):

```sh
export PATH="$HOME/.local/bin:$PATH"
```

### Windows: manual install

In PowerShell (use `officeapi-windows-aarch64.zip` on ARM64):

```powershell
$File = "officeapi-windows-x86_64.zip"
$Base = "https://github.com/officesdk/OfficeAPI/releases/latest/download"
Invoke-WebRequest "$Base/$File" -OutFile $File
Invoke-WebRequest "$Base/SHA256SUMS" -OutFile SHA256SUMS

# Verify: both lines must show the same hash
(Get-FileHash $File -Algorithm SHA256).Hash.ToLower()
(Select-String -Path SHA256SUMS -Pattern " $File$").Line.Split(" ")[0]

# Extract to a folder of your choice and add it to the user PATH
$Dir = "$env:LOCALAPPDATA\Programs\OfficeAPI"
Expand-Archive $File -DestinationPath $Dir -Force
$UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
[Environment]::SetEnvironmentVariable("Path", "$UserPath;$Dir", "User")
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
licenses never use the network.

## Fonts

The release archives contain **no fonts**, and OfficeAPI never reads the fonts installed on the system. These
operations need fonts:

- converting to PDF or OFD (including OFD → PDF);
- `officeapi render` and the MCP `render` / `edit_render` tools;
- layout checks of the AI editor (`edit_inspect`), which measure text with the fonts available;
- `convert --outline-recognition` (PDF / OFD → pptx / xlsx for PDFs whose text is drawn as outlines).

Without fonts they fail with exit code 1 and the message `no fonts configured`. Other conversions and text extraction
work without fonts.

The install script sets up the base font pack **okfont-basic-v1** (Carlito, Noto Sans SC, Noto Sans Symbols 2; SIL
Open Font License). To set it up by hand:

| | |
|---|---|
| URL | <https://officeapi.ai/fonts/okfont-basic-v1.zip> |
| SHA-256 | `2cfbd37c68514d53dd65f008b2ed4039f49442b333b79e21ce29cf05b3ef2a36` |

macOS / Linux:

```sh
mkdir -p ~/.local/share/officeapi/fonts && cd ~/.local/share/officeapi/fonts
curl -fsSLO https://officeapi.ai/fonts/okfont-basic-v1.zip
echo "2cfbd37c68514d53dd65f008b2ed4039f49442b333b79e21ce29cf05b3ef2a36  okfont-basic-v1.zip" | sha256sum -c -
#   (macOS: use "shasum -a 256 -c -" instead of "sha256sum -c -")
unzip -q okfont-basic-v1.zip          # creates okfont-basic-v1/
export OFFICEAPI_FONT_DIR="$HOME/.local/share/officeapi/fonts/okfont-basic-v1"   # add to your shell profile
```

Windows (PowerShell):

```powershell
$Fonts = "$env:LOCALAPPDATA\OfficeAPI\fonts"
New-Item -ItemType Directory -Force $Fonts | Out-Null
Invoke-WebRequest https://officeapi.ai/fonts/okfont-basic-v1.zip -OutFile "$Fonts\okfont-basic-v1.zip"
(Get-FileHash "$Fonts\okfont-basic-v1.zip" -Algorithm SHA256).Hash.ToLower()   # compare with the SHA-256 above
Expand-Archive "$Fonts\okfont-basic-v1.zip" -DestinationPath $Fonts -Force
[Environment]::SetEnvironmentVariable("OFFICEAPI_FONT_DIR", "$Fonts\okfont-basic-v1", "User")
```

How fonts are found:

1. `../fonts/okfont-basic-v1` or `fonts/okfont-basic-v1` next to the executable (where the install script puts it);
2. otherwise `OFFICEAPI_FONT_DIR`. It can list several directories, separated by `:` on macOS / Linux and `;` on
   Windows; earlier directories take precedence. Directories are searched recursively for ttf / ttc / otf / otc files.
   One of them must contain okfont-basic-v1. You can add your own fonts (for example the fonts your documents use) in
   further directories.

When the font pack sits next to the executable, `OFFICEAPI_FONT_DIR` is not read. To measure and render with your
documents' own fonts, move `~/.local/fonts/okfont-basic-v1` elsewhere and list both directories in
`OFFICEAPI_FONT_DIR`. Text in a font OfficeAPI does not have is measured with a substitute, and the layout check
reports it as `font-fallback`.

`officeapi info` shows the font status. A directory listed in `OFFICEAPI_FONT_DIR` that does not exist is an error
(exit code 1).

## Licensing and activation

The release builds need a license for every capability command. `officeapi --help`, `officeapi --version`,
`officeapi info` (without a file), `officeapi auth ...` and the MCP `capabilities` tool work without one.

| Capability | Commands and MCP tools |
|---|---|
| Format (`format`) | `convert`, `render`, `text`, `info <file>`, `encrypt`, `decrypt`; MCP `detect`, `convert`, `render`, `extract_text` |
| AI editing (`ai_editor`) | `run`; MCP `edit_*` tools |

There are two kinds of license.

### Online subscription (API key)

1. Get an API key at <https://officeapi.ai/account/>. New accounts start with a 14-day free trial; no card is
   required. Plans and prices: <https://officeapi.ai/pricing/>.
2. Activate:

   ```sh
   officeapi auth login                 # paste the key; input is hidden (a piped key is read from stdin)
   officeapi auth login --key <KEY>     # non-interactive; the key ends up in your shell history
   ```

   The key is checked with the license service before it is saved (if the service cannot be reached, the key is
   saved anyway, the command exits with code 53, and activation completes on the next call that reaches it). It is stored in `credentials.json` in the
   configuration directory (`OFFICEAPI_CONFIG_DIR`, else `$XDG_CONFIG_HOME/officeapi`, else `%APPDATA%\officeapi` on
   Windows, else `~/.config/officeapi`). On macOS / Linux the file must be readable only by you (mode 0600).
3. In CI and containers, set the environment variable `OFFICEAPI_API_KEY` instead; it takes precedence over the saved
   key.

How it works:

- OfficeAPI exchanges the key for a short-lived license certificate at `https://officeapi.ai/api/cli/verify` and
  caches it locally. When the service cannot be reached, the cached certificate keeps working until it expires (at
  most 12 hours).
- Each version can be used with a subscription for 12 months from its build (release) date. From 30 days before that date the
  CLI prints a reminder on stderr; after it, the CLI exits with code 3 (`license_version_expired`) and a download
  link. Upgrade to a newer version to continue.
- `officeapi auth logout` removes the saved key and the cached certificates.

### Offline license (perpetual)

An offline license is a certificate file (`officeapi-OSC-….okl`) from your order email. It never uses
the network. It covers every version whose version month (`YYMM`) is not later than the certificate's `maxVersion`,
permanently.

```sh
officeapi auth activate officeapi-OSC-XXXX.okl   # validates and saves the certificate(s)
officeapi auth deactivate OSC-XXXX               # removes one certificate (by OSC number or lid)
officeapi auth deactivate --yes                  # removes all saved certificates without asking
```

In CI and containers you can pass the certificate instead of activating it:

- `OFFICEAPI_LICENSE`: the certificate text (several certificates allowed);
- `OFFICEAPI_LICENSE_FILE`: path to a certificate file.

If an offline license source is present (`OFFICEAPI_LICENSE`, `OFFICEAPI_LICENSE_FILE` or a saved certificate),
OfficeAPI uses it and does **not** fall back to the online subscription. To switch back to the subscription, run
`officeapi auth deactivate` or unset those variables.

`auth activate` merges the file with certificates saved before (at most 16) and leaves the original file untouched;
keep it as a backup.

### Checking the status

```sh
officeapi auth status          # human-readable
officeapi auth status --json   # machine-readable
```

Exit code 0 means activated, 3 means something needs your attention (the message includes a link), 53 means the
license service could not be reached and there is no valid cached certificate. With a subscription, `auth status`
always contacts the license service.

## Quick start

```sh
officeapi info                                   # version, license, fonts and supported conversions
officeapi info report.doc                        # format, encryption, possible targets

officeapi convert report.doc report.docx         # legacy → OOXML
officeapi convert report.docx report.pdf         # needs fonts
officeapi convert slides.pptx slides.odp
officeapi convert invoice.pdf invoice.docx       # layout is rebuilt (lossy)
officeapi convert invoice.pdf invoice.ofd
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

AI editing with an Office.js script (requires a plan that includes AI editing):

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

Run `officeapi <command> --help` for all options.

## MCP server setup

`officeapi mcp --stdio` runs an MCP server over stdin / stdout. Tools: `detect`, `convert`, `render`, `extract_text`,
`capabilities`, plus the AI editing tools `edit_open`, `edit_run`, `edit_outline`, `edit_inspect`, `edit_render`,
`edit_save`, `edit_api_reference` and `edit_close`.

- **`--root <DIR>`** (repeatable) limits which directories the tools may read and write. The default is the server's
  current directory, which desktop apps do not let you choose, so always pass `--root` there. Relative paths in tool
  calls are resolved against the first root.
- The server starts without a license. Tools that need one return error code 3 (with a link) or 53. After you run
  `officeapi auth login` in a terminal, the next tool call succeeds; no restart is needed.
- The server reads the same saved credentials, offline certificates and fonts as the CLI. If you have already run
  `officeapi auth login` and set `OFFICEAPI_FONT_DIR` system-wide, the `env` block below is optional. Desktop apps
  often do not inherit variables from your shell profile, so setting them in the MCP config is the reliable way.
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
        "OFFICEAPI_FONT_DIR": "/path/to/okfont-basic-v1",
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
        "OFFICEAPI_FONT_DIR": "/path/to/okfont-basic-v1",
        "OFFICEAPI_API_KEY": "${env:OFFICEAPI_API_KEY}"
      }
    }
  }
}
```

### Claude Code

```sh
claude mcp add officeapi -- officeapi mcp --stdio --root ~/docs
```

Other MCP clients that start stdio servers work the same way: command `officeapi`, arguments
`mcp --stdio --root <DIR>`.

## Versions, pinning and upgrades

Versions are calendar versions `YYMM.MINOR.PATCH`: `YYMM` is the UTC year and month of the release, `MINOR` counts
feature releases and `PATCH` fix releases within that month. Example: `2612.0.0` is the first release of December 2026;
the next feature release that month would be `2612.1.0`. There is no version for a month without a release.

- `latest` (`releases/latest`, the install script default) is the newest regular release.
- Exception fixes such as `2612.0.1-rc.1` are published only for severe problems (security, data loss) on an older
  month line. They are marked as pre-releases and never become `latest`. Install them only if you stay on that month
  line, for example because of an offline license.
- Installing by month (`OFFICEAPI_VERSION=2612`) picks the newest release whose version month is at most that month,
  including exception fixes. If that month has no release, the newest earlier one is used.

Which version to use:

| You have | Recommendation |
|---|---|
| Online subscription | Use `latest` and upgrade regularly: each version works with a subscription for 12 months from its release date. |
| Offline (perpetual) license | Install by the `maxVersion` month of your certificate (`OFFICEAPI_VERSION=<YYMM>`) or pin a full version. Do not use `latest`: a newer version outside your certificate exits with code 3 (`license_version_not_covered`). If you use a plugin package, turn off automatic plugin updates. |
| CI pipelines and Dockerfiles | Pin a full version, for example `OFFICEAPI_VERSION=2612.0.1` or `.../releases/download/v2612.0.1/<file>`, and keep `SHA256SUMS` verification. |

To upgrade, run the install script again (or download the new archive and replace the executable), then check
`officeapi --version`. Saved credentials, certificates and fonts are kept.

Releases are never deleted. A release that turns out to be broken is changed to a pre-release, so `latest` falls back
to the previous version.

## Troubleshooting

### Exit codes

| Code | Meaning | `kind` in `--json` output |
|---|---|---|
| 0 | Success | — |
| 1 | General failure: read / write error, no fonts configured, conversion failed, script failed, internal license check error | `failed`, `script_failed`, `build_invalid`, `license_error` |
| 2 | Invalid command-line arguments | `usage` |
| 3 | The license needs your attention (not activated, key invalid or revoked, trial or subscription ended, payment failed, account disabled, plan lacks the capability, wrong system clock, this version expired, offline certificate invalid / revoked / not covering this version). The message includes a link. | `license_not_activated`, `license_key_invalid`, `license_key_revoked`, `license_trial_ended`, `license_subscription_ended`, `license_payment_failed`, `license_account_disabled`, `license_not_in_plan`, `license_clock_wrong`, `license_version_expired`, `license_test_key`, `license_credentials_insecure`, `license_invalid`, `license_revoked`, `license_wrong_product`, `license_version_not_covered`, `license_source_unreadable` |
| 10 | Invalid input or arguments: content does not match the extension, output has no extension or is a directory, output already exists, script calls the wrong document type, more than 16 offline certificates | `invalid_input`, `path_denied`, `license_too_many_certificates` |
| 11 | The file is encrypted and the password is missing or wrong | `encrypted` |
| 12 | Unsupported: conversion direction, writing doc / xls / ppt / rtf, rendering PDF / OFD | `unsupported` |
| 53 | Online subscription: the license service is unreachable, returned an unexpected answer or rate-limited the request, and there is no valid cached certificate | `license_service_unreachable`, `license_service_unavailable`, `license_rate_limited`, `license_unreachable` |

On failure, stderr shows `error: <message>`, often followed by `hint: <what to do>` and `see: <link>`.

### `no fonts configured`

Font-dependent commands (to PDF / OFD, `render`, `--outline-recognition`) exit with code 1. Set
`OFFICEAPI_FONT_DIR` to the `okfont-basic-v1` directory as described in [Fonts](#fonts), then check with
`officeapi info`. For MCP clients, set the variable in the server's `env` block.

### License errors

- `license_not_activated`: run `officeapi auth login`, set `OFFICEAPI_API_KEY`, or activate an offline certificate.
- `license_trial_ended` / `license_subscription_ended` / `license_payment_failed`: subscribe or renew on the website;
  the key stays the same.
- `license_not_in_plan`: your plan does not include the capability (for example AI editing); upgrade at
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

## Pricing

| | |
|---|---|
| **Subscription** (command line and MCP) | $10 a month or $100 a year, per person, on all your own machines. 14 days free, no card. [Details](https://officeapi.ai/pricing/) |
| **SDK licence** (the engine inside your own product) | Internal $1,199, Distribution $3,599. [Details](https://officeapi.ai/integrate/#sdk) |
| **Offline (perpetual) licence** | For machines that cannot reach the internet. Write to [officeapi@officeapi.ai](mailto:officeapi@officeapi.ai). |

## Support and links

- Support: [officeapi@officeapi.ai](mailto:officeapi@officeapi.ai)
- Documentation: <https://officeapi.ai/docs/>
- Account and API keys: <https://officeapi.ai/account/>
- Plans and pricing: <https://officeapi.ai/pricing/>
- Downloads: <https://officeapi.ai/download/> (all releases), `https://officeapi.ai/download/cli/<YYMM>` (by month)
- Terms: <https://officeapi.ai/terms/>
