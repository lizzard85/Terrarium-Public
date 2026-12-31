# Connect Claude Code to Terrarium

Claude Code can read from Terrarium by itself how your projects are doing. Then you do not have to copy logs and error messages into it: it
finds them. It takes five minutes. It cannot change anything on the server; if you choose so, it can keep your issues up to date.

- [What you can ask for](#what-you-can-ask-for)
- [What it can and cannot do](#what-it-can-and-cannot-do)
- [1. Create a token](#1-create-a-token)
- [2. Connect](#2-connect)
- [3. Try it](#3-try-it)
- [Revoking it](#revoking-it)
- [When it does not work](#when-it-does-not-work)

## What you can ask for

Ask in your own words. Some examples:

| You ask | It looks at |
|---|---|
| "Something is wrong with bookshop. Find out what" | What is wrong now, errors, what changed since the last version that worked, and what it uses compared with before |
| "How did the last deploy of bookshop go?" | The steps, and how long they took |
| "The deploy failed. Find out why, and fix it." | The step it failed at and the end of the log, and then your code |
| "Has the import job run tonight, and what did it write?" | The job's runs, with exit codes and output |
| "Are there errors in the logs since yesterday?" | The logs of all the projects, by level, text and time |
| "Why was the site slow or down last night?" | Incidents, health, answer times, CPU, memory and time waiting for the disk, by the minute |
| "Is it close to its memory or disk limit?" | Its settings and limits, its memory (the program's own and file cache apart), and its disk use by part |
| "Who changed something in the project yesterday?" | The project's activity: who did what, and when |
| "Which version runs on the server, and what is not deployed yet?" | The version that runs and the tags, next to your repository |
| "Go through all issues for bookshop", or "take the three most important bugs" | The project's issues, and then your code |
| "Look at what is due, and do it" | The issues whose due date has come |
| "I have tested T-12, and it does not work" | The issue, with its comments and the check boxes you ticked |
| "Does the project have all the variables it needs?" | The names of the variables, next to what your code reads |

The most useful one is the second: Claude Code has your code in front of it, and now also what went wrong on the server.

## What it can and cannot do

| It can read | It cannot |
|---|---|
| Projects, their state, version and addresses | Deploy, restart, stop or delete anything |
| Deploys, job runs and what they wrote | Start a job or a backup |
| Logs, incidents and measurements | Change settings or variables |
| Issues, and change them **if the token may manage issues** | Delete issues |
| Settings, disk use, backups, health checks and activity | See the names, passwords and tokens that may visit an address |
| The **names** of variables | See the **values** of variables |
| | Open databases or files, or get a shell on the server |

It sees the projects you choose for the token, and never more than you can see yourself. **What it reads is sent to Anthropic**, as everything
else in a conversation with Claude. Logs can have personal data in them, such as names or IP addresses, so choose only the projects it needs.

## 1. Create a token

In Terrarium, open **Your account** (your name at the bottom of the menu), find **Access tokens** and choose **Create token**:

1. Give it a name, such as `Claude Code on my laptop`. One for each computer is best: then one can be revoked alone.
2. Choose its **Scope** and when it expires. "All projects you have access to" also covers projects others share with you as a whole project,
   now and later; choose them one by one if their logs are not yours to send on.
3. Tick **Manage issues** if it may create and change issues. Without it, it can only read them.
4. Confirm with your password and a code.

The token is shown **once**, together with the command for the next step.

## 2. Connect

Copy the command that Terrarium shows, and run it in a terminal. It is the same on Windows, macOS and Linux, and is one line:

```
claude mcp add --scope user --transport http terrarium https://panel.example.com/api/mcp --header "Authorization: Bearer terrarium_read_…"
```

`--scope user` means it works in all your folders. Start Claude Code again if it is open.

The token is now in Claude Code's own settings, `.claude.json` in your home folder, and perhaps in the terminal's history. It is not in any
repository. **To share the connection with others in a repository**, use a `.mcp.json` that only names a variable, and let each person have a token
of their own. [AGENTS.md](AGENTS.md#mcp) has an example.

## 3. Try it

```
claude mcp list
```

`terrarium` should be connected. Then start `claude`, and ask: *"Which projects are on Terrarium, and how are they?"* The first time, it asks
whether it may use the tools. Those that read can be allowed for good. Those that change issues are only there if the token may.

Tell it in the project's `AGENTS.md` or `CLAUDE.md`, and it looks there by itself:

```
This project runs on Terrarium as "bookshop". Use the terrarium MCP tools to see deploys, logs and incidents.
```

## Revoking it

- **Revoke** beside the token in Terrarium stops it at once, wherever it is used. Do this if it may have been seen by others.
- A reset of the login (a reset link, or `sudo terrarium reset-login`) revokes all the user's tokens: make new ones after it.
- Use of a token is in the activity log, with its name and address: at once from a new address, otherwise once an hour.
- `claude mcp remove --scope user terrarium` removes it from Claude Code.

When a token has ended, make a new one, remove the old connection, and run the new command.

## When it does not work

| What you see | Why |
|---|---|
| `Failed to connect`, with the right address | Terrarium is opened on the server's IP address, with a certificate nothing trusts. Give it [its own address](README.md) first, and use that |
| `Failed to connect` or `401` | The token has ended, was taken away, or only part of it was copied. Make a new one |
| `already exists` | There is a `terrarium` already. Remove it first, as above |
| `claude` is not found | Claude Code is not installed, or the terminal was open before it was |
| It does not see a project | The token is only for other projects. Make one that has it |
| It stops after many questions | All of a user's tokens together can ask 120 times a minute. Wait a minute |

Another program that can use MCP connects in the same way: streamable HTTP at `/api/mcp`, with the token as `Authorization: Bearer`.
There is an ordinary API too, for scripts. Both are described in [AGENTS.md](AGENTS.md#reading-what-goes-on-api-and-mcp).
