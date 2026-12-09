# 00 — First steps (your first 10 minutes)

You've installed the config (doc 02) and started `nvim` once. This page walks through
a normal session. Every key here is in doc 08.

**Space is the leader key.** Press `Space` and wait: a popup lists what comes next, grouped
by letter (`f` find, `g` git, `l` code, `d` debug, ...). You never need to memorize a key;
browse the popup until you know it.

## 1. Open a project

```bash
cd ~/src/my-project
nvim .
```

The first time you open a file of a language, its tools (language server, formatter,
linter, debugger) are installed in the background. A notification says when they're
ready. `:LangStatus` shows each language and what's installed.

## 2. Move around

| Do this | Keys |
|---|---|
| Toggle the file explorer | `Space e` (in it: `a` add, `d` delete, `r` rename, `?` all keys) |
| Find a file by name | `Space f f` |
| Search text in the project | `Space f g` |
| Recent files | `Space f r` |
| Next / previous open file (the tabs at the top) | `Shift+l` / `Shift+h` |
| Close the current file | `Space b d` |
| Jump between split windows | `Ctrl+h/j/k/l` |
| Jump back / forward | `Ctrl+o` / `Ctrl+i` |

The tabs at the top are open files (buffers), not Vim tab pages, so `:tabnext` doesn't
switch between them.

## 3. Write code

| Do this | Keys |
|---|---|
| Go to definition | `gd` |
| Find references | `grr` |
| Docs for the word under the cursor | `K` |
| Rename everywhere | `Space l r` |
| Code actions (quick fixes, imports) | `Space l a` |
| Errors on this line / next error | `Space l d` / `]d` |
| All errors in the project | `Space f d` |
| Completion | appears as you type; `Tab` next, `Enter` accept |
| Comment a line / selection | `gcc` / `gc` |

Files are formatted when you save. `Space c f` turns that off for the session.

## 4. Run and debug

1. Put a breakpoint on a line: `Space d b`.
2. Start: `Space d c`, then pick a configuration. Go, Rust, C#, Java and TypeScript/React
   are set up (doc 04, *Debugging per language*, lists what each one does).
3. Step with `Space d o` (over), `Space d i` (into), `Space d O` (out); stop with `Space d q`.

For a quick command, open a terminal: `Space t f` (floating) or `Space t h` (split). Leave
terminal mode with `Esc Esc`.

## 5. Git

Changed lines are marked in the left column. `]h` / `[h` jump between changes,
`Space g p` previews one, `Space g s` stages it, `Space g b` shows who wrote the line.

## 6. Make it yours

```vim
:UserConfig      " opens your own settings file (Space c u)
:Theme           " try themes for this session (Space u t)
```

Your settings live in `lua/user/`, which updates never touch. Doc 11 shows everything you
can change: theme, options, languages, keys, plugins.

## When something doesn't work

Run `:checkhealth core` (`Space c h`). It checks every language's requirements and tells you
the command that fixes each problem. Doc 07 has troubleshooting steps.
