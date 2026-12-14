# The catalog of every tool devkit can install. setup.ps1 and update-tools.ps1
# both read it, and each install script looks up its own entry here.
#
# Fields:
#   Id           Name used in a project's devkit.json
#   Name         Shown in the menu (no commas: gum splits on them)
#   Description  One line, shown above the menu
#   Script       Install script in scripts\
#   Command      Command that proves it is installed. Leave out for apps that
#                don't add one to PATH (they are detected through winget).
#   ExePaths     Where the tool's own package puts its .exe. When set, the
#                tool only counts as installed if one of these exists, so
#                copies bundled with other tools (GCC ships cmake and nasm,
#                Strawberry Perl ships gcc and cmake, Git ships perl) don't count.
#   PathFirst    Put the tool's folder at the front of PATH, so it wins over
#                those bundled copies
#   Version      Gets the .exe to run; prints text containing the version
#   WingetId     winget package, used to install and upgrade
#   GoModule     For tools installed with 'go install' instead of winget
#   Requires     Ids of tools that must be installed first
#   Bootstrap    Installed by setup.ps1 before the menu, so not shown in it
#
# Order matters: a tool must come after the tools it requires.

@(
    [PSCustomObject]@{
        Id          = "gum"
        Name        = "gum"
        Description = "Interactive prompts for shell scripts (draws the setup menu)"
        Script      = "install-gum.ps1"
        Command     = "gum"
        Version     = { param($Exe) & $Exe --version }
        WingetId    = "charmbracelet.gum"
        Bootstrap   = $true
    }
    [PSCustomObject]@{
        Id          = "go"
        Name        = "Go"
        Description = "Go compiler"
        Script      = "install-go.ps1"
        Command     = "go"
        Version     = { param($Exe) & $Exe env GOVERSION }
        WingetId    = "GoLang.Go"
    }
    [PSCustomObject]@{
        Id          = "gcc"
        Name        = "GCC"
        Description = "C compiler (MinGW-w64); needed by cgo packages such as go-sqlite3"
        Script      = "install-gcc.ps1"
        Command     = "gcc"
        ExePaths    = @(
            "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\BrechtSanders.WinLibs.POSIX.UCRT_Microsoft.Winget.Source_8wekyb3d8bbwe\mingw64\bin\gcc.exe",
            "$env:ProgramFiles\WinGet\Packages\BrechtSanders.WinLibs.POSIX.UCRT_Microsoft.Winget.Source_8wekyb3d8bbwe\mingw64\bin\gcc.exe"
        )
        Version     = { param($Exe) & $Exe -dumpfullversion }
        WingetId    = "BrechtSanders.WinLibs.POSIX.UCRT"
    }
    [PSCustomObject]@{
        Id          = "air"
        Name        = "Air"
        Description = "Live reload for Go apps"
        Script      = "install-air.ps1"
        Command     = "air"
        Version     = { param($Exe) & $Exe -v | Select-String "built with" }
        GoModule    = "github.com/air-verse/air"
        Requires    = @("go")
    }
    [PSCustomObject]@{
        Id          = "bun"
        Name        = "Bun"
        Description = "JavaScript runtime and package manager"
        Script      = "install-bun.ps1"
        Command     = "bun"
        Version     = { param($Exe) & $Exe --version }
        WingetId    = "Oven-sh.Bun"
    }
    [PSCustomObject]@{
        Id          = "task"
        Name        = "Task"
        Description = "Task runner (Taskfile.yml)"
        Script      = "install-taskfile.ps1"
        Command     = "task"
        Version     = { param($Exe) & $Exe --version }
        WingetId    = "Task.Task"
    }
    [PSCustomObject]@{
        Id          = "terraform"
        Name        = "Terraform"
        Description = "Infrastructure as code (HashiCorp)"
        Script      = "install-terraform.ps1"
        Command     = "terraform"
        Version     = { param($Exe) & $Exe version | Select-Object -First 1 }
        WingetId    = "Hashicorp.Terraform"
    }
    [PSCustomObject]@{
        Id          = "packer"
        Name        = "Packer"
        Description = "Builds VM images and templates (HashiCorp)"
        Script      = "install-packer.ps1"
        Command     = "packer"
        Version     = { param($Exe) & $Exe version | Select-Object -First 1 }
        WingetId    = "Hashicorp.Packer"
    }
    [PSCustomObject]@{
        Id          = "cmake"
        Name        = "CMake"
        Description = "C/C++ build system generator"
        Script      = "install-cmake.ps1"
        Command     = "cmake"
        ExePaths    = @("$env:ProgramFiles\CMake\bin\cmake.exe")
        PathFirst   = $true
        Version     = { param($Exe) & $Exe --version | Select-Object -First 1 }
        WingetId    = "Kitware.CMake"
    }
    [PSCustomObject]@{
        Id          = "nasm"
        Name        = "NASM"
        Description = "Assembler (needed to build OpenSSL)"
        Script      = "install-nasm.ps1"
        Command     = "nasm"
        ExePaths    = @(
            "$env:ProgramFiles\NASM\nasm.exe",
            "$env:LOCALAPPDATA\bin\NASM\nasm.exe"
        )
        PathFirst   = $true
        Version     = { param($Exe) & $Exe -v }
        WingetId    = "NASM.NASM"
    }
    [PSCustomObject]@{
        Id          = "perl"
        Name        = "Perl"
        Description = "Strawberry Perl (needed to build OpenSSL)"
        Script      = "install-perl.ps1"
        Command     = "perl"
        ExePaths    = @("C:\Strawberry\perl\bin\perl.exe")
        PathFirst   = $true
        Version     = { param($Exe) & $Exe -v }
        WingetId    = "StrawberryPerl.StrawberryPerl"
    }
    [PSCustomObject]@{
        Id          = "docker"
        Name        = "Docker Desktop"
        Description = "Container runtime (WSL 2); a fresh install needs a restart"
        Script      = "install-docker.ps1"
        Command     = "docker"
        Version     = { param($Exe) & $Exe --version }
        WingetId    = "Docker.DockerDesktop"
    }
    [PSCustomObject]@{
        Id          = "mongosh"
        Name        = "MongoDB Shell"
        Description = "mongosh command-line client"
        Script      = "install-mongosh.ps1"
        Command     = "mongosh"
        Version     = { param($Exe) & $Exe --version }
        WingetId    = "MongoDB.Shell"
    }
    [PSCustomObject]@{
        Id          = "mongodb"
        Name        = "MongoDB"
        Description = "MongoDB Community Server, set up as a single-node replica set (rs0)"
        Script      = "install-mongodb.ps1"
        Command     = "mongod"
        Version     = { param($Exe) & $Exe --version | Select-Object -First 1 }
        WingetId    = "MongoDB.Server"
        Requires    = @("mongosh")
    }
    [PSCustomObject]@{
        Id          = "mongodb-compass"
        Name        = "MongoDB Compass"
        Description = "MongoDB GUI"
        Script      = "install-mongodb-compass.ps1"
        WingetId    = "MongoDB.Compass.Full"
    }
    [PSCustomObject]@{
        Id          = "postman"
        Name        = "Postman"
        Description = "API client"
        Script      = "install-postman.ps1"
        WingetId    = "Postman.Postman"
    }
)
