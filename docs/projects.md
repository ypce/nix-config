# Projects

A few rules, kept small enough to remember. The rest is up to you.

## One place

Everything that you keep for a reason goes in `~/Projects`: notes, tasks,
files, and code.

Two things stay outside:

- Things that you did not sort yet stay in `~/Downloads`.
- App libraries (photos, music, mail) stay where the app keeps them.

## Notes

A note is a Markdown file that is not in a git repo. It needs no marker.

- Markdown in a repo belongs to the repo: READMEs, changelogs, plans. `p` and
  `t` do not show it.
- One exception: the hub of a project that is a repo (see Projects).
- The first `#` heading is the title. If there is no heading, the file name
  is the title.

## Projects

A project starts as one note:

```
~/Projects/camera.md
```

When it needs more, it becomes a folder. The note with the folder name is the
hub, the way into the project:

```
~/Projects/camera/
  camera.md        hub
  buying.md        note
  manual.pdf
  raw-tools/       code, with its own .git
```

- The code of a project goes in the project folder, in its own repo.
- A project can be the repo itself. Its hub has the same place and name:
  `camera/camera.md`. Keep it out of git with a line `/camera.md` in
  `.git/info/exclude`: that file is local, so the repo's `.gitignore` stays
  as it is.
- A tool that serves many projects is a project of its own.
- A folder in a project can be a project too.
- If the order matters, put a number first: `1-research/`.
- When a project is done, move it to `.archive/` next to it. `p` and `t` do
  not show hidden folders.

A hub that grows usually has these sections: Status, Decisions (with the
reason), Open questions, To do, Log.

## Tasks

A task is a line in a note:

```markdown
- [ ] Call the supplier 📅 2026-12-18
```

`📅` gives the task a date. The date puts the task on the agenda.

Tasks that belong to no project go in `~/Projects/projects.md`.

### What `t` needs

`t` shows each note that has a task. It reads the note line by line:

- Each heading is a column.
- Only a task at the start of a line counts. An indented task is plain text.
  When a task needs steps, give the steps their own note and link to it:
  `- [ ] [Ship the API](api.md)`. In `t`, the task opens `api.md`.
- It does not know code blocks. Keep `#` lines and `- [ ]` lines out of code
  blocks in a note that has tasks.
- Check tasks and clear them. Do not move cards between columns: a move puts
  the line under a different heading of the note.

## Links

Link with a path: `[buying](camera/buying.md)`. Names can repeat in different
folders. A path cannot.

## Tools

| Tool | Use |
|---|---|
| `k` | `kak`: write. All changes happen here. |
| `t` | tuiboard: see the tasks and the agenda. |
| `p` | Find a note by title and open it in `kak`. |
| `pg TEXT` | Search the notes. |

In `kak`:

- `add-task` (`space a`) adds a task to the hub of the project you are in,
  else to `projects.md`.
- `toggle-task` (`space t`) checks a task or clears it.
- `space n` then `p` or `g`: the same as `p` and `pg`, without leaving `kak`.

There is no index. `p` and `t` look at the files each time they start.

## AI

`~/Projects/CLAUDE.md` holds this page. Claude Code reads it when it starts
anywhere in `~/Projects`.

An agent follows the same rules as you. It writes Markdown outside a repo
only when you ask for a note.
