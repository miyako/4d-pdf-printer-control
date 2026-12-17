# Windows handoff: 4D PDF printer control

## Assignment

Implement and verify the approved design in
[`miyako/4d-pdf-printer-control`](https://github.com/miyako/4d-pdf-printer-control).
The `main` baseline when this was written is
`921b1a54510b9573a8b8837b4c97ae859d8b9ebb`; fetch and inspect the current
state before working. This is implementation work for a Windows agent, not
just a test of the existing component.

The goal is simple: a 4D developer uses existing 4D printing code and its
`SET PRINT OPTION` destination to produce a PDF. Windows must use the
separately installed **Generic Print to PDF (Silent)** virtual printer.
The user reports Microsoft Print to PDF is unreliable from 4D; do not
substitute it. macOS retains its existing native PDF behavior.

## Implement

1. Read the already-configured PDF destination with `GET PRINT OPTION` before
   changing printers. Do not require the developer to supply the path a second
   time. Verify the supported destination mode and path syntax against the
   actual 4D workflow. Report an invalid or unavailable destination clearly;
   preserve the existing explicit-file API as an alternative.
2. Change the bundled Rust helper so it discovers and launches the **installed
   printer package's own client** automatically, in the correct package
   context. Users should not manage PATH, aliases, helper executables or
   package storage. Microsoft documents a package-family-specific execution
   alias that is independent of the global alias setting. Verify the selected
   package's identity, supported version, and association with the intended
   silent queue. Fail clearly if missing or ambiguous; never select an
   arbitrary PATH executable or silently use another printer.
3. Keep the printer client's existing registration, submission, status and
   cancellation protocol authoritative. Do not copy its executable into the
   component without establishing package identity, or independently
   reimplement its private storage protocol. Invoke it without a shell;
   preserve arguments, stdout, stderr and exit status.
4. Provide a small configured-destination entry point around existing 4D
   print actions. Preserve the existing explicit-file API. Support the
   split-phase registration/result workflow where necessary and a single-call
   operation for callers who prefer it. Do not add a background service or
   make a callback mandatory.
5. On Windows, capture the destination and current settings, register the
   destination, select the matched custom queue, set the exact spooler
   document-name selector, and mark the registration submitted immediately
   before the print action. Verify whether the queue needs its destination
   reset to printer mode. Restore the original printer and settings on every
   exit, and report restoration failures without hiding the original error.
6. Preserve the sample form and the user's exact
   `OPEN URL("file://"+$destination.path)` edit. Update the sample, API
   documentation and English, Japanese, French, German and Spanish README
   sections to show the simplest existing-code workflow. The Windows
   prerequisite visible to the developer is installation of the custom
   printer, not manual alias setup.

## Correctness boundaries

- 4D documents retrieving the destination, but the actual Windows path
  representation, round-trip and effects of selecting another printer need
  verification. Do not guess or silently invent a path.
- Upstream registration is single-use. Report acknowledged success, pending,
  failure and indeterminate outcomes distinctly. Cancellation is cooperative;
  output can already exist after an uncertain result. Do not automatically
  retry a job or claim atomicity.
- Upstream `status` can create a cancellation record after its deadline; it
  is not always read-only. A lost `register` reply can leave an unknown
  registration, and a lost `submitted` reply can mean submission occurred.
  Do not repeat either operation blindly. The component's 30-second
  SystemWorker timeout is shorter than the printer's default five-minute
  completion budget; a timed-out child may still be running.
- A synchronous callback reports its result at invocation time; it is not an
  asynchronous completion notification. On macOS, do not claim a completed
  PDF merely because the print action returned.
- Printing settings may be process-local or shared in legacy 4D compatibility
  mode. Preserve settings and do not claim to coordinate unrelated host
  printing unless the implementation actually does so.
- The upstream engineering record states that deployment and further print
  trials are on hold. Check whether that remains applicable to the exact
  installed release and obtain any required owner authorization. Do not
  install, repair or change trust or system settings without authorization.
- Preserve user-created and untracked files. Do not bypass release or signing
  checks, infer Windows behavior from macOS, or treat a file's presence as
  proof of acknowledged completion.

## Verify on Windows

Use the real installed custom printer and real 4D. Record the Windows and 4D
versions, package identity and version, queue, component revision and test
mode. Use synthetic content and fresh paths.

- Check `SET PRINT OPTION` / `GET PRINT OPTION` round-trips before switching
  printers, including spaces and Unicode, and check restoration on errors.
- Verify automatic activation of the intended packaged client and captured
  streams and exit codes. Where authorized, test with the global alias disabled
  and PATH not containing the client; the package-specific activation path
  should still work.
- Print the sample form without a Save As dialog, verify that the spooler job
  name equals the registered selector, inspect the real client completion
  result, and parse the PDF to verify its expected content.
- Exercise missing or ambiguous installation/queue, invalid destination,
  client failure and settings restoration. Never retry an uncertain print
  blindly. Check both split-phase and single-call flows if implemented.
- Run focused automated checks and, where available, validate the actual
  unpacked final compiled component in a 4D host. Distinguish source versus
  packaged checks, successes versus `not_run`, and save evidence outside
  disposable worktrees.

## References

- [4D GET PRINT OPTION](https://developer.4d.com/docs/21/commands/get-print-option)
- [4D SET PRINT OPTION](https://developer.4d.com/docs/21/commands/set-print-option)
- [Windows package-specific activation aliases](https://devblogs.microsoft.com/insidemsix/activation-via-command-line/)
- [Printer client and protocol](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/Client.cpp)
- [Printer package storage](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/Job.h)
- [Printer installation verifier](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/tools/VerifyInstall.ps1)
