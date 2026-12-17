# 4D PDF printer control

[English](#english) · [日本語](#日本語) · [Français](#français) ·
[Deutsch](#deutsch) · [Español](#español)

## English

### How printing works

The two platforms use **different PDF printers**:

- **macOS:** the component selects 4D's built-in **Generic PDF driver** and
  sets the output file in 4D's print settings. Your 4D print method produces
  the document. The bundled Rust helper validates the destination; the
  Windows printer application is not used.
- **Windows:** the component selects **Generic Print to PDF (Silent)**, a
  virtual printer supplied by a separate application. This is **not** 4D's
  Generic PDF driver or Microsoft Print to PDF. The virtual printer processes
  the 4D print job and writes the PDF.

On Windows there are three steps:

1. **Set the destination:** the 4D component calls its bundled Rust program,
   `pdf-printer-control.exe`. It checks inputs and forwards the request to
   `generic-pdf.exe`, the command-line client installed with the printer
   application. That client registers the requested file and returns a unique
   selector (a matching token).
2. **Print:** the component selects the Silent printer, sets the selector as
   the print job's document name, and tells the client the job is about to be
   submitted. It then calls your 4D print method. The printer application uses
   the matching selector to associate that job with the registered file.
3. **Check:** if no earlier error occurred, the component asks the client for
   the job status after the print method returns and settings restoration is
   attempted. It may still be `pending`; a failure or timeout can be indeterminate.

`generic-pdf.exe` is the printer application's client, **not** the printer
itself. The Rust helper is an adapter between 4D and that client; it is **not**
a PDF printer either. Windows uses the installed package's package-specific activation alias to find
`generic-pdf.exe`; PATH and the global alias setting are not used. See [Windows setup](#windows-setup)
for how it is installed and checked. Silent printing and selector propagation
from 4D have not yet been confirmed on Windows.

### Try the sample

The sample's 4D project source is in [`tests/host`](tests/host). A checkout
does **not** contain a built component or a ready-to-open sample ZIP.

1. Build the component separately using [build and validation](#build-and-validation),
   then install its `.4dbase` package in `tests/host/Components/`.
   The packaged component includes its `pdf-printer-control` helper.
2. Open [`tests/host/Project/Host.4DProject`](tests/host/Project/Host.4DProject)
   in 4D and run the project method `RunSample`. It prints the `PrintFixture`
   form to `4D PDF sample.pdf` in Documents and asks the OS to open it.
3. Check the PDF for **PDF print probe**. Before running again, move or rename
   the previous PDF: the component refuses an existing destination. `OPEN URL`
   is called even if printing fails, so an old PDF does not prove a new print.

A separately prepared sample ZIP, if provided to you, is a different packaged
copy with its component already included. It is not part of this repository;
no public download is assumed.

**macOS:** an earlier sample produced a PDF on Apple Silicon. The component returns
`indeterminate`, even when the PDF is created; inspect the file.

### Windows setup

The component does **not** install or configure a Windows printer. It needs the
separate **Generic Print to PDF** application. The application's installer adds
two printers, including **Generic Print to PDF (Silent)**, and automatically
registers its client with Windows. The component locates its package-specific
activation alias automatically; it does not install or configure the printer.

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

The helper requires version 0.2.7.0 and verifies the queue's package association.
No PATH or global execution-alias configuration is required.

Successful printing from 4D and job-name propagation have not yet been confirmed
on Windows.

### Use in your project

Install the component in the host's `Components/` folder. The sample's
[`SamplePDF`](tests/host/Project/Sources/Methods/SamplePDF.4dm) configures
the existing print destination and calls `printConfigured` with a formula;
[`ProbeAction`](tests/host/Project/Sources/Methods/ProbeAction.4dm) opens,
prints and closes the job. Adapt the form and action for your document.

```4d
var $printer : cs.PdfPrinter.Printer
var $target : Text
var $result : Object
var $destination : 4D.File
$destination:=Folder(fk documents folder).file("example.pdf")
$target:="macOS-universal"
If (Is Windows)
  $target:="Windows-x64"
End if
$printer:=cs.PdfPrinter.Printer.new($target)
SET PRINT OPTION(Destination option; 3; $destination.platformPath)
If (OK=1)
  $result:=$printer.printConfigured(Formula(PrintDocument); Null)
Else
  $result:=New object("ok"; False; "error"; New object("code"; "destination_unavailable"; "message"; "Cannot configure PDF destination"))
End if
```

The destination must be a new absolute PDF file. 4D's current printer must support that
setting; the sample temporarily selects 4D's Generic PDF driver to configure
it, then restores the original settings. On Windows the actual print still goes
to **Generic Print to PDF (Silent)**, not Microsoft Print to PDF. Alternatively, keep the explicit-file API
`print($destination; Formula(PrintDocument); Null)`. For split-phase printing,
call `registerConfigured()`, then pass its successful result once to
`printRegistered($prepared; Formula(PrintDocument); Null)`. A callback may replace `Null`;
it runs synchronously. The action must open and close the print job. Serialize
operations sharing print settings. Printing is not atomic; on failure or
timeout, reconcile before retrying: output may already exist or a registration
may have been created without an acknowledged response. Windows may return `pending`:
use `status` or `wait` with `$result.registration.id`.
See the [Printer API](component/4d-pdf-printer-control/Documentation/Classes/Printer.md)
for the complete contract and limitations.

On Windows ARM64 using x64-emulated 4D 21.2, a nonprinting check confirmed the
Unicode destination round-trip and silent-queue printer-mode setting. Windows
printing, selector propagation, native x64 behavior and the final compiled
package remain unverified; this is not release acceptance.

## 日本語

### 印刷の仕組み

両 OS では **異なる PDF プリンター** を使用します。

- **macOS：** 4D 標準の **Generic PDF driver** を選び、4D の印刷設定に
  出力先を指定します。4D の印刷メソッドが文書を印刷します。組み込みの Rust
  ヘルパーは出力先を検証し、Windows のプリンターアプリは使用しません。
- **Windows：** 別途インストールするアプリの仮想プリンター
  **Generic Print to PDF (Silent)** を選びます。これは 4D の Generic PDF driver
  や Microsoft Print to PDF とは別物です。この仮想プリンターが 4D の印刷ジョブを
  処理して PDF を作成します。

Windows では次の順に動作します。

1. **出力先の登録：** コンポーネントは同梱の Rust プログラム
   `pdf-printer-control.exe` を呼びます。このプログラムは入力を検証し、
   プリンターアプリに付属するコマンド用プログラム `generic-pdf.exe` に要求を
   渡します。後者が保存先を登録し、対応付け用の固有の識別子（selector）を返します。
2. **印刷：** コンポーネントは Silent プリンターを選び、識別子を印刷ジョブの
   文書名に設定します。送信直前であることをコマンド用プログラムに通知してから、
   4D の印刷メソッドを呼びます。プリンターアプリは識別子が一致するジョブを
   登録済みの保存先に対応付けます。
3. **確認：** 印刷メソッドの終了と設定の復元を試みた後、エラーがなければ
   コンポーネントは状態を一度問い合わせます。`pending`（処理中）の場合や、
   失敗・タイムアウト時に結果を確定できない場合があります。

`generic-pdf.exe` はプリンターアプリへの操作窓口であり、プリンターそのものでは
ありません。Rust ヘルパーは 4D とその操作窓口をつなぐプログラムで、これも
プリンターではありません。Windows が `generic-pdf.exe` を見つけるために
登録するパッケージ固有の実行エイリアスを使用します。PATH や全体のエイリアス設定は不要です。
Windows での 4D からの無言印刷と識別子の伝達はまだ確認できていません。

### サンプルを試す

サンプルの 4D プロジェクトのソースは [`tests/host`](tests/host) にあります。
チェックアウトにはビルド済みコンポーネントや実行可能なサンプル ZIP は含まれません。

1. [ビルドと検証](#build-and-validation)に従いコンポーネントを別途ビルドし、
   その `.4dbase` パッケージを `tests/host/Components/` に配置します。
   パッケージには `pdf-printer-control` ヘルパーが含まれます。
2. 4D で [`tests/host/Project/Host.4DProject`](tests/host/Project/Host.4DProject)
   を開き、プロジェクトメソッド `RunSample` を実行します。「書類」フォルダーの
   `4D PDF sample.pdf` が開かれます。中の `PDF print probe` を確認してください。
3. 再実行前に PDF を移動するか名前を変更してください。印刷に失敗しても
   `OPEN URL` は呼ばれるため、古い PDF と間違えないでください。

別途作成されたサンプル ZIP を受け取った場合、それはコンポーネントを同梱した
別のパッケージです。このリポジトリには含まれず、公開ダウンロードを前提としません。

以前のサンプルでは macOS の Apple Silicon で PDF の生成を確認しました。戻り値は
`indeterminate` のため、ファイルを確認してください。ビルド済みコンポーネントには
`pdf-printer-control` ヘルパーが含まれるため、別途インストールする必要はありません。
Windows では別のアプリ **Generic Print to PDF** が必要です。コンポーネントは
プリンターやその設定をインストールしません。アプリのインストーラーが
**Generic Print to PDF (Silent)** などのプリンターとパッケージ固有の
クライアントを自動的に登録します。手動での設定は不要です。

**保留中：** [プリンタープロジェクト](https://github.com/miyako/4d-pdf-printer/blob/5968965342f6571e381b2d1fd318b9b315d9dc52/desktop-pdf/README.md)
では現在、配布と追加の印刷テストを保留しています。以下は保留の解除後、または
テストが許可された場合の手順です。

1. Windows 11 24H2 以降の x64 PC で、[プリンターのリリース](https://github.com/miyako/4d-pdf-printer/releases/tag/v0.2.7.0)
   から `GenericPrintToPDF-0.2.7.0-sideload.zip` をダウンロードして展開し、
   `Install.cmd` をダブルクリックします。画面の指示に従い、検証の終了を待ちます。
2. **設定 → Bluetooth とデバイス → プリンターとスキャナー** で
   **Generic Print to PDF (Silent)** があることを確認します。

ヘルパーはバージョン 0.2.7.0 とキューのパッケージとの関連を確認します。

Windows での 4D 印刷の成功とジョブ名の伝達はまだ確認できていません。
ソースから試すには、[英語の手順](#try-the-sample)を参照してください。

既存の印刷先を使う最小例（`$printer` は `cs.PdfPrinter.Printer`）:

```4d
SET PRINT OPTION(Destination option; 3; $destination.platformPath)
If (OK=1)
  $result:=$printer.printConfigured(Formula(PrintDocument); Null)
End if
```

`SET PRINT OPTION` の `OK` を確認してください。設定できない場合、サンプルは
一時的に 4D の Generic PDF driver を選びます。Windows の実際の印刷先は
Silent キューです。明示的なファイル指定の
`print` も利用できます。分割する場合は `registerConfigured()` の成功結果を
`printRegistered` に一度だけ渡します。

## Français

### Comment fonctionne l'impression

Les deux systèmes utilisent des **imprimantes PDF différentes** :

- **macOS :** le composant sélectionne le **Generic PDF driver** intégré à 4D
  et définit le fichier de destination dans les réglages d'impression de 4D.
  Votre méthode 4D imprime le document. L'outil Rust inclus vérifie la
  destination ; l'application d'impression Windows n'est pas utilisée.
- **Windows :** le composant sélectionne **Generic Print to PDF (Silent)**,
  une imprimante virtuelle fournie par une application distincte. Ce n'est ni
  le Generic PDF driver de 4D ni Microsoft Print to PDF. L'imprimante virtuelle
  traite le travail 4D et produit le PDF.

Sous Windows, voici les étapes :

1. **Destination :** le composant appelle son programme Rust inclus,
   `pdf-printer-control.exe`. Celui-ci vérifie les entrées et transmet la
   demande à `generic-pdf.exe`, le programme de commande installé avec
   l'imprimante. Ce dernier enregistre le fichier demandé et renvoie un
   identifiant unique de correspondance (*selector*).
2. **Impression :** le composant sélectionne l'imprimante Silent, place cet
   identifiant dans le nom du document du travail et indique au programme que
   le travail va être soumis. Il appelle ensuite votre méthode d'impression 4D.
   L'application d'impression associe le travail au fichier enregistré grâce à
   cet identifiant.
3. **Vérification :** après le retour de la méthode et la tentative de
   restauration des réglages, le composant demande l'état si aucune erreur
   n'est survenue. Il peut être `pending` (en attente) ; un échec ou un délai
   expiré peut rester indéterminé.

`generic-pdf.exe` est le client de l'application, **pas** l'imprimante. L'outil
Rust relie 4D à ce client et n'est pas non plus une imprimante. Windows trouve
`generic-pdf.exe` grâce à l'alias propre au paquet, sans configuration de PATH
ou de l'alias global. L'impression sans dialogue et la
transmission de l'identifiant depuis 4D restent à confirmer sous Windows.

### Essayer l'exemple

Le code source du projet 4D d'exemple se trouve dans [`tests/host`](tests/host).
Le dépôt ne contient ni composant compilé ni ZIP d'exemple prêt à ouvrir.

1. Compilez séparément le composant selon [les instructions de compilation](#build-and-validation),
   puis installez son paquet `.4dbase` dans `tests/host/Components/`.
   Ce paquet contient l'outil `pdf-printer-control`.
2. Ouvrez [`tests/host/Project/Host.4DProject`](tests/host/Project/Host.4DProject)
   dans 4D et exécutez la méthode projet `RunSample`. Le fichier
   `4D PDF sample.pdf` dans Documents est ouvert : vérifiez le texte
   `PDF print probe`.
3. Avant de recommencer, déplacez ou renommez le PDF. `OPEN URL` est appelé
   même en cas d'échec : un ancien fichier ne prouve pas une nouvelle impression.

Un ZIP d'exemple préparé séparément, s'il vous est fourni, est une copie
distincte qui inclut le composant. Il ne fait pas partie de ce dépôt ; aucun
téléchargement public n'est supposé.

Un exemple antérieur a produit un PDF sur macOS Apple Silicon ; le résultat reste
`indeterminate`, vérifiez le fichier. Le composant compilé inclut son propre
outil `pdf-printer-control` ; aucune installation séparée n'est nécessaire pour
celui-ci. Sous Windows, il faut aussi l'application distincte **Generic Print to
PDF** : le composant n'installe ni ne configure l'imprimante. L'installateur de
l'application ajoute les imprimantes, dont **Generic Print to PDF (Silent)**,
et enregistre automatiquement son client auprès de Windows. Le composant
utilise l'alias propre au paquet, sans configuration manuelle.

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

L'outil vérifie la version 0.2.7.0 et l'association de la file au paquet.

La réussite de l'impression 4D et la transmission du nom du travail sous Windows
ne sont pas encore confirmées. Pour les sources, voir les [instructions en anglais](#try-the-sample).

Avec l'objet `$printer` de type `cs.PdfPrinter.Printer` :

```4d
SET PRINT OPTION(Destination option; 3; $destination.platformPath)
If (OK=1)
  $result:=$printer.printConfigured(Formula(PrintDocument); Null)
End if
```

Vérifiez `OK` après le réglage. Si nécessaire, l'exemple sélectionne
temporairement le pilote PDF générique de 4D pour la configuration ; sous
Windows, l'impression utilise bien la file Silent. `print` accepte toujours un fichier explicite ;
pour séparer les étapes, passez une seule fois le résultat de
`registerConfigured()` à `printRegistered`.

## Deutsch

### So funktioniert der Druck

Die beiden Plattformen verwenden **unterschiedliche PDF-Drucker**:

- **macOS:** Die Komponente wählt den in 4D eingebauten **Generic PDF driver**
  und setzt die Zieldatei in den 4D-Druckeinstellungen. Ihre 4D-Druckmethode
  druckt das Dokument. Das enthaltene Rust-Hilfsprogramm prüft das Ziel; die
  Windows-Druckeranwendung wird nicht verwendet.
- **Windows:** Die Komponente wählt **Generic Print to PDF (Silent)**, einen
  virtuellen Drucker aus einer separaten Anwendung. Dieser ist weder der
  Generic PDF driver von 4D noch Microsoft Print to PDF. Der virtuelle Drucker
  verarbeitet den 4D-Druckauftrag und erstellt das PDF.

Unter Windows läuft es so ab:

1. **Ziel registrieren:** Die Komponente ruft ihr enthaltenes Rust-Programm
   `pdf-printer-control.exe` auf. Dieses prüft die Eingaben und leitet sie an
   `generic-pdf.exe` weiter, das mit der Druckeranwendung installierte
   Befehlsprogramm. Dieses registriert die Zieldatei und gibt eine eindeutige
   Kennung (*selector*) zur Zuordnung zurück.
2. **Drucken:** Die Komponente wählt den Silent-Drucker, setzt die Kennung
   als Dokumentnamen des Druckauftrags und meldet dem Befehlsprogramm die
   bevorstehende Übermittlung. Danach ruft sie Ihre 4D-Druckmethode auf. Die
   Druckeranwendung ordnet den Auftrag anhand der Kennung der registrierten
   Datei zu.
3. **Prüfen:** Nach Rückkehr der Druckmethode und dem Versuch, die Einstellungen
   wiederherzustellen, fragt die Komponente bei fehlerfreiem Ablauf den
   Auftragsstatus ab. Er kann noch `pending` (ausstehend) sein; Fehler oder
   Zeitüberschreitungen können ein unbestimmtes Ergebnis hinterlassen.

`generic-pdf.exe` ist der Client der Druckeranwendung, **nicht** der Drucker.
Das Rust-Hilfsprogramm verbindet 4D mit diesem Client und ist ebenfalls kein
Drucker. Windows findet `generic-pdf.exe` über den paketspezifischen Ausführungsalias, unabhängig von
PATH und dem globalen Alias. Der dialoglose Druck und die
Übertragung der Kennung aus 4D sind unter Windows noch nicht bestätigt.

### Beispiel ausprobieren

Der Quellcode des 4D-Beispielprojekts liegt in [`tests/host`](tests/host).
Der Checkout enthält weder eine gebaute Komponente noch ein startfertiges
Beispiel-ZIP.

1. Die Komponente nach der [Build-Anleitung](#build-and-validation) separat
   erstellen und ihr `.4dbase`-Paket in `tests/host/Components/` installieren.
   Das Paket enthält das Hilfsprogramm `pdf-printer-control`.
2. [`tests/host/Project/Host.4DProject`](tests/host/Project/Host.4DProject)
   in 4D öffnen und die Projektmethode `RunSample` ausführen. In Dokumente wird
   `4D PDF sample.pdf` geöffnet; den Text `PDF print probe` prüfen.
3. Vor einem erneuten Versuch die PDF verschieben oder umbenennen. `OPEN URL`
   wird auch bei einem Fehler aufgerufen; eine alte PDF beweist keinen neuen Druck.

Ein separat bereitgestelltes Beispiel-ZIP ist eine andere, bereits mit der
Komponente ausgestattete Kopie. Es gehört nicht zu diesem Repository; ein
öffentlicher Download wird nicht vorausgesetzt.

Ein früheres Beispiel erzeugte auf macOS mit Apple Silicon eine PDF. Das Ergebnis
bleibt `indeterminate`, daher die Datei prüfen. Die gebaute Komponente enthält
bereits ihr Hilfsprogramm `pdf-printer-control`; dieses muss nicht separat
installiert werden. Unter Windows ist zusätzlich die separate Anwendung
**Generic Print to PDF** nötig; die Komponente installiert oder konfiguriert
keinen Drucker. Der Installer fügt die Drucker hinzu, darunter **Generic Print to
PDF (Silent)**, und registriert bei Windows automatisch seinen Client. Die Komponente verwendet dessen
paketspezifischen Alias ohne manuelle Konfiguration.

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

Das Hilfsprogramm prüft Version 0.2.7.0 und die Paketzuordnung der Warteschlange.

Ein erfolgreicher 4D-Druck und die Übertragung des Auftragsnamens unter Windows
sind noch nicht bestätigt.
Für den Quellcode siehe die [englische Anleitung](#try-the-sample).

Mit `$printer` vom Typ `cs.PdfPrinter.Printer`:

```4d
SET PRINT OPTION(Destination option; 3; $destination.platformPath)
If (OK=1)
  $result:=$printer.printConfigured(Formula(PrintDocument); Null)
End if
```

Prüfen Sie `OK` nach dem Setzen. Bei Bedarf wählt das Beispiel zum Konfigurieren
vorübergehend den generischen PDF-Treiber von 4D; unter Windows erfolgt der
eigentliche Druck über die Silent-Warteschlange. `print` akzeptiert weiterhin eine explizite
Datei; für getrennte Schritte das Ergebnis von `registerConfigured()` einmal
an `printRegistered` übergeben.

## Español

### Cómo funciona la impresión

Las dos plataformas usan **impresoras PDF distintas**:

- **macOS:** el componente selecciona el **Generic PDF driver** integrado en
  4D y establece el archivo de destino en los ajustes de impresión de 4D. Su
  método de impresión de 4D imprime el documento. El ejecutable Rust incluido
  valida el destino; no se usa la aplicación de impresora de Windows.
- **Windows:** el componente selecciona **Generic Print to PDF (Silent)**, una
  impresora virtual de una aplicación independiente. No es el Generic PDF driver
  de 4D ni Microsoft Print to PDF. La impresora virtual procesa el trabajo de
  4D y genera el PDF.

En Windows el proceso es el siguiente:

1. **Registrar el destino:** el componente llama a su programa Rust incluido,
   `pdf-printer-control.exe`. Este valida las entradas y pasa la petición a
   `generic-pdf.exe`, el programa de comandos instalado con la impresora. Este
   registra el archivo solicitado y devuelve un identificador único (*selector*)
   para asociarlo al trabajo.
2. **Imprimir:** el componente selecciona la impresora Silent, pone el
   identificador como nombre del documento del trabajo y avisa al programa
   de que va a enviarlo. Después llama a su método de impresión de 4D. La
   aplicación de impresión utiliza el identificador para asociar el trabajo
   con el archivo registrado.
3. **Comprobar:** tras volver del método e intentar restaurar los ajustes, si
   no hubo errores el componente consulta el estado. Puede seguir en `pending`
   (pendiente); un fallo o tiempo de espera puede dejar un resultado indeterminado.

`generic-pdf.exe` es el cliente de la aplicación de impresora, **no** la
impresora. El ejecutable Rust conecta 4D con ese cliente y tampoco es una
impresora. Windows encuentra `generic-pdf.exe` mediante el alias específico del paquete, sin configurar PATH
ni el alias global. La impresión sin
diálogo y la transmisión del identificador desde 4D aún no están confirmadas
en Windows.

### Probar el ejemplo

El código fuente del proyecto 4D de ejemplo está en [`tests/host`](tests/host).
La copia del repositorio no incluye el componente compilado ni un ZIP de
ejemplo listo para abrir.

1. Compile el componente por separado siguiendo las [instrucciones de compilación](#build-and-validation)
   e instale su paquete `.4dbase` en `tests/host/Components/`. El paquete
   incluye el ejecutable `pdf-printer-control`.
2. Abra [`tests/host/Project/Host.4DProject`](tests/host/Project/Host.4DProject)
   en 4D y ejecute el método de proyecto `RunSample`. Se abre `4D PDF sample.pdf` en
   Documentos; compruebe el texto `PDF print probe`.
3. Antes de repetir, mueva o cambie el nombre del PDF. `OPEN URL` se llama
   incluso si falla la impresión: un PDF anterior no demuestra una impresión nueva.

Un ZIP de ejemplo preparado por separado, si se lo facilitan, es otra copia
que ya incluye el componente. No forma parte de este repositorio; no se
presupone una descarga pública.

Un ejemplo anterior generó un PDF en macOS con Apple Silicon. El resultado sigue
siendo `indeterminate`, así que compruebe el archivo. El componente compilado
ya incluye su ejecutable auxiliar `pdf-printer-control`; no necesita instalarlo
por separado. En Windows también hace falta la aplicación independiente
**Generic Print to PDF**; el componente no instala ni configura la impresora.
El instalador de la aplicación añade las impresoras, incluida **Generic Print
to PDF (Silent)**, y registra automáticamente su cliente en Windows. El
componente usa el alias específico del paquete sin configuración manual.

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

El programa comprueba la versión 0.2.7.0 y la asociación de la cola al paquete.

La impresión correcta desde 4D y la transmisión del nombre del trabajo aún no
están confirmadas en Windows.
Para usar el código fuente, consulte las [instrucciones en inglés](#try-the-sample).

Con `$printer` de tipo `cs.PdfPrinter.Printer`:

```4d
SET PRINT OPTION(Destination option; 3; $destination.platformPath)
If (OK=1)
  $result:=$printer.printConfigured(Formula(PrintDocument); Null)
End if
```

Compruebe `OK` después de configurar. Si es necesario, el ejemplo selecciona
temporalmente el controlador PDF genérico de 4D para configurar; en Windows
la impresión se envía a la cola Silent. `print` sigue aceptando un archivo
explícito; para separar las fases, pase una sola vez el resultado de
`registerConfigured()` a `printRegistered`.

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
