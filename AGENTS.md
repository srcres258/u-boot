# AGENTS.md

Agent guide for this U-Boot repository.

## 1) Authoritative sources

Use these first when making decisions:
- `Makefile` (build flow and key targets)
- `doc/develop/codingstyle.rst` (coding conventions)
- `doc/develop/checkpatch.rst` + `.checkpatch.conf` (style checks)
- `.clang-format` (formatting)
- `test/py/test.py`, `test/py/conftest.py`, `test/py/pytest.ini` (pytest harness)
- `.gitlab-ci.yml`, `.azure-pipelines.yml` (CI command patterns)

If this guide conflicts with those files, follow those files.

## 2) Cursor / Copilot rules

Scanned repository-local rule files:
- `.cursorrules`: **not found**
- `.cursor/rules/`: **not found**
- `.github/copilot-instructions.md`: **not found**

No additional Cursor/Copilot-specific rules exist in-tree.

## 3) Environment setup

- Build system: Linux-kernel-style Kbuild + Make.
- Prefer out-of-tree builds via `O=<build-dir>`.
- Cross-compilation knobs: `ARCH`, `CROSS_COMPILE`.
- Use a Python virtualenv for tests/tools.

Recommended bootstrap:
```bash
python3 -m venv venv
. ./venv/bin/activate
pip install -r test/py/requirements.txt
pip install -r tools/binman/requirements.txt
pip install -r tools/buildman/requirements.txt
pip install -r tools/u_boot_pylib/requirements.txt
```

## 4) Build commands

In-tree:
```bash
make <board>_defconfig
make -j$(nproc)
```

Out-of-tree (preferred):
```bash
make O=build-<board> <board>_defconfig
make O=build-<board> -j$(nproc)
```

CI-style buildman:
```bash
tools/buildman/buildman -o build-<board> -w --board <board>
```

Useful targets:
```bash
make mrproper
make tools-only_config tools-only -j$(nproc)
make tools-only_config envtools -j$(nproc)
make testconfig
```

## 5) Lint and static checks

Run checkpatch before proposing patches:
```bash
scripts/checkpatch.pl -f <changed-file>
scripts/checkpatch.pl -g HEAD~1..HEAD
```

Python lint:
```bash
make pylint_err
```

Optional sparse checks:
```bash
make C=1
make C=2
```

## 6) Test commands

Core targets:
```bash
make check
make qcheck
make pcheck
```

Sandbox pytest with build:
```bash
./test/py/test.py -ra --bd sandbox --build
```

Use an existing build dir:
```bash
./test/py/test.py -ra --bd sandbox --build-dir build-sandbox
```

Run a single test (preferred, CI-compatible):
```bash
./test/py/test.py -ra --bd sandbox --build-dir build-sandbox -k "<expr>"
```

Examples:
```bash
./test/py/test.py -ra --bd sandbox --build-dir build-sandbox -k "test_mmc"
./test/py/test.py -ra --bd sandbox --build-dir build-sandbox -k "not slow and test_net"
```

`test.py` forwards args to pytest, so node IDs also work:
```bash
./test/py/test.py -ra --bd sandbox --build-dir build-sandbox tests/test_env.py::test_env_echo_non_existent
```

## 7) Coding style and formatting

C / headers:
- Follow Linux kernel style as adopted by U-Boot.
- Use `.clang-format` (tabs, width 8, column limit about 80).
- Avoid mass reformatting unrelated code.

Format changed files only:
```bash
clang-format -style=file -i <file.c>
git clang-format
```

Python:
- Follow PEP8.
- Use 4-space indentation (no tabs).

Include ordering (per `codingstyle.rst`):
1. Top-level U-Boot headers (`<...>`)
2. Subdir/system headers (`<asm/...>`, `<linux/...>`, etc.)
3. Local headers (`"local.h"`)

Keep includes grouped and alphabetized within each group.

## 8) Naming, typing, and error handling

- Prefer snake_case; avoid CamelCase.
- Driver Model conventions:
  - `struct udevice *dev`
  - `ret` for return codes
  - `priv` for `dev_get_priv(dev)`
  - `plat` for platform data
  - pointer out-params often use `*xxxp`
- Prefer explicit enums and compile-time checks (`_Static_assert`, `check_member()`).
- Return negative errno values (`-EINVAL`, `-ENOMEM`, etc.).
- Use structured cleanup (`goto err`) for multi-resource flows.
- Prefer `IS_ENABLED(CONFIG_...)` / `CONFIG_IS_ENABLED(...)` over scattered `#ifdef` in C.

## 9) Testing expectations

- Add or update tests for behavior changes.
- Prefer C tests for low-level command logic where feasible.
- Use Python tests (`test/py/tests`) for integration/console flows.
- For `tools/*` changes, run related tool tests (binman/buildman/patman).

## 10) Patch/commit hygiene for agents

- Keep diffs focused; separate refactors from behavior changes.
- Ensure SPDX headers in new files.
- Before proposing changes: build + relevant tests + checkpatch.
- Follow U-Boot process conventions (`Signed-off-by`, tags) from `doc/develop/process.rst`.

## 11) Practical pre-submit checklist

```bash
make O=build-<board> <board>_defconfig
make O=build-<board> -j$(nproc)
scripts/checkpatch.pl -g HEAD~1..HEAD
./test/py/test.py -ra --bd <board-or-sandbox> --build-dir build-<board> -k "<relevant tests>"
```

If broader validation is needed:
```bash
make check
make qcheck
make pylint_err
```
