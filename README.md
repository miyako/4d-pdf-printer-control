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
The built component bundles its own `pdf-printer-control` helper; you do not
install that helper separately. A source checkout contains the helper's source,
not its executable. To use the source host, first install a built component
`.4dbase` in `tests/host/Components/`. There is no published component release
yet; see
[build and validation](#build-and-validation) to build one.

**macOS:** the sample produced a PDF on Apple Silicon. The component returns
`indeterminate`, even when the PDF is created; inspect the file.
**Windows:** in addition to the bundled helper, install and configure
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
and enable its `generic-pdf.exe` app execution alias. This separate application
provides the printer and its own CLI; the bundled helper calls that CLI. Successful
printing from 4D and job name propagation have not yet been confirmed on Windows.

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
`indeterminate` のため、ファイルを確認してください。ビルド済みコンポーネントには
`pdf-printer-control` ヘルパーが含まれるため、別途インストールする必要はありません。
Windows ではこれに加えて、プリンターと CLI を提供する
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
を別途インストール・設定し、`generic-pdf.exe` アプリ実行エイリアスを有効にしてください。
組み込みヘルパーがこの CLI を呼び出します。Windows での 4D 印刷の成功と
ジョブ名の伝達はまだ確認できていません。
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
`indeterminate`, vérifiez le fichier. Le composant compilé inclut son propre
outil `pdf-printer-control` ; aucune installation séparée n'est nécessaire pour
celui-ci. Sous Windows, installez et configurez en plus
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
et activez son alias d'exécution `generic-pdf.exe`. Cette application distincte
fournit l'imprimante et son CLI, appelé par l'outil inclus. La réussite de
l'impression 4D et la transmission du nom du travail n'y sont pas encore
confirmées. Pour les sources, voir les [instructions en anglais](#try-the-sample).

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
bleibt `indeterminate`, daher die Datei prüfen. Die gebaute Komponente enthält
bereits ihr Hilfsprogramm `pdf-printer-control`; dieses muss nicht separat
installiert werden. Unter Windows zusätzlich
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
installieren und einrichten und den App-Ausführungsalias `generic-pdf.exe`
aktivieren. Diese separate Anwendung stellt den Drucker und ihr CLI bereit,
das vom enthaltenen Hilfsprogramm aufgerufen wird. Ein erfolgreicher 4D-Druck
und die Übertragung des Auftragsnamens unter Windows sind noch nicht bestätigt.
Für den Quellcode siehe die [englische Anleitung](#try-the-sample).

## Español

### Probar el ejemplo

1. Descomprima el ZIP de ejemplo preparado y abra
   `4D PDF sample.4dbase/Project/Host.4DProject` en 4D. El componente ya está incluido.
2. Ejecute el método de proyecto `RunSample`. Se abre `4D PDF sample.pdf` en
   Documentos; compruebe el texto `PDF print probe`.
3. Antes de repetir, mueva o cambie el nombre del PDF. `OPEN URL` se llama
   incluso si falla la impresión: un PDF anterior no demuestra una impresión nueva.

La creación del PDF se verificó en macOS con Apple Silicon. El resultado sigue
siendo `indeterminate`, así que compruebe el archivo. El componente compilado
ya incluye su ejecutable auxiliar `pdf-printer-control`; no necesita instalarlo
por separado. En Windows, instale y configure además
[Generic Print to PDF](https://github.com/miyako/4d-pdf-printer/tree/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf)
y active su alias de ejecución `generic-pdf.exe`. Esta aplicación independiente
proporciona la impresora y su propia CLI, a la que llama el ejecutable incluido.
La impresión correcta desde 4D y la transmisión del nombre del trabajo aún no
están confirmadas en Windows.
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
