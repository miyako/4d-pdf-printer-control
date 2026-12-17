# 4D PDF printer control

[English](#english) · [日本語](#日本語) · [Français](#français) ·
[Deutsch](#deutsch) · [Español](#español)

## English

### Try the sample

1. If you have the ready-to-open sample ZIP, unzip it and open
   `4D PDF sample.4dbase/Project/Host.4DProject` in 4D. It already contains
   the component.
2. In 4D, run the project method `RunSample`. It prints the `PrintFixture`
   form to `4D PDF sample.pdf` in Documents and asks the OS to open it.
3. Check the PDF for **PDF print probe**. Before running again, move or rename
   the previous PDF: the component refuses an existing destination. `OPEN URL`
   is called even if printing fails, so an old PDF does not prove a new print.

The sample source is in [`tests/host`](tests/host/Project/Host.4DProject).
The repository checkout alone does **not** contain the native helper. To use
that source host, install a built component `.4dbase` in `tests/host/Components/`
first. There is no published component release yet; see
[build and validation](#build-and-validation) to build one.

**macOS:** the sample produced a PDF on Apple Silicon. The component returns
`indeterminate`, even when the PDF is created; inspect the file.
**Windows:** install and configure
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
and enable its `generic-pdf.exe` alias separately. Printing from 4D and job
name propagation are not yet verified on Windows.

### Use in your project

Install the component in the host's `Components/` folder. The sample's
[`SamplePDF`](tests/host/Project/Sources/Methods/SamplePDF.4dm) calls
`cs.PdfPrinter.Printer.print` with a destination and a formula;
[`ProbeAction`](tests/host/Project/Sources/Methods/ProbeAction.4dm) opens,
prints and closes the job. Adapt the form and action for your document.

```4d
var $printer : cs.PdfPrinter.Printer
var $target : Text
var $result : Object
$target:="macOS-universal"
If (Is Windows)
  $target:="Windows-x64"
End if
$printer:=cs.PdfPrinter.Printer.new($target)
$result:=$printer.print($destination; Formula(PrintDocument); Null)
```

`$destination` is a new absolute `4D.File`. A callback may replace `Null`;
it runs synchronously. The action must open and close the print job. Serialize
operations sharing print settings. Printing is not atomic; on failure or
timeout, check for output before retrying. Windows may return `pending`:
use `status` or `wait` with `$result.registration.id`.
See the [Printer API](component/4d-pdf-printer-control/Documentation/Classes/Printer.md)
for the complete contract and limitations.

## 日本語

### サンプルを試す

1. 準備済みのサンプル ZIP を展開し、4D で
   `4D PDF sample.4dbase/Project/Host.4DProject` を開きます。
   コンポーネントは組み込み済みです。
2. プロジェクトメソッド `RunSample` を実行します。「書類」フォルダーの
   `4D PDF sample.pdf` が開かれます。中の `PDF print probe` を確認してください。
3. 再実行前に PDF を移動するか名前を変更してください。印刷に失敗しても
   `OPEN URL` は呼ばれるため、古い PDF と間違えないでください。

macOS の Apple Silicon で PDF の生成を確認済みです。戻り値は
`indeterminate` のため、ファイルを確認してください。Windows では別途
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
と `generic-pdf.exe` エイリアスが必要です。Windows の 4D 印刷は未検証です。
ソースから試すには、[英語の手順](#try-the-sample)を参照してください。

## Français

### Essayer l'exemple

1. Décompressez le ZIP d'exemple préparé et ouvrez
   `4D PDF sample.4dbase/Project/Host.4DProject` dans 4D. Le composant est inclus.
2. Exécutez la méthode projet `RunSample`. Le fichier
   `4D PDF sample.pdf` dans Documents est ouvert : vérifiez le texte
   `PDF print probe`.
3. Avant de recommencer, déplacez ou renommez le PDF. `OPEN URL` est appelé
   même en cas d'échec : un ancien fichier ne prouve pas une nouvelle impression.

La création du PDF a été vérifiée sur macOS Apple Silicon ; le résultat reste
`indeterminate`, vérifiez le fichier. Sous Windows,
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
et son alias `generic-pdf.exe` sont requis séparément ; l'impression 4D n'y
est pas encore vérifiée. Pour les sources, voir les [instructions en anglais](#try-the-sample).

## Deutsch

### Beispiel ausprobieren

1. Das vorbereitete Beispiel-ZIP entpacken und
   `4D PDF sample.4dbase/Project/Host.4DProject` in 4D öffnen. Die Komponente
   ist bereits enthalten.
2. Die Projektmethode `RunSample` ausführen. In Dokumente wird
   `4D PDF sample.pdf` geöffnet; den Text `PDF print probe` prüfen.
3. Vor einem erneuten Versuch die PDF verschieben oder umbenennen. `OPEN URL`
   wird auch bei einem Fehler aufgerufen; eine alte PDF beweist keinen neuen Druck.

Die PDF-Erstellung wurde auf macOS mit Apple Silicon geprüft. Das Ergebnis
bleibt `indeterminate`, daher die Datei prüfen. Unter Windows sind
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
und der Alias `generic-pdf.exe` separat erforderlich; der 4D-Druck ist dort
noch nicht verifiziert. Für den Quellcode siehe die [englische Anleitung](#try-the-sample).

## Español

### Probar el ejemplo

1. Descomprima el ZIP de ejemplo preparado y abra
   `4D PDF sample.4dbase/Project/Host.4DProject` en 4D. El componente ya está incluido.
2. Ejecute el método de proyecto `RunSample`. Se abre `4D PDF sample.pdf` en
   Documentos; compruebe el texto `PDF print probe`.
3. Antes de repetir, mueva o cambie el nombre del PDF. `OPEN URL` se llama
   incluso si falla la impresión: un PDF anterior no demuestra una impresión nueva.

La creación del PDF se verificó en macOS con Apple Silicon. El resultado sigue
siendo `indeterminate`, así que compruebe el archivo. En Windows se requieren
por separado [Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
y el alias `generic-pdf.exe`; la impresión desde 4D aún no está verificada.
Para usar el código fuente, consulte las [instrucciones en inglés](#try-the-sample).

## Maintainer reference

### Native helper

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

### Build and validation

Use the scripts and acceptance gates in [AGENTS.md](AGENTS.md). Local native
tests do not establish Windows printing, native Intel 4D execution, compiled ZIP
loading or Dependency Manager installation. Release artifacts require matching
native manifests, real compilation and a host test of the unpacked compiled ZIP.
On macOS, `python3 scripts/test_pdf_print.py --tool4d /path/to/tool4d` also
prints a one-page fixture and checks its text using `pdftotext`. It retains the
PDF and result in `build/pdf-print-probe.*`; this is an opt-in sample, not a
completion guarantee. Supply `--component` with an unpacked compiled `.4dbase`
to probe that artifact instead of source.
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
