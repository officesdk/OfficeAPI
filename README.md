<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo-light.svg" alt="OfficeAPI" width="260">
</picture>

### Let your AI agent edit PowerPoint, Word and Excel files

One binary, no dependencies. No Microsoft Office, no LibreOffice, no browser.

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

## What it does

- **Lossless edits** to .pptx, .docx and .xlsx. It changes the original file in place, with no conversion in
  between. Everything the script did not touch comes back as it was: formatting, tracked changes, comments, charts.
- **The agent checks its own work.** A built-in layout engine renders every page to PNG or PDF and reports layout
  problems in slides and Word documents (text overflow, overlap, off-slide shapes, missing fonts), so the agent fixes
  them before it hands the file back.
- **Office.js, the API your agent already knows.** The same scripts as a Microsoft Office add-in (`PowerPoint.run`,
  `Word.run`, `Excel.run`). No new commands to learn.
- **One binary, no dependencies.** A command-line tool and an MCP server in one file. No Office, LibreOffice,
  headless browser, Python or Java underneath. Your files stay on your machine. macOS, Linux and Windows.

## Get started

```sh
curl -fsSL https://officeapi.ai/install.sh | sh   # macOS and Linux
officeapi auth login                              # paste the API key from your officeapi.ai account
claude mcp add officeapi -- officeapi mcp         # connect Claude Code
```

On Windows (x64 and ARM64), install from PowerShell instead of the first line, then open a new terminal for the
other two:

```powershell
powershell -ExecutionPolicy Bypass -c "irm https://officeapi.ai/install.ps1 | iex"
```

The installer also fetches the font pack (about 20 MB). Set `OFFICEAPI_SKIP_FONTS=1` to skip it. Manual downloads for
every platform are on [Releases](https://github.com/officesdk/OfficeAPI/releases).

Or run a script yourself:

```sh
officeapi run deck.pptx fix.js --save deck-fixed.pptx
officeapi render deck-fixed.pptx --out-dir previews
```

Setup for Cursor, Claude Desktop and other MCP clients, the command reference and troubleshooting are in the
documentation at [officeapi.ai/docs](https://officeapi.ai/docs/).

## When to use OfficeAPI

| You use today | It is enough when | Use OfficeAPI when |
| --- | --- | --- |
| [python-pptx](https://github.com/scanny/python-pptx) | You generate simple decks from data and don't need to see them | You edit decks people already made and need PNG or PDF of each slide and a text-overflow report ([more](https://officeapi.ai/alternatives/python-pptx/)) |
| [OfficeCLI](https://github.com/iOfficeAI/OfficeCLI) | You want free and open source and mostly create new files | You need PDF export, old .ppt and .doc files, Office.js scripts, or slide previews closer to PowerPoint ([more](https://officeapi.ai/alternatives/officecli/)) |
| LibreOffice headless, unoconv | You need a free converter for many formats | You want PPTX to PDF and PNG on a server with one program, and a note when a font is missing ([more](https://officeapi.ai/alternatives/libreoffice-headless/)) |

In our tests, slide previews scored 0.978 similarity to PowerPoint's own export (LibreOffice 0.925, OfficeCLI 0.830; one
table slide, 16 December 2026), and four slides rendered to PNG in 0.19 s against 3.58 s for LibreOffice (median of 5
runs, 21 December 2026). Method: [officeapi.ai/compare](https://officeapi.ai/compare/).

Pricing: 14-day free trial, then $10/month ([pricing](https://officeapi.ai/pricing/)).

## Support

Questions: [help@officeapi.ai](mailto:help@officeapi.ai). Bugs: open an issue ([SUPPORT.md](SUPPORT.md)). Security:
[SECURITY.md](SECURITY.md). License: [LICENSE](LICENSE). Also listed on
[Glama](https://glama.ai/mcp/servers/officesdk/OfficeAPI).
