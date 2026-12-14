# devkit

Installs dev tools on Windows from an interactive menu. Projects list the tools they need in a `devkit.json`, and every project shares the same install scripts.

## Using it in a project

1. Copy `templates\setup.ps1` and `templates\devkit.json` into the project root, and add `dependencies/devkit/` to the project's `.gitignore`.
2. The first run of `setup.ps1` clones devkit into `dependencies\devkit`; later runs pull the latest. To use a devkit checkout somewhere else (for example while working on devkit itself), set the `DEVKIT_HOME` environment variable to that folder.
3. List the project's tools in `devkit.json`. Use `name>=version` to require a minimum version:

   ```json
   { "tools": ["go", "bun", "task", "cmake>=4.2"] }
   ```

4. Run the project's setup:

   ```powershell
   .\setup.ps1
   ```

   If you get *"running scripts is disabled on this system"*, run this instead:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\setup.ps1
   ```

Setup shows the project's tools with their installed and latest versions, lists the ones that are missing or older than the minimum, and asks Y/N before installing them.

Running devkit's own `setup.ps1` without a project (or for a project with no `devkit.json`) shows every tool devkit knows in a menu to pick from instead.

## Uninstalling tools

```powershell
.\setup.ps1 -Uninstall
```

Lists the project's tools that are installed and asks Y/N before removing them. They are removed from the whole PC, so other projects that use them need setup again. Without a project, `<devkit>\uninstall.ps1` shows a menu of installed tools instead. PowerShell 7 and gum are never uninstalled.

PATH entries devkit added for a tool are removed too, once the tool's folder is gone.

## Updating tools

```powershell
pwsh -File <devkit>\update-tools.ps1 -Project <project folder>
```

Pulls the latest devkit, then shows the installed and latest version of the project's tools (from its `devkit.json`), plus PowerShell 7 and gum, and upgrades the ones that are behind. Without `-Project` (or for a project with no `devkit.json`), it does this for every installed tool. In a project, wire it to a task:

```yaml
update-tools:
  desc: Upgrade this project's dev tools installed by devkit
  cmds:
    - pwsh -NoProfile -ExecutionPolicy Bypass -File "${DEVKIT_HOME:-dependencies/devkit}/update-tools.ps1" -Project "{{.ROOT_DIR}}"
```

## Tools

| Id | Tool |
|---|---|
| `go` | Go |
| `gcc` | GCC (WinLibs MinGW-w64), for cgo |
| `air` | Air, live reload for Go (needs `go`) |
| `bun` | Bun |
| `task` | Task |
| `terraform` | Terraform |
| `packer` | Packer |
| `cmake` | CMake, moved to the front of PATH so it beats bundled copies |
| `nasm` | NASM |
| `perl` | Strawberry Perl |
| `docker` | Docker Desktop (a fresh install needs a restart) |
| `mongosh` | MongoDB Shell |
| `mongodb` | MongoDB Community Server, set up as replica set `rs0` (needs `mongosh`) |
| `mongodb-compass` | MongoDB Compass |
| `postman` | Postman |

PowerShell 7 and gum are always installed first: setup runs in PowerShell 7, and gum draws the menu.

## Adding a tool

1. Add an entry to `tools.ps1` (the fields are explained at the top of the file).
2. Add `scripts\install-<tool>.ps1`. For a plain winget package it only calls the shared installer:

   ```powershell
   param(
       [string]$MinVersion
   )

   $ErrorActionPreference = "Stop"

   & "$PSScriptRoot\install-winget-tool.ps1" -Id <tool> -MinVersion $MinVersion
   exit $LASTEXITCODE
   ```

An install script exits with `3010` when the PC must restart before setup can continue.

## Notes

- Packages come from winget. Air comes from `go install`.
- Setup does not need to run as administrator. Installers that need it show a UAC prompt, and so does moving a folder to the front of the machine PATH (CMake) or editing MongoDB's config.
- Containers such as Valkey belong in each project's `docker-compose.yml`, not here: devkit only installs software.
