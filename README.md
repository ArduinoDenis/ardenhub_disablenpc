# ArDenHub DisableNPC 2.0

Risorsa FiveM open source per la gestione di ped, traffico e servizi NPC, con dashboard NUI, profili per zona e controlli amministrativi. Gratuita e distribuita sotto licenza MIT: nessuna licenza, attivazione, API proprietaria o funzionalità bloccata.

## Funzionalità

- Dashboard NUI responsive con statistiche client locali e controlli runtime.
- Ped Control e Traffic Control con moltiplicatori configurabili.
- Police Control: poliziotti NPC, dispatch, wanted level, barche e camion della nettezza.
- Cleanup manager conservativo, whitelist di modelli e pulizia manuale.
- Profili per Los Santos, Sandy Shores, Paleto Bay e zone personalizzate; sovrapposizioni risolte tramite priorità.
- Monitor FPS, frame time e conteggio dei pool ped/veicoli, aggiornato solo a dashboard aperta.
- Autorizzazione ACE con fallback facoltativo per ESX Legacy e QBCore; Standalone supportato tramite ACE.
- OneSync compatibile; nessuna dipendenza obbligatoria da ox_lib.
- Impostazioni NUI temporanee: al riavvio vengono ricaricati i valori da `shared/config.lua`.
- La vecchia `config.lua` alla radice è conservata per riferimento storico e non viene caricata dalla risorsa 2.0.

## Installazione

1. Copia la cartella `ardenhub_disablenpc` in `resources/[local]/`.
2. Aggiungi al `server.cfg`:

   ```cfg
   ensure ardenhub_disablenpc
   ```

3. Assegna l'accesso alla dashboard con ACE:

   ```cfg
   add_ace group.admin ardenhub.disablenpc allow
   add_principal identifier.license:INSERISCI_LA_TUA_LICENSE group.admin
   ```

   Sostituisci l'identificativo d'esempio con quello reale dell'amministratore, usando il formato già adottato dal server.

4. Configura `shared/config.lua` e riavvia la risorsa. La vecchia `config.lua` alla radice non è caricata.

## Configurazione

Le opzioni principali sono in `shared/config.lua`:

- `Config.settings`: stato iniziale, densità e funzionalità; densità da `0.0` a `1.0`.
- `Config.permissions.ace`: ACE richiesto, predefinito `ardenhub.disablenpc`.
- `Config.permissions.frameworkFallback`: consente, se ACE non concede l'accesso, il controllo dei gruppi ESX/QBCore.
- `Config.permissions.framework`: `auto`, `esx` o `qbcore`.
- `Config.permissions.allowedGroups`: gruppi framework autorizzati.
- `Config.cleanup`: intervallo e protezioni della pulizia; `cleanupEnabled` è disattivato per impostazione iniziale.
- `Config.zones`: preset e zone custom.

### Zone

Ogni voce di `Config.zones.definitions` usa coordinate X/Y, raggio, priorità e override parziali:

```lua
{
    name = 'Zona custom',
    center = { x = 2500.0, y = 1000.0 },
    radius = 900.0,
    priority = 30,
    settings = {
        pedDensity = 0.1,
        vehicleDensity = 0.2
    }
}
```

Le coordinate sono coordinate mondo FiveM. Quando più zone includono il giocatore, prevale la zona con `priority` maggiore; a parità di priorità, il nome alfabeticamente precedente rende la scelta deterministica. I valori omessi in `settings` ereditano il profilo globale. Per aggiungere profili personalizzati, inserisci nuove voci in `definitions`.

## Comandi ed exports

- `/disablenpc`: apre la dashboard (comando modificabile in `Config.command.name`).
- Export server `SetEnabled(boolean)`: modifica lo stato globale runtime.
- Export server `IsEnabled()`: restituisce lo stato globale.
- Export client `SetEnabled(boolean)` invia una richiesta autorizzata al server; restituisce `true` se la richiesta è stata inviata, non se è già stata accettata. `IsEnabled()` legge l'ultimo stato ambientale sincronizzato.

L'export server `SetEnabled(boolean)` è destinato a risorse server fidate; se chiamato nel contesto di un giocatore, viene applicato il controllo permessi. Le chiamate client esistenti a `SetEnabled` restano compatibili, ma l'applicazione è asincrona e richiede i permessi amministrativi configurati.

Lo stato ambientale viene sincronizzato a tutti i client; lo snapshot amministrativo e l'accesso alla dashboard sono inviati solo agli utenti autorizzati. Lo stato runtime risiede in memoria sul server e torna ai valori di `shared/config.lua` al riavvio.

Le modifiche effettuate dalla dashboard non vengono salvate su disco e si perdono al riavvio.

## Checklist test live FiveM

- [ ] Avvia la risorsa con client autorizzati e non autorizzati connessi; verifica che entrambi ricevano l'ambiente e solo gli autorizzati ricevano dashboard e stato amministrativo.
- [ ] Modifica densità e toggle dalla NUI; verifica l'applicazione su tutti i client e la sincronizzazione dei valori globali ed effettivi nella dashboard.
- [ ] Invia eventi di aggiornamento da un client non autorizzato e valori fuori range o con tipo errato da un client autorizzato; verifica rifiuto e nessuna modifica allo stato server.
- [ ] Verifica l'export client `SetEnabled` con admin e non-admin, poi l'export server da una risorsa fidata.
- [ ] Riavvia solo la risorsa client, solo la risorsa server e riconnetti un client; verifica sincronizzazione idempotente e ritorno alla configurazione globale dopo il riavvio server.
- [ ] Attraversa ingresso/uscita e sovrapposizioni di zone; verifica nome, priorità, valori effettivi e parità risolta deterministicamente (priorità maggiore, poi nome).
- [ ] Verifica assenza di zone attive e `zones.enabled = false`.
- [ ] Riavvia la risorsa dopo aver alterato police/dispatch/wanted/densità; verifica il ripristino degli stati ambientali.
- [ ] Lascia il cleanup disabilitato, poi testalo in un'area controllata con entità networked, mission entity, whitelistate e veicoli occupati.

## Permessi

ACE è il controllo principale e funziona anche in modalità Standalone. Per autorizzare il gruppo admin:

```cfg
add_ace group.admin ardenhub.disablenpc allow
```

Con `frameworkFallback = true`, se il controllo ACE fallisce vengono consultati ESX Legacy o QBCore quando avviati. I gruppi ammessi si configurano in `allowedGroups`. Per usare solo ACE, impostare `frameworkFallback = false`. Ogni richiesta di modifica runtime e cleanup viene verificata sul server.

## Cleanup e protezione entità

Il cleanup automatico è disabilitato inizialmente. Quando abilitato, agisce localmente entro il raggio configurato, protegge entità networked, ped giocatore, ped in veicolo, mission entity e modelli in whitelist. I veicoli occupati vengono esclusi. La pulizia manuale usa le medesime protezioni; la scelta prudente è mantenere `ignoreNetworked = true`.

## Framework e OneSync

La risorsa funziona senza framework. ESX Legacy e QBCore sono usati solo per il fallback dei permessi, quando configurato. La popolazione e le relative native sono gestite client-side; le modifiche amministrative sono validate server-side e sincronizzate ai client. Non è richiesta una modalità OneSync specifica.

## FAQ

**Serve ox_lib?** No. Non è una dipendenza della risorsa.

**Le impostazioni della dashboard sono permanenti?** No. Modifica `shared/config.lua` per cambiare i valori iniziali.

**La dashboard mostra statistiche server aggregate?** No. FPS, frame time e pool entità sono misurati sul client dell'admin che visualizza la dashboard.

**Posso usare solo Standalone?** Sì; configura l'accesso tramite ACE.

## Troubleshooting

- **Il comando non apre la dashboard:** controlla la regola ACE e verifica che la risorsa sia avviata.
- **Un utente ESX/QBCore non è autorizzato:** verifica `frameworkFallback`, `framework` e `allowedGroups`, oltre al nome gruppo effettivamente restituito dal framework.
- **Una zona non viene selezionata:** verifica coordinate X/Y, raggio maggiore di zero e priorità. Le zone sono circolari.
- **Cleanup non rimuove un'entità:** entità networked, mission entity, whitelistate, occupate o fuori raggio sono protette intenzionalmente.
- **I pool non si aggiornano a dashboard chiusa:** il monitor si sospende quando la dashboard è chiusa per evitare polling NUI superfluo.
- **Le densità non cambiano:** verifica che la risorsa sia avviata e che il controllo ped/traffico sia attivo; una zona può sovrascrivere i valori globali.

## Struttura

```text
client/       controlli locali, zone, cleanup e metriche
server/       permessi, comandi e stato runtime
shared/       configurazione
ui/           dashboard NUI (HTML/CSS/JavaScript)
```

## Licenza e attribuzione

Distribuito sotto licenza MIT. Conservare `LICENSE` e gli avvisi di copyright nelle copie o porzioni sostanziali del software. Copyright originale: arduinodenis (vedere l'avviso riportato nel file `LICENSE`).
