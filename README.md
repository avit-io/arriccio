# Arriccio

Un sistema [Guix](https://guix.gnu.org) fatto a pezzi componibili. Per ora c'è una macchina, quella
di lavoro: Guix System dentro WSL2.

L'arriccio è lo strato di calce grezza che si stende sui mattoni, prima dell'intonaco: è la base,
e il colore si mette sopra. Qui la base è il sistema, e sopra ci va
[intonaco](https://github.com/avit-io/intonaco).

## Partire da zero

Serve una macchina con NixOS: per lavoro la più comoda è NixOS-WSL sullo stesso Windows, perché
l'immagine finisce subito in `C:`. Da lì Guix costruisce l'immagine WSL di arriccio, e Windows la
importa come una distribuzione qualunque.

### 1. Guix su NixOS

Nella configurazione di NixOS:

```nix
services.guix.enable = true;
```

poi `sudo nixos-rebuild switch` e una shell nuova: `guix --version` deve rispondere.

### 2. I certificati, se si è dietro Netskope

Netskope firma ogni connessione HTTPS con l'autorità dell'azienda. Guix la deve conoscere sia
mentre costruisce, sia dentro l'immagine.

- **Su NixOS** basta che sia già fra le autorità del sistema (`security.pki.certificateFiles`):
  Guix legge `/etc/ssl/certs`.
- **Nell'immagine** la mette il pezzo `corporate-ca`: ogni `.pem` in `local/ca/` diventa
  un'autorità di arriccio. `local/` non va nel repository.

Il certificato di Netskope sta di solito dal lato Windows, in
`C:\ProgramData\Netskope\STAgent\data\nscacert.pem`:

```sh
mkdir -p local/ca
cp /mnt/c/ProgramData/Netskope/STAgent/data/nscacert.pem local/ca/netskope.pem
```

### 3. Il lock e l'immagine

```sh
git clone https://github.com/avit-io/arriccio && cd arriccio
make lock     # solo la prima volta: fissa Guix a un commit; poi git add channels-lock.scm
make image    # _build/arriccio-wsl2.tar.gz
```

`channels.scm` dice da dove viene Guix, `channels-lock.scm` a quale commit: sono il `flake.nix` e
il `flake.lock` di arriccio. Ogni target del `Makefile` passa da `guix time-machine` alla revisione
del lock, non dal Guix installato. La prima volta Guix costruisce sé stesso a quella revisione, e ci
vuole un po'.

### 4. Importarla in Windows

Da NixOS-WSL l'immagine si copia in Windows:

```sh
cp _build/arriccio-wsl2.tar.gz /mnt/c/Users/<utente-windows>/Downloads/
```

Poi, in PowerShell:

```powershell
wsl --import arriccio $env:USERPROFILE\wsl\arriccio $env:USERPROFILE\Downloads\arriccio-wsl2.tar.gz
wsl -d arriccio
```

Al primo avvio arriccio fa partire shepherd, aspetta che risponda e apre una shell come utente
`avit`. L'utente si sceglie in `modules/arriccio/machines/work.scm`.

### 5. Da dentro, ogni volta che cambia qualcosa

Arriccio si riconfigura da un suo clone. `local/ca` va ricopiato, perché non è nel repository:

```sh
git clone https://github.com/avit-io/arriccio ~/arriccio && cd ~/arriccio
mkdir -p local/ca && cp /mnt/c/ProgramData/Netskope/STAgent/data/nscacert.pem local/ca/netskope.pem
make reconfigure
```

## L'immagine già pronta

A ogni push su `main` la CI costruisce l'immagine alla revisione del lock e la pubblica come
release: si scarica da
<https://github.com/avit-io/arriccio/releases/latest/download/arriccio-wsl2.tar.gz>, con accanto la
sua `sha256`, e si importa come al passo 4.

È un'immagine senza certificati aziendali: va bene fuori da Netskope, o dove l'IT esclude
dall'ispezione i domini di Guix (`codeberg.org`, `ci.guix.gnu.org`, `bordeaux.guix.gnu.org`). Dietro
Netskope, senza quelle eccezioni, l'immagine si costruisce da sé con il passo 3, con `local/ca` al suo
posto.

## Com'è fatto

```text
.guix-channel          arriccio è un channel; i moduli stanno in modules/
channels.scm           da dove viene Guix
channels-lock.scm      a quale commit (make lock)
modules/arriccio/
  piece.scm            il record <piece>
  pieces/              base, corporate-ca, …
  machines/work.scm    la macchina di lavoro: wsl-os di Guix, più i nostri pezzi
local/ca/              certificati della rete locale, fuori dal repository
```

Un **pezzo** (`piece`) è ciò che una questione aggiunge a una macchina: servizi di sistema, servizi
di Guix Home, pacchetti. Una macchina è una lista di pezzi stesa su un sistema di base. I pezzi sono
valori, e si compongono con lo Scheme di tutti i giorni: una procedura che prende argomenti e
restituisce un pezzo, come `(corporate-ca)`, è un pezzo parametrico.

In WSL il kernel, i driver e la rete li dà Windows: la macchina non dichiara né bootloader, né
kernel, né firmware. Lo fa `wsl-os` di Guix, che porta anche il programma che avvia shepherd quando
WSL apre la distribuzione.

```
make check        # valuta la macchina e ne calcola la derivazione, senza costruirla
make image        # l'immagine WSL2
make reconfigure  # dentro arriccio: applica questo clone
make lock         # aggiorna Guix all'ultimo commit
```
