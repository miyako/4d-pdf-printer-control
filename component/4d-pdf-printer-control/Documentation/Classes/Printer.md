# Printer

`cs.PdfPrinter.Printer.new(target : Text)` uses `macOS-universal` on macOS and
requires explicit `Windows-x64` on Windows. The bundled CLI version response is
`{"protocol":1,"version":"0.1.0"}`.

## Operations

| Method | Behavior |
| --- | --- |
| `validateDestination(file)` | Validates an absolute `.pdf` pathname; does not create it or test permissions. |
| `register(file)` | On Windows creates a single-use registration and returns its `id` and `selector` in `value`; on macOS only validates the destination. |
| `submitted(id)` | Windows: marks a registration submitted immediately before the print job starts. |
| `status(id)` | Windows: returns the printer's completion, `pending`, an error, or `indeterminate`. |
| `cancel(id)` | Windows: requests cooperative cancellation; it does not prove output is absent. |
| `print(file; action; callback)` | Sets up a destination, invokes the 4D print Formula, restores prior settings, and invokes the optional callback once with the current result. |
| `wait(id; attempts; callback)` | Synchronously polls Windows status up to 1–20 times, one second apart, then invokes the optional callback once. |
| `version()` | Returns the bundled helper version. |

`action` and `callback` are `4D.Function` formula objects. `action` executes on the
calling process and must open, perform and close the intended print job.
`callback` receives the result as its first argument. Neither operation creates
a worker or provides an asynchronous notification. A `pending` result requires
another `status` or `wait` call. `wait` is bounded by its attempt count, not a
strict wall-clock deadline: each helper call has its own 30-second timeout.

On Windows `print` registers the destination, selects **Generic Print to PDF
(Silent)**, sets the spooler document name to the returned selector, and marks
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
