# SGI FLOORS: rules for AI agents

## Read first, in this order
1. This file
2. docs/GAME_DESIGN.md (what the game is)
3. docs/PROGRESS.md (what is done, what is next)
4. Only the source files your task touches

## Rules
- Do one bounded task at a time. For anything big, show the plan and the files you will touch first.
- Never change a game rule, name, price or number without asking. Values marked PLACEHOLDER can be used but not called final.
- Do not rewrite, rename or delete systems outside your task.
- When something is replaced, move the old version to archive/ with the date. Do not leave dead code in src/.
- Do not copy code, art or text from other games. Ideas and pacing are fine.
- Third-party code, models and plugins: check every script inside before using them.

## Git
- Work in Fluxy's folder on his PC (SGI FLOORS). Never change the GitHub repo directly and never push.
- When a change is ready, say which files changed and ask. Commit only after his yes, and only on his PC.
- Commit straight to the main branch in his folder. No extra branches.
- He uploads it himself: Sync in VS Code, or `git push` in PowerShell. That is the only way anything gets to GitHub.
- No access to his folder? Say so and wait. Do not push as a way around it.

## Code
- Luau with --!strict. Follow the existing folder structure and naming.
- The server decides damage, fuses, puzzles, water, lifts, scrap, rewards, saving and robots.
- Check every remote and prompt on the server: types, distance, player state, cooldown.
- All tunable numbers live in Shared/Config. One file per topic. No magic numbers.
- Save stable ids and plain data, never Instances. Never rename a saved id (Rare, Weapon, Stats.*, weapon ids).
- All damage to players goes through PlayerService.damage, all damage to robots through EnemyService.damage.
- Effects run on the client. The server only sends what happened (Net.Fx / Net.FastFx).
- Scripts find map pieces by marker name (see MapService), never by position.
- Run stylua, selene and the simulator (README) before calling a task done.

## Performance
- Old phones are the target. Set a triangle budget before modelling anything that repeats.
- Effects switch off with distance and have a light version for low graphics.

## Working without VS Code
- VS Code and Rojo are optional. Fluxy only needs Studio and the Claude desktop app open.
- Change the file in src/ first, then put the same change into the open Studio place through MCP. src/ stays the truth.
- Read the script back from Studio and compare it with the file before calling it done.
- If Rojo is connected, do not write scripts into Studio as well. Rojo already does it.
- If Fluxy edited a script in Studio, copy it back to src/ before changing it.

## Studio
- Follow docs/STUDIO_RULES.md. Playtest only when Fluxy says so, and then follow "Playtest" in that file. Otherwise tell him what to test.
- Scripts edited in Studio must be copied back to src/, or the next Rojo sync overwrites them.

## Reporting
- End every task with: what changed, what was tested, what was NOT tested, what to check.
- "The code was generated" is not "done".
- Update docs/PROGRESS.md at the end. Record every uploaded asset id in docs/ASSETS.md the moment you get it.
- When you make a mistake, add one line to docs/LESSONS.md.
