# Script Authoring and Execution Guidelines

- **Project:** GENESIS
- **Status:** Active development rule
- **Applies to:** Shell commands, user-run terminal procedures, validation scripts, and diagnostic instructions.

## 1. Core rule: report through output, do not force an exit

When preparing commands or scripts for a developer to execute interactively, do not insert `exit`, `exit 0`, or `exit 1` merely to end a block, signal a conversational status, or stop after printing a diagnostic.

The command output must communicate what happened. Let the procedure finish naturally and report the observed result in readable output.

Do not use an explicit process exit as a substitute for:
- showing the command result;
- identifying which validation passed or failed;
- explaining what was skipped and why;
- preserving useful diagnostics from later checks.

## 2. Avoid implicit early termination

Do not add `set -e` or `set -Eeuo pipefail` by default to interactive command blocks. These options can terminate a multi-step diagnostic at the first non-zero command and hide subsequent information that is useful for diagnosis.

Instead:
- execute independent checks independently;
- print a clear heading before each check;
- capture and display a command's status when that status is relevant;
- use explicit `if ...; then ...; else ...; fi` handling for dependent operations;
- skip only the operations that genuinely depend on a failed prerequisite, and print the reason;
- continue collecting other independent diagnostics.

Do not use `|| true` indiscriminately. It can conceal a real failure. When an error is expected or intentionally tolerated, explain that condition in the output.

## 3. Output is the evidence

Every diagnostic procedure should make its result observable. Prefer concise, labelled output such as:

```bash
if command_to_check; then
    printf '%s\n' 'RESULT: check passed'
else
    status=$?
    printf 'RESULT: check failed (command status: %s)\n' "$status"
fi

printf '%s\n' 'Diagnostic procedure completed.'
```

A displayed status is evidence about that command only. Do not describe a larger task as successful merely because one command returned zero. Interpret the full output and verify the required artifacts or behavior.

For pipeline commands, preserve the relevant command status deliberately rather than assuming the status of `tee` represents the command being inspected.

## 4. Safe sequencing

For procedures that can modify files or system state:

1. Inspect the current state first.
2. Create or verify a recoverable backup when changes are material.
3. Separate read-only inspection from modification.
4. Validate prerequisites before dependent operations.
5. Report each operation's result before proceeding.
6. Verify the resulting files, repository state, or application behavior.

Do not hide destructive actions behind long command chains. Do not use early process termination as a substitute for safe sequencing.

## 5. When process exit statuses are legitimate

Operating systems and CI systems use process exit statuses as machine-readable interfaces. A dedicated command-line application, test runner, or CI entrypoint may need to return a non-zero status when its documented contract requires it.

That is different from adding `exit` to an interactive instruction block merely to control the conversation or suppress later output. For GENESIS developer-facing terminal procedures, the default is readable output and natural completion; use explicit process termination only when it is a genuine, documented program requirement.

## 6. Review checklist

Before sending a terminal procedure to the developer, verify:

- [ ] No unnecessary `exit` command is present.
- [ ] No default `set -e` / `set -Eeuo pipefail` causes opaque early termination.
- [ ] Independent diagnostic checks can still run after an unrelated check fails.
- [ ] Dependent operations are gated explicitly and explain why they were skipped.
- [ ] Results are labelled and visible in terminal output.
- [ ] Failures are not masked by indiscriminate `|| true`.
- [ ] The procedure distinguishes command success from actual feature validation.

---

**Enforcement:** This guideline is part of the GENESIS development workflow. Apply it to future terminal instructions, scripts, diagnostics, and validation procedures. If a genuine tooling contract requires an exception, explain the reason and keep the exception narrowly scoped.
