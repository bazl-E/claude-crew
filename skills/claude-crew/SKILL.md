---
name: claude-crew
description: Use when the user wants to set up, sign in, rename, list or remove extra Claude Code accounts on this machine; to talk to one of those accounts by name; to run heavy or long work as a detached job on another account; to check any account's 5-hour or weekly usage and reset times; or when a crew job hits a usage limit, a lapsed login, or goes quiet.
---

# Claude Crew

## Overview
A crew is a set of named Claude Code accounts on one machine (`worker1`, `worker2`, or names the user picks), each
signed in to a different Claude account with its own settings folder, usage limits and sessions. You, the session
the user is talking to, stay the lead: plan, review, decide. Heavy or long work goes to crew accounts as detached
jobs, and the user can talk to any account by name. `main` always means the user's normal account.

The tool is `bin/crew` in this skill's folder (the skill loader shows the folder as its base directory; usually
`~/.claude/skills/claude-crew/bin/crew`). Below, `crew` means that full path.

## Setting up a crew (walk the user through it)
1. Run `crew doctor`. Fix anything it reports (python3, the Claude binary) before going on.
2. Ask how many accounts they want and whether to keep the default names (`worker1`, `worker2`, ...) or pick their
   own (`reviewer`, `builder`, `night-shift`). Each needs its own Claude account (its own email). The same account
   signed in twice shares one usage limit.
3. For each account: run `crew add <name>` (with no name, `crew add` takes the next free `workerN`). Then ask the
   user to sign it in themselves, in a terminal (the Terminal app, their editor's terminal, or `! <command>` in the
   Claude Code prompt): `crew login <name>` (a browser opens; they sign in with the account meant for that name;
   `--sso` and `--email <address>` are optional). Give the full path of `crew` in that message. Wait for them to say
   it is done.
4. Check each one with `crew list`: LOGIN must say yes, and the EMAIL column shows which account it is. Two names
   with the same email share one limit: point it out. Wrong account or a failed sign-in: the user runs
   `crew logout <name>`, then `crew login <name>` again. Then say hello:
   `crew chat <name> --new --model haiku "Reply with the single word READY."` should print `[<name>] READY`. Any
   other reply or an error: show it to the user and check `crew list` again before going on.
5. Show the crew as a markdown table: name, email, login expires, weekly used and when it resets
   (from `crew usage --probe`).

Never type an email or password for the user, never sign in for them, and never print tokens. Renaming later:
`crew rename <old> <new>`. Adding more later: the same steps.

## Talking to an account by name
When the user says "ask builder ...", "tell reviewer to ...", or "what does worker2 think": run
`crew chat <name> "<their message>"` and relay the reply. The conversation persists per name (each chat continues
the last one); `--new` starts fresh; `crew chat auto "..."` picks the account with the most weekly room. Chats run
in the current folder with the account's own rules and tools.

## Running jobs on the crew
1. Write the prompt to a file: goal, repo and branch, what DONE means, constraints, report path, and which choices
   need a `DECISION NEEDED` message instead of a guess.
2. `crew job start <job> <cwd> <prompt.md>` (it picks the signed-in account with the most weekly room;
   `--account <name>`, `--model sonnet`, `--add-dir <dir>` to override). The job runs detached: closing or
   restarting the Claude app does not stop it. It reads `contract.md` first (mailbox, resume note, commit rules).
3. Watch it: run `crew job watch <job>` as a background task (Bash `run_in_background`). It wakes you once per new
   message from the job, or when the job stops. Handle the message, then start the watcher again.
4. Message it while it runs: write the text to `~/.claude-crew/jobs/<job>.inbox`. If it already ended its turn:
   `crew job resume <job> -m "<answer>"`.
5. `crew job status` lists every job; `crew job stop <job>` stops one (by PID, with its children).

A job that ends its turn while its own long run (tests, renders) is still going needs a waiter, or nobody resumes
it: `crew job wait <job> <carry-file> <pid>...` in the background (it resumes the job with the carry file when the
PIDs exit or a message arrives).

## Usage and pacing
- Crew accounts: `crew usage` prints each one's 5-hour and weekly use with reset times and the reading's age.
  Readings come from the accounts' last runs; over 3 hours old they say STALE: `crew usage --probe` makes one tiny
  Haiku call per account for a fresh reading.
- The main account: the session's own usage view (`/usage`, or the app's usage panel or tool).
- Before heavy work, read all accounts and project when each weekly window runs out at the current pace. Spread
  work so none runs out before its reset. Subagents started inside your session bill the main account; only crew
  chats and jobs bill crew accounts.

## Troubleshooting
| Symptom | Fix |
|---|---|
| `LOGIN LAPSED` in `crew job status`, "Failed to authenticate", 401 | The login expired. Ask the user to run `crew login <name>` in a terminal, check `crew list`, then `crew job resume <job> -m "carry on"` |
| `LIMITED until <time>` | `crew job autoresume <job>` in the background; move urgent work: `crew job move <job> <other>` (job stopped first) |
| A job silent for 45 minutes or more | `tail -c 2000 ~/.claude-crew/jobs/<job>.jsonl`. Waiting on its own run is fine. Stuck: `crew job stop`, write a carry note, `crew job resume <job> <carry-file>` |
| "No conversation found" right after a run | The session is still closing: wait 20 seconds, retry once |
| Network dropped (`ENOTFOUND`) | Resume with a carry note when it is back |
| Pause everything | Per job: write a carry note, `crew job stop`. Later resume each with its note, 20 seconds apart |

## Rules
- Name jobs uniquely with a project prefix (`shop-auth1`): `~/.claude-crew/jobs` is shared by every session on
  the machine. Never touch another session's jobs.
- A crew account does not see the main account's skills, memory or MCP servers. `crew` copies the user's global
  CLAUDE.md into each account (a backup is kept) unless `CREW_SYNC_RULES=0`; put everything else in the prompt.
- Each account keeps its own limits; crew never bypasses one. Use only accounts the user owns or may use under
  Anthropic's terms and their organization's policies.
