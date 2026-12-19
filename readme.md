# Rattle Examples

Examples for [Rattle](https://github.com/anthropics/rattle), a Rust-like language in which you can prove that code is correct.

![license](https://img.shields.io/github/license/rickbeerendonk/rattle-examples.svg)

Rattle is a research preview: Anthropic does not maintain it, and it is not security audited. These examples use commit `3237c1496`.

## Install

Rattle's compiler only runs on x86-64 Linux. On macOS and Windows, the scripts in `compilers/` run it in a container. Follow [00 - Install](./00%20-%20Install/readme.md) once.

## Run

### Command Line

Run this in the folder of these examples.

macOS:

```zsh
sh compilers/macos/rattle.sh run "01 - Simple/a. Console"
```

Windows:

```powershell
powershell -ExecutionPolicy Bypass -File compilers\windows\rattle.ps1 run "01 - Simple\a. Console"
```

- Arguments after the folder go to the program.
- Use `prove` instead of `run` to check the contracts and proofs of an example.

### Visual Studio Code

- Open the folder of these examples in Visual Studio Code
- Open the `main.rt` of an example
- Run the build command (`Cmd+Shift+B` on macOS, `Ctrl+Shift+B` on Windows): it compiles and runs the example
- To check the proofs, use `Terminal` > `Run Task...` > `Prove Example`

## Two Dialects

| Topics       | Dialect                               | What it means                                                                                            |
| ------------ | ------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| 01 to 35     | The Rust dialect: `#![dialect(Rust)]` | Overflow and a wrong index stop the program with a panic. You write no contracts.                        |
| 36 and later | Plain Rattle                          | Nothing checks overflow or an index while the program runs. Instead, you prove that they can't go wrong. |

`run` skips all proofs, so Rattle guarantees nothing for such a build. `prove` is a trial check of the example: it relies on the contracts of the standard library, and it is not Rattle's final verdict.

## Topics

<!-- topics -->

## Docs

- [A guide to Rattle](https://github.com/anthropics/rattle/blob/main/rattle/docs/GUIDE.md)
- [Rattle reference](https://github.com/anthropics/rattle/blob/main/rattle/docs/REFERENCE.md)
- [The Rust dialect](https://github.com/anthropics/rattle/blob/main/rattle/tests/dialect/README.md)
- [AnTT primer](https://github.com/anthropics/rattle/blob/main/antt/docs/primer.md): the language of contracts and proofs

## Licence

European Union Public Licence version 1.2

## Copyright

Copyright © 2026 Rick Beerendonk
