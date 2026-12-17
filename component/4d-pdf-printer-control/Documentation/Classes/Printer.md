# Printer

`cs.PdfPrinter.Printer.new(target : Text)` uses `macOS-universal` on macOS and
requires explicit `Windows-x64` on Windows. The bundled CLI version response is
`{"protocol":1,"version":"0.1.1"}`.

## Operations

| Method | Behavior |
| --- | --- |
| `validateDestination(file)` | Validates an absolute `.pdf` pathname; does not create it or test permissions. |
| `register(file)` | On Windows creates a single-use registration and returns its `id` and `selector` in `value`; on macOS only validates the destination. |
| `submitted(id)` | Windows: marks a registration submitted immediately before the print job starts. |
| `status(id)` | Windows: returns the printer's completion, `pending`, an error, or `indeterminate`. |
| `cancel(id)` | Windows: requests cooperative cancellation; it does not prove output is absent. |
| `print(file; action; callback)` | Sets up a destination, invokes the 4D print Formula, restores prior settings, and invokes the optional callback once with the current result. |
| `printConfigured(action; callback)` | Reads the existing PDF destination before changing printers and prints using that destination. |
| `registerConfigured()` | Reads the configured PDF destination and, on Windows, registers it once. Returns the preparation for `printRegistered`. |
| `printRegistered(preparation; action; callback)` | Uses a preparation once, selects the printer and invokes the print action. On Windows the result retains the registration for `status` or `cancel`. |
| `wait(id; attempts; callback)` | Synchronously polls Windows status up to 1–20 times, one second apart, then invokes the optional callback once. |
| `version()` | Returns the bundled helper version. |

`action` and `callback` are `4D.Function` formula objects. `action` executes on the
calling process and must open, perform and close the intended print job.
`callback` receives the result as its first argument. Neither operation creates
a worker or provides an asynchronous notification. A `pending` result requires
another `status` or `wait` call. `wait` is bounded by its attempt count, not a
strict wall-clock deadline: each helper call has its own 30-second timeout.

Set `SET PRINT OPTION(Destination option; 3; $file.platformPath)` before
`printConfigured` or `registerConfigured`. A nonempty absolute PDF platform
pathname is required. The getter accepts mode 3, or mode 2 on Windows: 4D
21.2 returned mode 2 after setting mode 3 on its Generic PDF driver in a
nonprinting x64-emulated Windows ARM64 check. Mode 2 on macOS is not PDF.
The pathname must round-trip exactly through
`File(...; fk platform path)`; an unavailable, empty, unsupported or changed
path is rejected. Native Windows x64 round-tripping and printing remain
unverified. The explicit-file `print` remains available.

For split-phase use, pass the successful result of `registerConfigured` itself
to `printRegistered`. Do not copy or reuse it: the object is marked consumed on
the first print attempt, and Windows registrations are single-use. The
registration is retained even when setup fails, so a caller can request
cooperative cancellation with its ID when appropriate. A lost registration
reply is indeterminate and may have created an unknown registration; do not
repeat it blindly. Submissions are not automatically repeated or canceled after
an unconfirmed reply.

On Windows `print` registers the destination, selects **Generic Print to PDF
(Silent)**, sets the destination to printer mode, sets the spooler document name to the returned selector, and marks
the registration submitted immediately before invoking the action. The 4D
job-name propagation is unverified. The printer must be installed separately on
Windows 11 24H2 or newer. The helper locates version 0.2.7.0 of the installed
`FourDJapan.GenericPrintToPDF` package using its package-specific client alias;
it checks that the named silent queue belongs to that package before registration.
It does not use PATH or the globally enabled alias.
Registrations are single-use; do not resubmit. `status` may return `pending`
or `indeterminate`. A completion response identifies the printer's bound job,
whose `id` is distinct from the registration ID used to request the status.
The component reports indeterminate and unknown-acknowledgement completion
outcomes as `indeterminate`, and canceled-or-expired as `canceled`.
Cancellation is cooperative; a failure or timeout does
not prove output was not published.

On macOS `print` selects 4D's generic PDF driver and destination. The action
returning is not proof of PDF completion, so the result is `indeterminate`.
For example, 4D documents that
[`CLOSE PRINTING JOB`](https://developer.4d.com/docs/21/commands/close-printing-job)
sends the assembled document to the printer, not that the PDF is complete;
it provides no completion result to this component.
The method checks for an existing file, but cannot atomically prevent a
concurrent creator; 4D may replace an existing macOS destination. Windows
enforces additional profile, directory and no-overwrite rules.

The caller must serialize the complete lifecycle with all other code sharing
printing settings. Settings restoration is attempted even after errors;
`restore_failed` means callers must not assume settings were restored; its
`result` retains the original print outcome. An unconfirmed submission is
indeterminate and is not automatically canceled or repeated.
Neither filesystem publication nor printing is atomic.

Results preserve available process stdout, stderr and exit code. Failures use
`ok:false` and `error:{code,message,details?}`. If the callback fails,
`callback_failed` includes the original result in `result`. Windows results
from `print` also contain `registration` for later status or reconciliation.
The system-worker timeout cannot guarantee that a child process has stopped.
Treat launch failures, malformed responses, timeout and post-submission errors
as potentially indeterminate.
