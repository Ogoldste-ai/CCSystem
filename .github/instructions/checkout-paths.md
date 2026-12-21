# CCSystem checkout paths

The user-level Copilot CLI `settings.json` exposes these `env` values to
Copilot-launched processes. The values are literal; resolve them before use.

| Variable | Use |
|---|---|
| `HOME_REPO` | Pattern for the local CCSystem clone root. |
| `HOME_EC_ACCUREV_GIT_REPO` | Pattern for that clone's local firmware checkout. |
| `NUVO_WIN2_EC_ACCUREV_GIT_REPO` | Path template for firmware checkouts on the verified `nuvo-win2` SSH host. |

## Local

From the current CCSystem clone root:

```powershell
$workspace = & .\.github\scripts\Resolve-CCSystemPath.ps1
$firmware = & .\.github\scripts\Resolve-CCSystemPath.ps1 -Firmware
```

The helper anchors to the clone that contains it, checks the corresponding
environment pattern if set, and verifies the selected Git root. It does not
search sibling clones or switch branches. A task launched outside Copilot
without these environment variables still uses the clone containing the helper.
To work from another clone, open that clone and run its own helper. Scripts
that take an explicit checkout argument retain that option where permitted
by the task's instructions.

## nuvo-win2

Resolve the saved `nuvo-win2` SSH alias and verify its account with remote
`whoami.exe`. Use the final username component after `DOMAIN\`, not the local
username. Read the local `NUVO_WIN2_EC_ACCUREV_GIT_REPO` value; SSH does not
automatically forward it. If the setting is unavailable, obtain an explicit
remote checkout path instead of guessing.

Replace `<user name>` with the verified remote username. For a wildcard
clone component such as `CCSystem**`, list only immediate matching
directories on the remote host under the configured user directory, then
append the remaining `ec_accurev_git` component. For an exact path, check
that path only. Verify each candidate with `git -C <candidate> rev-parse
--show-toplevel` on the remote host and require that the result names the
candidate itself. If none qualify, stop; if several qualify, obtain an
explicit selection. Do not select by directory order or infer a match from
the local clone's name.

Reuse the one resolved absolute path for preflight, build, cleanup, tests,
and artifact checks. Check branch, HEAD, and status before any action as
required by the calling skill. Do not pass an unresolved wildcard or username
placeholder to a build, cleanup, or test command.
