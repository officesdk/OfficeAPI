<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo-light.svg" alt="OfficeAPI" width="260">
</picture>

### Let your AI agent edit PowerPoint, Word and Excel files

A local command-line tool and MCP server. No Microsoft Office, no LibreOffice.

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

- **Edits the file you already have.** Your agent writes Office.js (`PowerPoint.run`, `Word.run`, `Excel.run`);
  OfficeAPI applies it to the original file. Anything the script did not touch stays as it was.
- **Renders every page** to PNG or PDF with its own layout engine.
- **Reports layout problems** in slides and Word documents (text overflow, overlap, off-slide shapes, missing
  fonts), so the agent can fix them before it hands the file back.

Files are processed on your machine. macOS, Linux and Windows.

## Get started

```sh
curl -fsSL https://officeapi.ai/install.sh | sh   # macOS and Linux
officeapi fonts install                           # once, about 20 MB
officeapi auth login                              # paste the API key from your officeapi.ai account
claude mcp add officeapi -- officeapi mcp         # connect Claude Code
```

On Windows, download the zip for your CPU from [Releases](https://github.com/officesdk/OfficeAPI/releases), check it
against `SHA256SUMS`, unzip it and add the folder to your `PATH`.

Or run a script yourself:

```sh
officeapi run deck.pptx fix.js --save deck-fixed.pptx
officeapi render deck-fixed.pptx --out-dir previews
```

Setup for Cursor, Claude Desktop and other MCP clients, the command reference and troubleshooting are in the
documentation at [officeapi.ai/docs](https://officeapi.ai/docs/).

## Support

Questions: [help@officeapi.ai](mailto:help@officeapi.ai). Bugs: open an issue ([SUPPORT.md](SUPPORT.md)). Security:
[SECURITY.md](SECURITY.md). License: [LICENSE](LICENSE).
