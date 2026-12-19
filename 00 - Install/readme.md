# Install

[Rattle](https://github.com/anthropics/rattle) is a research preview. Its compiler only runs on x86-64 Linux, and it only makes x86-64 Linux programs. On macOS and Windows, the scripts in `compilers/` therefore run it in a container. You need no Linux knowledge for that.

> Anthropic publishes the source, but no compiled compiler. The setup downloads an [unofficial build](https://github.com/Decryptu/rattle-prebuilt) of commit `3237c1496`, made by somebody else. The setup checks that you get exactly that file, but this can't show that the file is harmless. So the scripts run it without network access, and let it write only in the folder of the example. To avoid it, [build the compiler from source](#build-from-source).

## macOS

1. Install a container engine: [OrbStack](https://orbstack.dev) or [Docker Desktop](https://www.docker.com/products/docker-desktop/). On a Mac with Apple silicon, turn on Rosetta in its settings.
2. Start it, and give it 8 GB of memory or more.
3. Run this in the folder of these examples:

```zsh
sh compilers/macos/setup.sh
```

## Windows

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) with the WSL 2 engine.
2. Start it, and give it 8 GB of memory or more.
3. Run this in the folder of these examples:

```powershell
powershell -ExecutionPolicy Bypass -File compilers\windows\setup.ps1
```

## Check

Open `01 - Simple/a. Console/src/main.rt` in Visual Studio Code and press `Cmd+Shift+B` (macOS) or `Ctrl+Shift+B` (Windows). It prints `Hello, Anna!`.

## Build from source

`compilers/build/bootstrap.sh` builds the same commit from Anthropic's source, in a container with network access. Anthropic says that this takes four to six hours on 12 cores with 32 GB of memory. Put the result in `compilers/linux-x64/bin/rattle`.

## Remove

Delete the folder `compilers/linux-x64/bin`, `library` and `proofs` beside it, and `compilers/.download`. Then remove the images:

```zsh
docker image rm rattle-examples-setup
docker image prune
```

## Licence

European Union Public Licence version 1.2

## Copyright

Copyright © 2026 Rick Beerendonk
