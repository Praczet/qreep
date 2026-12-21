# Attention

Lets a program mark a Hyprland workspace in Qreep's bar when something on it is
broken. The bar half lives in `modules/bar/features/workspaces/`.

## The File

Write `$XDG_RUNTIME_DIR/qreep/attention/<name>.json`, delete it when all is well:

```json
{
  "schemaVersion": 1,
  "workspace": "vite",
  "level": "error",
  "title": "EOS",
  "message": "Unexpected token",
  "file": "src/app/entry.ts:42",
  "pid": 12345
}
```

| Field | Values |
| --- | --- |
| `workspace` | the Hyprland workspace name: `vite`, `5`, `special:magic`. Required. |
| `level` | `error` (red) or `warning` (amber). Required. |
| `title`, `message`, `file` | text for the tooltip, one line each |
| `pid` | the writer. Qreep drops the report within about 10 seconds once it is gone. |

Qreep creates the directory. If it is missing, Qreep is not running: write
nothing. Write to another name and rename into place, so nobody reads half a file.
The workspace must be on the bar already; a report does not conjure one up.

## Any Command

`qreep-attention` writes the file for you (`scripts/install` puts it in `~/.local/bin`):

```bash
qreep-attention run -- npm test
qreep-attention run --title "EOS types" -- npx tsc --noEmit
qreep-attention set --name backup "Backup disk is not mounted"
qreep-attention list
qreep-attention clear backup
```

`run` changes nothing about the command: same output, same exit code. If it fails,
the workspace of this terminal gets a red dot until the same command passes in the
same folder, you `clear` it, or you log out. Ctrl+C is not a failure.

The report names the program and its first plain words (`npm run test`), never the
options, because options sometimes hold passwords. Not for commands that never end,
such as `tsc --watch`: they have no exit code to go by.

Tests: `python3 tools/attention/test_attention.py`.

## Vite

`vite-attention.mjs` is a Vite plugin that does the above. Tested with Vite 6.4 and
8.2:

```js
import viteAttention from "/path/to/qreep/tools/attention/vite-attention.mjs";

plugins: [viteAttention({ name: "eos", title: "EOS", workspace: "vite" })];
```

It runs only in the dev server. It retries broken files on every save, so the dot
goes away without a browser open.

What it cannot see: type errors, because Vite throws types away unread, and files
no page has asked for yet, because Vite has not read those either.
