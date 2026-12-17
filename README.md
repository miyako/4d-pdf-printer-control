# 4D PDF printer control

A 4D component for configuring a PDF destination and executing a caller's print
formula. The namespace is `PdfPrinter`; the bundled helper is Rust. Windows
also requires the separately installed
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
application and its `generic-pdf.exe` app execution alias. The component does
not install the printer.

**Status:** Windows job-name propagation from 4D and end-to-end printing have
not been verified. macOS uses 4D's native PDF destination; successful PDF
creation is not established by the action returning. Do not rely on this
component for production until those paths have been validated on the target
host.

## API

See [Printer](component/4d-pdf-printer-control/Documentation/Classes/Printer.md)
for the complete contract. The following invokes the host's `PrintDocument`
method and delivers the result to `PrintFinished` **synchronously**:

```4d
var $printer : cs.PdfPrinter.Printer
var $target : Text
var $result : Object
$target:="macOS-universal"
If (Is Windows)
  $target:="Windows-x64"
End if
$printer:=cs.PdfPrinter.Printer.new($target)
$result:=$printer.print(File("/DATA/output.pdf"); Formula(PrintDocument); Formula(PrintFinished))
```

The action must itself perform and close the print job. Serialize the entire
operation with any other code changing or using the same printing settings.
This method does not provide an atomic transaction or a background callback.
Windows can report `pending`; call `wait` or `status` with the returned
registration ID. A failure, timeout, cancellation or macOS result can be
**indeterminate**: output may already exist. Never blindly retry.

The method refuses an existing destination before printing, but this check is
not atomic with creation. 4D's macOS PDF destination can replace an existing
file if another process creates it concurrently. The Windows printer applies
its own stricter path and non-overwrite rules.

## Native helper

| Invocation | Status / stdout / stderr |
| --- | --- |
| `pdf-printer-control --version` | 0 / `{"protocol":1,"version":"0.1.0"}` + LF / empty |
| `pdf-printer-control validate-id 0123456789abcdef0123456789abcdef` | 0 / protocol-1 JSON / empty |

`validate-destination` checks an absolute `.pdf` path, not permissions or
availability. On Windows, `register`, `submitted`, `status` and `cancel`
forward one operand to the installed `generic-pdf.exe`; its native JSON and
exit status are preserved. The helper uses no shell. The 4D SystemWorker has
a 30-second timeout per invocation; a timeout does not prove that the child
operation stopped.

## Build and validation

Use the scripts and acceptance gates in [AGENTS.md](AGENTS.md). Local native
tests do not establish Windows printing, native Intel 4D execution, compiled ZIP
loading or Dependency Manager installation. Release artifacts require matching
native manifests, real compilation and a host test of the unpacked compiled ZIP.
On macOS, `python3 scripts/test_pdf_print.py --tool4d /path/to/tool4d` also
prints a one-page fixture and checks its text using `pdftotext`. It retains the
PDF and result in `build/pdf-print-probe.*`; this is an opt-in sample, not a
completion guarantee. Supply `--component` with an unpacked compiled `.4dbase`
to probe that artifact instead of source.
The Windows equivalent is deliberately separate and more restrictive. After
owner authorization, run:
`python scripts\test_windows_pdf_print.py --tool4d "C:\path\to\tool4d.exe" --output "C:\path\to\new-probe.pdf" --confirm-printer-installed --confirm-real-print`.
It requires native Windows x64 on build 26100 or newer,
the exact-revision native Windows CLI build manifest, the installed idle
`Generic Print to PDF (Silent)` queue, and `pdftotext`. It refuses existing
outputs, observes the spooler document name, and never installs or configures
the printer. This command submits a real print job only after both explicit
acknowledgements; do not run it without owner authorization. For an unpacked
compiled `.4dbase`, add `--component C:\path\to\component.4dbase`. Missing,
timed-out or ambiguous job evidence is not success; inspect the retained
staging folder before considering any retry.
The workflow contract retains nonpublishing **CI**, source-only **Bump
version**, and separately authorized **Build**. The release policy is unsigned
by default; workflow setup also requires the six user-managed Actions secret
names documented in the [user-owned credential setup guide](AGENTS.md#user-owned-credential-setup-and-reuse).
The user, not the agent, runs `scripts/set-release-secrets.sh`. The
`workflow-contract.json` configuration is checked by
`scripts/workflow_contract.py`, using the pinned development dependency in
`tooling/requirements-workflow.txt`.

The component includes the Rust 1.99.1 standard-library copyright notices
from the pinned CI compiler distributions for all three targets. A different
local compiler requires its own applicable notice review before distribution;
Windows static-CRT redistribution and native runtime dependencies also require
review on the Windows build.

Component release tags use prefix-free SemVer: for example, `"tag": "0.1.0"`,
not `v0.1.0`. This is distinct from
[Follow 4D version](https://blog.4d.com/follow-4d-version-a-smarter-way-to-manage-your-dependencies/)
host-aligned tags such as `20.2.3` and `20R3.2`; ordinary SemVer does not imply
Follow 4D compatibility.
