# FCB1010 UnO2 Setup Syntax

This local VS Code extension adds syntax highlighting for UnO2 FCB1010 setup files.

## Development Environment

### Toolchain

- **VS Code 1.85.0 or later** to test and install the extension.
- **Node.js 22 or later** and **npm** (including `npx`) in the shell that packages
  the extension. When using WSL, check these inside the Alpine distribution.
- **GNU Make** is optional for the repository shortcuts.

Check the toolchain with:

```sh
node --version
npm --version
npx @vscode/vsce --version
```

`npx` fetches Microsoft's [VS Code Extension Manager](https://github.com/microsoft/vscode-vsce)
if needed, so there is no need to install `vsce` globally. This extension ships
a TextMate grammar, a language configuration, and a theme. It has no runtime
npm dependencies or compilation step.

### Test locally without packaging

1. From the repository root, run `make extension-dev` or
   `code --extensionDevelopmentPath="$PWD/vscode-uno2-language" "$PWD"`.
2. Open `UnO2_Cubase_OBS_Setup.txt` in the Extension Development Host and confirm
   the language mode is **UnO2**.

### Packaging

From the repository root, run the checks and build the VSIX:

```sh
make check
make package
```

Without Make, run the following from the repository root. The first `vsce`
command is optional and shows which files will be packaged.

```sh
cd vscode-uno2-language
npx @vscode/vsce ls --no-dependencies
npx @vscode/vsce package --no-dependencies
```

The output is `vscode-uno2-language/uno2-language-support-<version>.vsix`, relative
to the repository root. The version comes from `package.json`. No Marketplace
account or token is needed to build or install the file locally.

## Marketplace upload

Build and verify the VSIX first. Upload it manually through the
[Visual Studio Marketplace publisher portal](https://marketplace.visualstudio.com/manage)
when ready to publish. Building the VSIX does not publish it.

## Install locally

In VS Code, open **Extensions → … → Install from VSIX…** and select the package.
If the Windows file picker cannot open the WSL folder, copy the VSIX to a
directory accessible from Windows first. If the `code` CLI is available, you
can also run `make install-extension` from the repository root to build and
install in one step.

The extension registers `UnO2_Cubase_OBS_Setup.txt` and `*.uno2` files as
**UnO2**, including outside this repository. Open a setup file and confirm the
language mode in the status bar.

The grammar targets the syntax documented by the UnO2 v1.3a manual and is
validated against the repository setup fixture identified as UnO2 v1.4. Syntax
introduced by later versions is not guaranteed unless covered by the fixture.

The extension contributes an optional `UnO2 Syntax Colors` light theme. Select
it with **Preferences: Color Theme** when using the extension outside this
repository.

## Documentation history

- **2026-12-09** — `vscode-uno2-language/README.md`: Documented the toolchain,
  local testing, and VSIX packaging and installation so contributors can work
  without a global `vsce` install. Validation: `make check` and
  `git diff --check`.
- **2026-12-09**: Updated `package.json`, `icon.png`, and this README for
  the first Marketplace upload. The distinct display name and Wolf-Eagle
  icon identify the extension without changing its ID. Validation: `make check`,
  `git diff --check`, and inspection of the packaged VSIX manifest and icon.
