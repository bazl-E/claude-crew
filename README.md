<div align="center">

# Claude Crew

**One Claude Code session leads. A crew of your other Claude accounts does the heavy lifting.**

Set up as many Claude accounts on one machine as you like, give each a name, talk to any of them by name,
and hand them long jobs that keep running even when you close the app.

![license](https://img.shields.io/badge/license-MIT-blue)
![platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux-lightgrey)
![Claude Code skill](https://img.shields.io/badge/Claude%20Code-skill-d97757)

<sub>From the maker of <a href="#more-apps-from-the-maker-of-claude-crew">Pizazoo and Alcove</a></sub>

</div>

---

```text
You:    Set up two crew accounts for me.
Claude: Added worker1 and worker2. Please sign each one in yourself:
          crew login worker1     (a browser opens; use the account meant for worker1)
        ...
        Your crew:
          worker1  signed in  ana.work@example.com   weekly 4% used, resets Thu 04:30
          worker2  signed in  ana.side@example.com   weekly 11% used, resets Wed 04:30

You:    Rename worker2 to reviewer, then ask reviewer what it thinks of my last commit.
Claude: [reviewer] The retry loop in fetch.ts never backs off, so ...

You:    Have the crew run the full test suite and fix what fails. Ping me if a design choice comes up.
Claude: Started job shop-tests1 on worker1 (it has the most weekly room). I'll tell you when it reports.
```

## Why we made it

Claude Crew came out of a long solo game project. One Claude Code session acted as the lead: it wrote the plans,
reviewed every change and made the calls, while other sessions did the slow work (test sweeps, balance runs,
animation fixes) for hours at a time. Four problems kept coming back:

1. **One account's limits ran out mid-week.** The lead and its helpers all drew from the same 5-hour and weekly
   windows. Work stopped until the reset.
2. **Restarting the app killed the helpers.** Jobs started from a session died with it, along with their test runs.
3. **Sessions on different accounts cannot see each other.** The lead could not ask a helper a question, and a
   helper could not ask the lead for a decision.
4. **Nobody knew who had room left.** Usage was visible only from inside each account.

So we built a small tool and a skill around Claude Code's own command line:

- Each crew member is a separate Claude account in its own settings folder (`CLAUDE_CONFIG_DIR`), so its sign-in,
  usage and sessions stay apart.
- Jobs start detached, in their own process session, so the lead can close, crash or restart without stopping them.
- A plain-text mailbox (an outbox and an inbox per job) lets the lead and its helpers talk while they work.
- Usage comes from Claude Code's own stream-json events, so the lead can see every account's 5-hour and weekly
  windows and send new work where there is room.

The same approach ran a crew of three accounts for weeks: dozens of jobs, pauses for power cuts and travel, usage limits,
expired logins, network drops. The rules and fixes in the skill are what we learned doing it.

## What you get

| | |
|---|---|
| **Any number of accounts** | `worker1`, `worker2`, ... or names you choose (`reviewer`, `builder`, `night-shift`). Rename any time. |
| **Guided setup** | Tell Claude "set up two crew accounts". It adds them and walks you through signing each one in. It never types your email or password. |
| **Talk by name** | "Ask reviewer ..." runs `crew chat reviewer "..."`. Each name keeps its own ongoing conversation. |
| **Detached jobs** | Long work runs on the account with the most weekly room, survives app restarts, and reports back through its mailbox. |
| **Usage at a glance** | Every account's 5-hour and weekly use with reset times, and a cheap probe to refresh it. |
| **Recovery built in** | Auto-resume after a usage limit, waiters for jobs parked on long runs, moving a job to another account with its whole conversation. |
| **Your rules everywhere** | Your global `CLAUDE.md` is copied into each account, so helpers follow the same rules as the lead. |

## How it works

```mermaid
flowchart LR
    U([You]) <--> L["Lead session<br/>(your main account)"]
    L -- "crew chat reviewer" --> R["reviewer<br/>~/.claude-crew/accounts/reviewer"]
    L -- "crew job start" --> W1["worker1<br/>detached job"]
    L -- "crew job start" --> W2["worker2<br/>detached job"]
    W1 -- "outbox" --> L
    L -- "inbox" --> W1
    W2 -- "outbox" --> L
    L -. "crew usage" .-> R & W1 & W2
```

- **Accounts.** `crew add` creates a settings folder per account under `~/.claude-crew/accounts/<name>/`. `crew login`
  runs Claude Code's own `auth login` with that folder, so the sign-in lives only there. You can also adopt a folder
  you already use: `crew add old --config-dir ~/.claude-old`.
- **Chats.** `crew chat <name> "message"` runs Claude Code in print mode as that account and resumes the same session
  every time, so it remembers the conversation.
- **Jobs.** `crew job start` writes the prompt (with the job contract on top), picks an account, and starts a runner in
  its own process session with `nohup`. The transcript, session id, status and mailbox live in `~/.claude-crew/jobs/`.
- **Usage.** Claude Code's stream-json output carries `rate_limit_event` records (utilization and reset time per
  window). `crew usage` reads the newest one per account; `--probe` asks for a fresh one with a one-word Haiku call.

## Requirements

- macOS or Linux, bash, and `python3`
- [Claude Code](https://docs.claude.com/en/docs/claude-code/overview) installed (the `claude` command, the desktop
  app, or the VS Code extension; `crew` finds the newest one, or set `CREW_CLAUDE_BIN`)
- One Claude account per crew member (Pro, Max, Team or Enterprise seats, each with its own sign-in)

## Install

```bash
git clone https://github.com/bazl-E/claude-crew.git
cd claude-crew
./install.sh          # add --link to also get a `crew` command in ~/.local/bin
```

This copies the skill to `~/.claude/skills/claude-crew`. Claude Code picks it up in new sessions. To install it for
one project only: `CLAUDE_SKILLS_DIR=/path/to/project/.claude/skills ./install.sh`. Run the same command again to
update.

## Quick start

Open Claude Code and say:

> Set up two crew accounts for me.

Claude will:

1. check your machine (`crew doctor`),
2. ask how many accounts and what to call them (default `worker1`, `worker2`),
3. add each one and ask **you** to sign it in, in a terminal (or with `!` in the Claude Code prompt):

   ```bash
   ~/.claude/skills/claude-crew/bin/crew login worker1
   ```

   A browser opens; sign in with the Claude account you want `worker1` to be. Use a different account for each name.
4. confirm each sign-in (`crew list`) and say hello to each account,
5. show your crew with its usage.

Then just talk:

> Ask worker1 to explain what `src/cache.ts` does.
> Have the crew fix the failing tests on the `checkout` branch. Message me before changing any API.
> How much weekly usage does each account have left?

## Talking to an account by name

```bash
crew chat reviewer "Review the diff on this branch for race conditions."
crew chat reviewer "Now suggest a test for the worst one."      # same conversation, it remembers
crew chat reviewer --new "Start fresh: summarize README.md."     # a new conversation
crew chat auto "Draft release notes from the last 20 commits."  # whoever has the most weekly room
```

The reply prints as `[reviewer] ...`. Chats run in your current folder, with that account's own rules and tools.

## Running jobs

Write what you want in a file:

```markdown
# shop-tests1: make the test suite green on the checkout branch
Repo: ~/code/shop, branch checkout. Report file: ~/code/shop/REPORT-shop-tests1.md
Done means: `npm test` passes; each fix has its own commit.
Constraints: do not change the public API in src/api/; do not push.
Ask me (DECISION NEEDED) before: deleting a test, adding a dependency.
Finish with: status, commits, test results, concerns.
```

Then (or just ask Claude to do it):

```bash
crew job start shop-tests1 ~/code/shop prompt.md   # picks the account with the most weekly room
crew job watch shop-tests1                         # waits; prints the job's next message
echo "Yes, add the dependency." > ~/.claude-crew/jobs/shop-tests1.inbox
crew job status                                    # every job: running?, last run, last message
crew job resume shop-tests1 -m "Also update the changelog."
crew job stop shop-tests1
```

Every job reads [`contract.md`](skills/claude-crew/contract.md) first: how to use the mailbox, keep a resume note,
commit safely and behave on a shared machine.

## Usage

```bash
crew usage            # each account's 5-hour and weekly use, reset times, and how old the reading is
crew usage --probe    # refresh with one tiny Haiku call per account
```

```text
worker1      five_hour    0% used, resets Sun 20 Dec 04:40
worker1      seven_day    4% used, resets Thu 24 Dec 04:30
worker1: reading is 0.0 h old
reviewer     five_hour    9% used, resets Sun 20 Dec 04:30
reviewer     seven_day   13% used, resets Wed 23 Dec 04:30
reviewer: reading is 0.0 h old
```

Your main account's usage is in Claude Code itself (`/usage` or the app's usage panel).

## Command reference

| Command | What it does |
|---|---|
| `crew doctor` | Checks python3, the Claude binary and the crew folder |
| `crew add [name] [--config-dir DIR]` | Adds an account (next free `workerN` if no name) |
| `crew login <name> [--email E] [--sso] [--console]` | Signs it in (you run this; a browser opens) |
| `crew list` | Every account: signed in?, email, login expiry, settings folder |
| `crew rename <old> <new>` | Renames an account (chats, jobs and readings follow) |
| `crew remove <name> [--purge]` | Removes it from the crew; `--purge` also deletes a crew-made settings folder |
| `crew logout <name>` | Signs it out |
| `crew usage [--probe] [name...]` | 5-hour and weekly usage with reset times |
| `crew run <name> [claude args]` | Opens Claude Code as that account |
| `crew chat <name\|auto> [--new] [--model M] "text"` | Talks to an account; the conversation persists |
| `crew job start <job> <cwd> <prompt> [--account N] [--model M] [--add-dir D] [--permission-mode M]` | Starts a detached job |
| `crew job watch <job>` | Waits for the job's next message (run it in the background) |
| `crew job resume <job> (<file> \| -m "text")` | Continues a job that ended its turn |
| `crew job status [job]` / `crew job stop <job>` | Lists jobs / stops one |
| `crew job wait <job> <carry> <pid>...` | Resumes a parked job when its own runs end |
| `crew job autoresume <job>` | Resumes a job after its usage limit resets |
| `crew job move <job> <name>` | Moves a stopped job to another account, conversation intact |
| `crew sync-rules [name...]` | Copies your global `CLAUDE.md` into the accounts |

Settings: `CREW_HOME` (default `~/.claude-crew`), `CREW_CLAUDE_BIN`, `CREW_MODEL`, `CREW_PERMISSION_MODE`
(default `auto` where your Claude Code has it, else `acceptEdits`), `CREW_SYNC_RULES=0`.

## Lessons learned (built into the skill)

- **Keep the lead light.** Subagents started inside a session bill that session's account. Put heavy work on the crew.
- **Detach everything long.** Anything started from a session's shell dies with the app. Crew jobs do not.
- **Always watch, always wake.** A job with nobody watching its outbox, or parked on a long run with no waiter,
  sits idle forever. `crew job watch` and `crew job wait` exist for exactly this.
- **Logins expire.** A job ending with "Failed to authenticate" means its sign-in lapsed. Claude asks you to run
  `crew login <name>`; it never signs in for you.
- **Readings go stale.** Usage comes from each account's last run. `crew usage --probe` refreshes it for a few tokens.
- **Pace by the week.** Look at every account before heavy work and spread jobs so none runs dry before its reset.

## Responsible use

Each crew account keeps its own limits; Claude Crew does not bypass, pool or raise any limit. Use only accounts you
own or are allowed to use, and follow [Anthropic's terms](https://www.anthropic.com/legal) and your organization's
policies (for example, team seats are usually meant for one person each). Claude Crew never signs in for you, never
handles your password, and never prints tokens: sign-ins happen in Claude Code's own browser flow.

## Testing

```bash
bash tests/run.sh
```

The tests use a fake `claude` command, so nothing signs in and no tokens are spent. They cover adding, signing in,
renaming and removing accounts, usage readings and probes, chats that remember, picking the account with the most
room, detached jobs, the mailbox, resume, stop, waiters, moving a job between accounts, rule syncing, and macOS's
older bash 3.2. A GitHub Actions workflow (`.github/workflows/test.yml`) runs them on macOS and Ubuntu.

## Uninstall

```bash
rm -rf ~/.claude/skills/claude-crew ~/.local/bin/crew
```

`~/.claude-crew` holds your crew's sign-ins, chats and job logs. Sign each account out first if you like
(`crew logout <name>`), then delete that folder when you no longer need it.

## FAQ

**Does this give me more usage than I pay for?** No. Every account has exactly its own limits. Crew only makes it
easy to see them and to send work to the account that has room.

**Can the crew accounts use my skills and MCP servers?** Not automatically: each account has its own settings folder.
Your global `CLAUDE.md` is copied in; install skills or MCP servers into an account with `crew run <name>` if you
want them there.

**Does it work with the Claude desktop app?** Yes. The lead can be any Claude Code session (desktop app, terminal or
editor). Crew accounts run through the Claude Code command line that ships with any of them.

**Windows?** Not yet. It needs bash and POSIX process sessions; WSL should work but is untested.

## More apps from the maker of Claude Crew

Claude Crew is free and MIT-licensed. It comes from [Pizazoo](https://pizazoo.com/?utm_source=github&utm_medium=readme&utm_campaign=claude-crew), which makes small,
private apps for Mac, iPhone and iPad. If the crew saves you some time, these might too:

<table>
  <tr>
    <td width="50%" align="center" valign="top">
      <a href="https://pizazoo.com/?utm_source=github&utm_medium=readme&utm_campaign=claude-crew"><img src=".github/assets/apps/pizazoo.png" width="88" height="88" alt="Pizazoo app icon"></a><br>
      <b><a href="https://pizazoo.com/?utm_source=github&utm_medium=readme&utm_campaign=claude-crew">Pizazoo</a></b><br>
      <sub>Screenshot organizer for Mac, iPhone and iPad</sub>
      <p>Sorts every screenshot into receipts, codes, chats, travel and more on its own, right on
      your device. Find any screenshot by the words in it. No account needed.</p>
      <a href="https://pizazoo.com/download/?utm_source=github&utm_medium=readme&utm_campaign=claude-crew">Mac</a> ·
      <a href="https://apps.apple.com/app/id6800687784">iPhone and iPad</a>
    </td>
    <td width="50%" align="center" valign="top">
      <a href="https://alcovetasks.com/?utm_source=github&utm_medium=readme&utm_campaign=claude-crew"><img src=".github/assets/apps/alcove.png" width="88" height="88" alt="Alcove app icon"></a><br>
      <b><a href="https://alcovetasks.com/?utm_source=github&utm_medium=readme&utm_campaign=claude-crew">Alcove</a></b><br>
      <sub>Tasks and notes for Mac, iPhone and iPad</sub>
      <p>A calm to-do list, daily planner and notes app. Capture tasks in plain words, plan your week
      on a calendar, keep notes that do the maths, and move work along on boards.</p>
      <a href="https://apps.apple.com/app/id6817797913">Mac, iPhone and iPad</a>
    </td>
  </tr>
</table>

## License

[MIT](LICENSE)
