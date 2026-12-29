---
name: edit-office-files
description: Edit an existing .pptx, .docx or .xlsx file with the OfficeAPI MCP server, render it, and check the layout before saving. Use when the user asks to change, translate, fill in or review a PowerPoint, Word or Excel file they already have.
license: Proprietary. See https://officeapi.ai/terms/
compatibility: Requires the officeapi program (macOS, Linux or Windows) and an OfficeAPI API key.
---

# Edit Office files with OfficeAPI

Requires the `officeapi` program, signed in once with `officeapi auth login` (on servers and CI, an API key in `OFFICEAPI_API_KEY`). If the OfficeAPI tools are missing or report that OfficeAPI is not activated, point the user to https://officeapi.ai/docs/ and stop.

The tools read and write files inside the folder Claude Code was started in.

1. `edit_open` the file, then `edit_outline` to see its slides, paragraphs or sheets.
2. `edit_run` an Office.js script (`PowerPoint.run`, `Word.run` or `Excel.run`) that changes only what the user asked for. Look up unfamiliar calls with `edit_api_reference`.
3. `edit_render` the pages you changed and look at them.
4. For slides and Word documents, run `edit_inspect`. Fix the errors on the pages you changed and inspect again. Tell the user about problems on other pages instead of changing them.
5. `edit_save` to a new file name unless the user asked to overwrite, then `edit_close`.
6. Tell the user what changed and where the file is.
