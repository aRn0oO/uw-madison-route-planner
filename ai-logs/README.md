# AI logs

This folder contains logs of AI sessions for this project:

- Logs 01, 01b and 02 are selected Claude Code sessions. In each session, the owner worked
  with Claude Code (model: Claude Opus 5.5).
- Log 03 is a ChatGPT conversation. In this conversation, ChatGPT generated the Dijkstra
  search and the path reconstruction in `RouteFinder.findFastest`.

| File | Session | Dates | Content |
|---|---|---|---|
| [01-2026-12-03-design-and-first-build.md](01-2026-12-03-design-and-first-build.md) | `3906bc95` | 2026-12-03 to 2026-12-04 | The design discussion, the specs, the Maven setup, the git workflow and the first features |
| [01b-2026-12-03-earlier-branch.md](01b-2026-12-03-earlier-branch.md) | `bf40048c` | 2026-12-03 | An earlier branch of session 1 that the owner did not continue |
| [02-2026-12-04-review-fixes-and-docs.md](02-2026-12-04-review-fixes-and-docs.md) | `ed2fd864` | 2026-12-04 | The check of the campus data, the goldfish test of the specs, new tests, the walking speed, the demo script and the Javadoc |
| [03-chatgpt-findfastest.md](03-chatgpt-findfastest.md) | ChatGPT | Not recorded | The ChatGPT conversation that generated `findFastest` and the `QueueEntry` record |

## How to read the Claude Code logs

- Each `## User` heading is a message from the owner.
- Each `### Claude` heading is a reply from Claude Code.
- A tool call shows the tool name. Open the "Input" and "Tool result" sections to see the details.
- The times use the time zone of Madison, Wisconsin.

## What the Claude Code logs do not include

- Claude's internal reasoning text is not included.
- A tool result that is longer than 3000 characters is shortened.
- System messages and the text of skill files are not included.
- The logs of subagents are not included. Subagents are helper sessions that Claude started.
- Email addresses and access tokens are replaced with a note.

Session 1b starts at the last message that it shares with session 1. The earlier messages
are the same as in session 1.

A script converted the logs from the session files of Claude Code. Apart from the changes in
the list above, the script did not change the text of the messages.

## The ChatGPT log

The owner exported log 03 from ChatGPT. The script did not create this log. The log has
no timestamps for each message. The header of log 03 explains how the owner assembled it.
