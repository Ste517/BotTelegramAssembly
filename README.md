# AsmTelegramBot (x64)

Un client HTTPS nativo per Windows scritto interamente in Assembly x86-64 (NASM). Il programma acquisisce un messaggio di testo dall'input utente in console, ne esegue l'URL-encoding tramite le API di sistema e lo recapita a una chat di Telegram sfruttando le API dei server Bot su protocollo sicuro HTTPS.

Questo progetto nasce puramente come meme tecnologico e come esercizio di stile: l'obiettivo è dimostrare quanto sia assurdamente complesso e inutilmente strutturato inviare un semplice messaggio su Telegram scendendo al livello della CPU, senza dipendere da Python, Node.js o dalla stessa libreria di runtime del C (msvcrt.lib).

---

## Architettura e Soluzioni Tecniche

Nonostante la natura ironica del progetto, il codice implementa pattern a basso livello decisamente rigorosi per interfacciarsi correttamente con il kernel di Windows:

1. **URL-Encoding a due passaggi (Two-Pass):**
   Per gestire gli spazi e i caratteri speciali dell'input utente senza rischiare buffer overflow, interrogo l'API nativa `UrlEscapeW` (`shlwapi.dll`) due volte. La prima chiamata viene eseguita passando un puntatore nullo come destinazione; l'API fallisce ma restituisce la dimensione esatta in caratteri necessaria per l'escape. La seconda chiamata esegue la codifica reale.

2. **Gestione dinamica dell'Heap:**
   Una volta ottenuta la dimensione della stringa codificata, il programma richiede memoria dinamica direttamente al sistema operativo tramite `GetProcessHeap` e `HeapAlloc`, liberandola con `HeapFree` a richiesta conclusa.

3. **Allineamento dello Stack e Istruzioni Vettoriali:**
   Le librerie crittografiche di Windows (`WinHttp`), invocate internamente per negoziare l'handshake SSL/TLS sulla porta 443, utilizzano istruzioni hardware vettoriali (SSE/AVX) che esigono un registro `RSP` perfettamente allineato a multipli di 16 byte prima di ogni `call`. 
   Un disallineamento anche solo di 8 byte causato da una gestione approssimativa delle variabili locali provocherebbe un crash hardware immediato controllato dal sistema operativo.

---

## Struttura del Codice

* `main.asm`: Punto d'ingresso (`_start`). Gestisce lo stack frame, acquisisce l'input tramite `ReadConsoleW`, alloca i buffer sull'Heap e orchestra la composizione finale dell'URL.
* `request.asm`: Modulo di rete nativo. Interfaccia il programma con `winhttp.dll` per l'apertura della sessione, la connessione all'host di Telegram e l'invio della richiesta crittografata.
* `utils.asm`: Routine ausiliarie. Contiene le funzioni di azzeramento della memoria e `asm_strcat`, scritta a mano per copiare i byte un registro alla volta fino al terminatore nullo.
* `config.inc`: File di configurazione privato contenente le macro per il Token del bot e il Chat ID.

---

## Configurazione delle Credenziali

Prima di compilare, è necessario creare un file chiamato `config.inc` nella directory principale del progetto:

```nasm
; =========================================================================
; config.inc - Credenziali private del Bot Telegram
; =========================================================================

%define TG_BOT_TOKEN "1234567890:ABCdefGhIJKlmNoPQRsTUVwxyZ_Esempio"
%define TG_CHAT_ID   "1234567890"