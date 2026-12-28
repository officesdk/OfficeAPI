# OfficeAPI: edit PowerPoint, Word and Excel files from an AI agent or the command line

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo-light.svg" alt="OfficeAPI" width="260">
</picture>

**What it is.** OfficeAPI is a local command-line tool and MCP server. It edits existing .pptx, .docx and .xlsx files
with Office.js, renders pages to PNG or PDF, and reports text that overflows its box. It runs on macOS, Linux and
Windows without Microsoft Office, LibreOffice or a browser.

**When to use it.** Your agent (Claude Code, Cursor, Codex or another MCP client) or your script has to change files
people already made, keep their formatting, and see the result before handing it back.

**How to install it.** Run the installer, set your API key, connect your agent: [Get started](#get-started).

14-day free trial with no card, then $10/month ([pricing](https://officeapi.ai/pricing/)). OfficeAPI is proprietary
software: this repository holds the releases and documentation, not the source code.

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

## What it does

- **Lossless edits** to .pptx, .docx and .xlsx. It changes the original file in place, with no conversion in
  between. Everything the script did not touch comes back as it was: formatting, tracked changes, comments, charts.
- **The agent checks its own work.** A built-in layout engine renders every page to PNG or PDF and reports layout
  problems in slides and Word documents (text overflow, overlap, off-slide shapes, missing fonts), so the agent fixes
  them before it hands the file back.
- **Office.js, the API your agent already knows.** The same scripts as a Microsoft Office add-in (`PowerPoint.run`,
  `Word.run`, `Excel.run`). No new commands to learn.
- **One binary.** A command-line tool and an MCP server in one file. No Office, LibreOffice,
  headless browser, Python or Java underneath. Your files stay on your machine. macOS, Linux and Windows.

## Get started

1. Install on macOS or Linux:

   ```sh
   curl -fsSL https://officeapi.ai/install.sh | sh
   ```

   On a minimal Linux image (Docker, CI), install these system packages first. Debian and Ubuntu:
   `apt-get update && apt-get install -y libfontconfig1 libfreetype6`. RHEL and Amazon Linux:
   `dnf install -y fontconfig freetype tar gzip`.

   On Windows (x64 and ARM64), run this in PowerShell, then open a new terminal:

   ```powershell
   powershell -ExecutionPolicy Bypass -c "irm https://officeapi.ai/install.ps1 | iex"
   ```

2. [Start the trial](https://officeapi.ai/) with Google or GitHub, create an API key on your
   [account page](https://officeapi.ai/account/), and set it as `OFFICEAPI_API_KEY`
   (add the line to your shell profile to keep it for new terminals):

   ```sh
   export OFFICEAPI_API_KEY="paste-your-key-here"
   ```

3. Connect Claude Code:

   ```sh
   claude mcp add officeapi --scope user -e OFFICEAPI_API_KEY="$OFFICEAPI_API_KEY" -- officeapi mcp
   ```

   For Cursor, Claude Desktop and other MCP clients, add this to the client's MCP configuration:

   ```json
   {
     "mcpServers": {
       "officeapi": {
         "command": "officeapi",
         "args": ["mcp"],
         "env": { "OFFICEAPI_API_KEY": "paste-your-key-here" }
       }
     }
   }
   ```

The installer also fetches the font pack (about 20 MB). Set `OFFICEAPI_SKIP_FONTS=1` to skip it. Manual downloads for
every platform are on [Releases](https://github.com/officesdk/OfficeAPI/releases). The command reference and
troubleshooting are at [officeapi.ai/docs](https://officeapi.ai/docs/).

## Use as a Claude Code plugin

The plugin adds the OfficeAPI MCP server and a skill that tells Claude how to edit, render, check and save a file.
Install the program and set `OFFICEAPI_API_KEY` as above, skip the `claude mcp add` step, and run this in Claude Code:

```text
/plugin marketplace add officesdk/OfficeAPI
/plugin install officeapi@officeapi
```

The plugin files are in [plugins/officeapi](plugins/officeapi).

## Try it on the example deck

```sh
curl -fsSLO https://officeapi.ai/demo/officeapi-example.zip
unzip officeapi-example.zip
cd officeapi-example
```

Save this Office.js script as `retitle.js`:

```js
await PowerPoint.run(async (context) => {
  const shapes = context.presentation.slides.getItemAt(0).shapes;
  shapes.load("items/name");
  await context.sync();
  const title = shapes.items.find((shape) => shape.name === "Title");
  title.textFrame.textRange.text = "Q3 business review";
  await context.sync();
});
```

Edit the deck, render every slide, export a PDF and check the layout:

```sh
officeapi run deck.pptx retitle.js --save deck-edited.pptx
officeapi render deck-edited.pptx --out-dir previews
officeapi convert deck-edited.pptx deck-edited.pdf
officeapi run deck-edited.pptx inspect.js
```

The last command prints `4 slide(s): 0 error(s), 0 warning(s), 0 info`. Run it on `q3-overflow.pptx` from the same
folder and it reports a title where 1 of 2 lines fit, and exits with code 1.

## When to use OfficeAPI

| You use today | It is enough when | Use OfficeAPI when |
| --- | --- | --- |
| [python-pptx](https://github.com/scanny/python-pptx) | You generate simple decks from data and don't need to see them | You edit decks people already made and need PNG or PDF of each slide and a text-overflow report ([more](https://officeapi.ai/alternatives/python-pptx/)) |
| [OfficeCLI](https://github.com/iOfficeAI/OfficeCLI) | You want an open-source tool and mostly create new files | You need PDF export, old .ppt and .doc files, Office.js scripts, or slide previews closer to PowerPoint ([more](https://officeapi.ai/alternatives/officecli/)) |
| LibreOffice headless, unoconv | You want an open-source converter for many formats | You want PPTX to PDF and PNG on a server with one program, and a note when a font is missing ([more](https://officeapi.ai/alternatives/libreoffice-headless/)) |

In our tests, slide previews scored 0.978 similarity to PowerPoint's own export (LibreOffice 0.925, OfficeCLI 0.830; one
table slide, 16 December 2026), and four slides rendered to PNG in 0.19 s against 3.58 s for LibreOffice (median of 5
runs, 21 December 2026). Method: [officeapi.ai/compare](https://officeapi.ai/compare/).

## Common questions

### How can I let Claude Code edit an existing PowerPoint file without breaking the layout?

Connect OfficeAPI as an MCP server. Claude Code opens the .pptx, edits the shapes you ask it to change, renders the
slides, and runs a layout check that lists text overflow, overlaps, off-slide shapes and missing fonts. It can fix what
the check finds before it saves. See the [PowerPoint MCP server guide](https://officeapi.ai/guides/powerpoint-mcp-server/),
[Claude's pptx skill, the PowerPoint add-in and MCP compared](https://officeapi.ai/guides/claude-powerpoint-skill/), and
[translating a deck while keeping its formatting](https://officeapi.ai/guides/translate-powerpoint-keep-formatting/).

### Is there an MCP server for editing Word and PowerPoint documents?

Yes. `officeapi mcp` is one local stdio server for Word, PowerPoint and Excel files, with 13 tools. An agent
can open a document, run an Office.js script on it, render it, check the layout and save it, or convert a file and
extract its text. Files are processed on your machine. See [OfficeAPI for agents](https://officeapi.ai/agents/).

### What is an alternative to OfficeCLI?

OfficeAPI, if your agent edits files that already exist and you need PDF export, old .ppt and .doc files, or Office.js
scripts. OfficeCLI is open source and a good fit when you mostly create new files. See
[OfficeAPI and OfficeCLI side by side](https://officeapi.ai/alternatives/officecli/) and
[all alternatives](https://officeapi.ai/alternatives/).

### Can I run Office.js without Microsoft Office?

Yes. `officeapi run <file> <script.js>` runs `PowerPoint.run`, `Word.run` and `Excel.run` scripts on a file with
OfficeAPI's own engine, on your computer, on a server or in CI. See
[Run Office.js without Office](https://officeapi.ai/guides/run-office-js-without-office/).

### How do I render PPTX to PNG on a server without LibreOffice?

`officeapi render deck.pptx --out-dir png` writes one PNG per slide, and `officeapi convert deck.pptx deck.pdf` writes a
PDF. Linux needs glibc 2.30 or newer, on x86_64 or ARM64, and the fontconfig and freetype libraries
([install commands](#get-started)). From Python, call it with `subprocess`:

```python
import subprocess
subprocess.run(["officeapi", "render", "deck.pptx", "--out-dir", "png"], check=True)
```

See [PPTX to PDF and PNG on Linux](https://officeapi.ai/guides/pptx-to-pdf-png-linux/) and
[detecting text overflow in .pptx files](https://officeapi.ai/guides/detect-text-overflow-pptx/).

### How much does OfficeAPI cost?

A 14-day free trial with no card when you sign up with Google or GitHub, then $10 a month or $100 a year per person. To
build it into your own product, see [SDK licensing](https://officeapi.ai/integrate/).

## Support

Questions: [help@officeapi.ai](mailto:help@officeapi.ai). Bugs: open an issue ([SUPPORT.md](SUPPORT.md)). Security:
[SECURITY.md](SECURITY.md). License: [LICENSE](LICENSE). Also listed on
[Glama](https://glama.ai/mcp/servers/officesdk/OfficeAPI).
