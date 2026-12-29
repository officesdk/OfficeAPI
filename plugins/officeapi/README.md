# OfficeAPI for Claude Code

Let Claude edit the PowerPoint, Word and Excel files you already have. Claude changes the file with Office.js, renders the pages to PNG or PDF, and runs a layout check on slides and Word documents that reports text overflow, overlaps and missing fonts, so it can fix them before it saves.

Use it to translate a deck and keep its formatting, update the numbers in a report, fill in a Word template, or find the slides where text no longer fits.

## Set up

1. Install the `officeapi` program. On macOS or Linux:

   ```sh
   curl -fsSL https://officeapi.ai/install.sh | sh
   ```

   On Windows, run this in PowerShell, then open a new terminal:

   ```powershell
   powershell -ExecutionPolicy Bypass -c "irm https://officeapi.ai/install.ps1 | iex"
   ```

2. Create an API key on your [account page](https://officeapi.ai/account/). Then run this and paste the key when prompted (it is not shown as you type):

   ```sh
   officeapi auth login
   ```

   On servers and CI, set the `OFFICEAPI_API_KEY` environment variable instead.

3. In Claude Code, run these two commands, one after the other:

   ```text
   /plugin marketplace add officesdk/OfficeAPI
   ```

   ```text
   /plugin install officeapi@officeapi
   ```

4. Start Claude Code in the folder that holds your files and ask, for example: "Translate the title of slide 1 in deck.pptx into German, check the layout and save it as deck-de.pptx."

## Example

A translated slide where the longer German text ran over the cards and the footer, and the file Claude saved after one prompt. The red boxes mark what the layout check reported.

![Before: German text runs over the cards and other text. After: the same text fits, and the cards line up.](before-after.png)

```text
Slide 2 of warehouse-de.pptx was translated into German and the text no longer fits. Fix the slide: keep all the text, keep body text at 14 pt or larger, check it when you are done, and save it as warehouse-de-fixed.pptx.
```

## What is inside

- The `edit-office-files` skill, which tells Claude how to open, edit, render, check and save a file.
- The OfficeAPI MCP server. The plugin starts the `officeapi` program you installed, with `officeapi mcp`.

## Data

Files are opened and rendered on your machine and are not uploaded by OfficeAPI. About once an hour the program checks your API key with officeapi.ai and sends the key, its version and your platform. If the font pack is not installed, the program downloads it. Privacy policy: https://officeapi.ai/privacy/

OfficeAPI is proprietary software; see [LICENSE](LICENSE). Support: help@officeapi.ai
