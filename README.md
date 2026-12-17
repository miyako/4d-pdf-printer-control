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
### Windows setup

The component does **not** install or configure a Windows printer. It needs the
separate **Generic Print to PDF** application. The application's installer adds
two printers, including **Generic Print to PDF (Silent)**, and automatically
registers the command name `generic-pdf.exe` with Windows. That name is called
an *app execution alias*: it lets the component find the application's
command-line program. You do not create it yourself, and the component does
not install or enable it.

**Hold:** the [printer project](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/README.md)
currently places deployment and further print trials on hold. The following
steps describe setup once that hold is lifted or a trial is authorized:

1. On Windows 11 24H2 or later, x64, download
   `GenericPrintToPDF-0.2.7.0-sideload.zip` from the
   [printer release](https://github.com/miyako/4d-pdf-printer/releases/tag/v0.2.7.0).
   Unzip it and double-click `Install.cmd`. Follow its prompts and wait for
   installation verification.
2. Open **Settings → Bluetooth & devices → Printers & scanners** and check
   that **Generic Print to PDF (Silent)** appears.
3. Open PowerShell and run `where.exe generic-pdf.exe`. It should show the
   command's location, normally under your user profile's `Microsoft\WindowsApps`
   folder. This checks that the name can be found, not that printing works.
4. If it is not found, open **Settings → Apps → Advanced app settings → App
   execution aliases**, find the Generic Print to PDF / `generic-pdf.exe` entry
   and turn it on. Reopen PowerShell and check again. If the entry is missing or
   the command still cannot be found, consult the
   [printer installation guide](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/INSTALL.md);
   do not create an alias by hand.

Successful printing from 4D and job-name propagation have not yet been confirmed
on Windows.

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
Windows では別のアプリ **Generic Print to PDF** が必要です。コンポーネントは
プリンターやその設定をインストールしません。アプリのインストーラーが
**Generic Print to PDF (Silent)** などのプリンターと、Windows がプログラムを
見つけるための名前 `generic-pdf.exe`（アプリ実行エイリアス）を自動的に登録します。
この名前を手作業で作成する必要はなく、コンポーネントも登録・有効化しません。

**保留中：** [プリンタープロジェクト](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/README.md)
では現在、配布と追加の印刷テストを保留しています。以下は保留の解除後、または
テストが許可された場合の手順です。

1. Windows 11 24H2 以降の x64 PC で、[プリンターのリリース](https://github.com/miyako/4d-pdf-printer/releases/tag/v0.2.7.0)
   から `GenericPrintToPDF-0.2.7.0-sideload.zip` をダウンロードして展開し、
   `Install.cmd` をダブルクリックします。画面の指示に従い、検証の終了を待ちます。
2. **設定 → Bluetooth とデバイス → プリンターとスキャナー** で
   **Generic Print to PDF (Silent)** があることを確認します。
3. PowerShell を開き、`where.exe generic-pdf.exe` を実行します。通常はユーザーの
   `Microsoft\WindowsApps` フォルダー内の場所が表示されます。これは名前を
   発見できるかの確認であり、印刷の成功を保証しません。
4. 見つからない場合は **設定 → アプリ → アプリの詳細設定 → アプリ実行エイリアス**
   で Generic Print to PDF / `generic-pdf.exe` の項目をオンにし、PowerShell を
   開き直して再確認します。項目がない、または見つからない場合は
   [インストールガイド](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/INSTALL.md)
   を参照してください。エイリアスを手動で作成しないでください。

Windows での 4D 印刷の成功とジョブ名の伝達はまだ確認できていません。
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
celui-ci. Sous Windows, il faut aussi l'application distincte **Generic Print to
PDF** : le composant n'installe ni ne configure l'imprimante. L'installateur de
l'application ajoute les imprimantes, dont **Generic Print to PDF (Silent)**,
et enregistre automatiquement le nom `generic-pdf.exe` auprès de Windows.
Cet *alias d'exécution* est le nom qui permet au composant de trouver le
programme ; il ne faut pas le créer soi-même et le composant ne l'installe
ni ne l'active.

**En attente :** le [projet d'imprimante](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/README.md)
met actuellement en attente le déploiement et les nouveaux essais d'impression.
Voici les étapes à suivre après la levée de cette restriction ou pour un essai autorisé :

1. Sur Windows 11 24H2 ou ultérieur, x64, téléchargez
   `GenericPrintToPDF-0.2.7.0-sideload.zip` depuis la
   [version de l'imprimante](https://github.com/miyako/4d-pdf-printer/releases/tag/v0.2.7.0),
   décompressez-le et double-cliquez sur `Install.cmd`. Suivez les instructions
   et attendez la vérification.
2. Dans **Paramètres → Bluetooth et appareils → Imprimantes et scanners**,
   vérifiez la présence de **Generic Print to PDF (Silent)**.
3. Ouvrez PowerShell et lancez `where.exe generic-pdf.exe`. Le chemin doit
   apparaître, normalement dans `Microsoft\WindowsApps` de votre profil. Cela
   vérifie que le nom est trouvé, pas que l'impression fonctionne.
4. Sinon, ouvrez **Paramètres → Applications → Paramètres avancés des applications
   → Alias d'exécution des applications**, activez l'entrée Generic Print to PDF /
   `generic-pdf.exe`, puis rouvrez PowerShell et réessayez. Si l'entrée manque
   ou si la commande reste introuvable, consultez le
   [guide d'installation](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/INSTALL.md) ;
   ne créez pas l'alias manuellement.

La réussite de l'impression 4D et la transmission du nom du travail sous Windows
ne sont pas encore confirmées. Pour les sources, voir les [instructions en anglais](#try-the-sample).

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
installiert werden. Unter Windows ist zusätzlich die separate Anwendung
**Generic Print to PDF** nötig; die Komponente installiert oder konfiguriert
keinen Drucker. Der Installer fügt die Drucker hinzu, darunter **Generic Print to
PDF (Silent)**, und registriert bei Windows automatisch den Namen
`generic-pdf.exe`. Dieser *App-Ausführungsalias* ist der Name, über den die
Komponente das Programm findet. Sie müssen ihn nicht selbst erstellen; die
Komponente richtet ihn nicht ein.

**Zurückgestellt:** Das [Druckerprojekt](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/README.md)
hat die Bereitstellung und weitere Drucktests derzeit ausgesetzt. Die folgenden
Schritte gelten nach Aufhebung der Sperre oder für einen genehmigten Test:

1. Unter Windows 11 24H2 oder neuer, x64,
   `GenericPrintToPDF-0.2.7.0-sideload.zip` von der
   [Drucker-Version](https://github.com/miyako/4d-pdf-printer/releases/tag/v0.2.7.0)
   herunterladen, entpacken und `Install.cmd` doppelklicken. Den Anweisungen
   folgen und die Installationsprüfung abwarten.
2. Unter **Einstellungen → Bluetooth und Geräte → Drucker und Scanner** prüfen,
   ob **Generic Print to PDF (Silent)** angezeigt wird.
3. PowerShell öffnen und `where.exe generic-pdf.exe` ausführen. Der Pfad wird
   normalerweise unter `Microsoft\WindowsApps` im Benutzerprofil angezeigt.
   Dies prüft die Auffindbarkeit, nicht den Druck.
4. Falls nichts gefunden wird, unter **Einstellungen → Apps → Erweiterte
   App-Einstellungen → App-Ausführungsaliase** den Eintrag Generic Print to PDF /
   `generic-pdf.exe` einschalten. PowerShell neu öffnen und erneut prüfen. Fehlt
   der Eintrag oder bleibt der Befehl unauffindbar, die
   [Installationsanleitung](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/INSTALL.md)
   lesen; den Alias nicht von Hand erstellen.

Ein erfolgreicher 4D-Druck und die Übertragung des Auftragsnamens unter Windows
sind noch nicht bestätigt.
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
por separado. En Windows también hace falta la aplicación independiente
**Generic Print to PDF**; el componente no instala ni configura la impresora.
El instalador de la aplicación añade las impresoras, incluida **Generic Print
to PDF (Silent)**, y registra automáticamente en Windows el nombre
`generic-pdf.exe`. Este *alias de ejecución* permite al componente encontrar
el programa. No tiene que crearlo manualmente; el componente tampoco lo instala
ni lo activa.

**En espera:** el [proyecto de la impresora](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/README.md)
mantiene en espera el despliegue y las pruebas adicionales de impresión. Estos
pasos se aplican cuando se levante la restricción o se autorice una prueba:

1. En Windows 11 24H2 o posterior, x64, descargue
   `GenericPrintToPDF-0.2.7.0-sideload.zip` desde la
   [versión de la impresora](https://github.com/miyako/4d-pdf-printer/releases/tag/v0.2.7.0),
   descomprímalo y haga doble clic en `Install.cmd`. Siga las instrucciones y
   espere la verificación.
2. En **Configuración → Bluetooth y dispositivos → Impresoras y escáneres**,
   compruebe que aparece **Generic Print to PDF (Silent)**.
3. Abra PowerShell y ejecute `where.exe generic-pdf.exe`. Debería aparecer la
   ruta, normalmente en `Microsoft\WindowsApps` de su perfil. Esto comprueba
   que se encuentra el nombre, no que la impresión funcione.
4. Si no aparece, abra **Configuración → Aplicaciones → Configuración avanzada
   de aplicaciones → Alias de ejecución de aplicaciones**, active la entrada
   Generic Print to PDF / `generic-pdf.exe`, vuelva a abrir PowerShell y
   compruebe de nuevo. Si falta la entrada o sigue sin encontrarse el comando,
   consulte la [guía de instalación](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/INSTALL.md);
   no cree el alias a mano.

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
