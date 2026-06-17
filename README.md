# AsmTelegramBot (x64)

Un client HTTPS nativo per Windows scritto interamente in Assembly x86-64 (NASM). Il programma acquisisce un messaggio di testo da un file che va specificato in `config.inc`, ne esegue l'URL-encoding tramite le API di sistema e lo recapita a una chat di Telegram sfruttando le API dei server Bot su protocollo sicuro HTTPS.

Questo progetto nasce puramente come meme tecnologico e come esercizio di stile: l'obiettivo è dimostrare quanto sia assurdamente complesso e inutilmente strutturato inviare un semplice messaggio su Telegram scendendo al livello della CPU, senza dipendere da Python, Node.js o dalla stessa libreria di runtime del C (msvcrt.lib).

---

## Architettura e Soluzioni Tecniche

Nonostante la natura ironica del progetto, il codice implementa pattern a basso livello decisamente rigorosi per interfacciarsi correttamente con il kernel di Windows:

1. **Gestione dinamica dell'Heap:**
   Il programma richiede memoria dinamica direttamente al sistema operativo tramite `GetProcessHeap` e `HeapAlloc`, liberandola con `HeapFree` a richiesta conclusa.

2. **Allineamento dello Stack e Istruzioni Vettoriali:**
   Le librerie crittografiche di Windows (`WinHttp`), invocate internamente per negoziare l'handshake SSL/TLS sulla porta 443, utilizzano istruzioni hardware vettoriali (SSE/AVX) che esigono un registro `RSP` perfettamente allineato a multipli di 16 byte prima di ogni `call`. 
   Un disallineamento anche solo di 8 byte causato da una gestione approssimativa delle variabili locali provocherebbe un crash hardware immediato controllato dal sistema operativo.
3. **Parsing Nativo della Riga di Comando (Command Line Parsing):**
   Il client non si limita ad inviare messaggi statici. Interfacciandosi con `shell32.dll` tramite `GetCommandLineW` e `CommandLineToArgvW`, il programma estrae a runtime i parametri passati dall'utente nel terminale. I dati estratti in formato UTF-16 nativo di Windows vengono convertiti al volo in stringhe ASCII/UTF-8 compatibili con i server di Telegram usando l'API di transcodifica `WideCharToMultiByte`, isolando tutta la logica di gestione dello stack in routine riutilizzabili.

---

## Struttura del Codice

* `main.S`: Punto d'ingresso (`_start`). Gestisce lo stack frame, acquisisce il messaggio, alloca i buffer sull'Heap e orchestra la composizione finale dell'URL.
* `request.S`: Modulo di rete nativo. Interfaccia il programma con `winhttp.dll` per l'apertura della sessione, la connessione all'host di Telegram e l'invio della richiesta crittografata.
* `utils.S`: Routine ausiliarie. Contiene le funzioni di azzeramento della memoria e `asm_strcat`, scritta a mano per copiare i byte un registro alla volta fino al terminatore nullo.
* `debug.S`: Implementa la routine nativa `stampa_buffer` che calcola la lunghezza delle stringhe UTF-16 a runtime ed effettua il dump a schermo tramite `WriteConsoleW`. Fondamentale per mantenere la sanità mentale e debuggare i registri della CPU direttamente sul terminale.
* `config.inc`: File di configurazione privato contenente le macro per il Token del bot, il Chat ID e il file con il messaggio.

---

## Configurazione delle Credenziali

Prima di compilare, è necessario creare un file chiamato `config.inc` nella directory principale del progetto:

```nasm
; =========================================================================
; config.inc - Credenziali private del Bot Telegram
; =========================================================================

%define TG_BOT_TOKEN    "1234567890:ABCdefGhIJKlmNoPQRsTUVwxyZ_Esempio"
%define TG_CHAT_ID      "1234567890"
%define FILE_MESSAGGIO  "messaggio.md"