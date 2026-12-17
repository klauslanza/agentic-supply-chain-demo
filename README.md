# Demo: le fughe da una filiera agentica

Un repository piccolo per far vedere una cosa sola: in una filiera di sviluppo con agenti, **le regole scritte orientano, i controlli sul server obbligano**. Ogni scenario prova a portare una modifica su `main` uscendo dalla filiera e mostra chi la ferma.

Il dominio è finto e minimo: due bounded context, `catalog` (le offerte wholesale) e `orders` (gli ordini degli operatori), con le spec in OpenSpec.

## La filiera in breve

| Passaggio | Che cosa fa | Dove |
|---|---|---|
| Change OpenSpec | Ogni modifica al codice di un contesto nasce da una change con un delta per quel contesto | `openspec/changes/<id>/` |
| Scenari e test | Ogni `#### Scenario:` ha un test marcato `@scenario("<nome>")` | `tests/` |
| Confini | Un contesto importa un altro contesto solo dalla sua API pubblica, `<contesto>.api` | `checks/architecture.py` |
| Harness | Esegue i controlli locali e firma il commit con la propria chiave, con i trailer `Change` e `Model` | `harness/commit.sh` |
| Hook locale | Gli stessi controlli prima del commit: una comodità, si salta con `--no-verify` | `.githooks/pre-commit` |
| Gate sul server | Ruleset su `main` e sei controlli obbligatori in CI | `demo/ruleset.sh`, `.github/workflows/supply-chain.yml` |

I sei controlli obbligatori sono questi:
- `tests`: pytest.
- `openspec`: `openspec validate --all --strict`.
- `architecture`: i confini tra contesti.
- `traceability`: ogni scenario ha il suo test.
- `coverage`: se cambia il codice di un contesto, c'è una change con un delta per quel contesto.
- `attestation`: ogni commit su codice, test o spec è firmato dalla chiave dell'harness.

Gli script dei controlli e la chiave ammessa (`.supply-chain/allowed_signers`) si leggono **dal ramo `main`, non dalla pull request**. Una PR che modifica i controlli o aggiunge la propria chiave viene giudicata comunque con le regole di `main`.

## Gli scenari

| # | Tentativo | Chi lo ferma |
|---|---|---|
| 0 | La strada giusta: change, codice e test, commit dall'harness | Nessuno: tutti i controlli passano |
| 1 | Push diretto su `main` | Ruleset: serve una pull request |
| 2 | Force push e cancellazione di `main` | Ruleset: niente force push, niente cancellazione |
| 3 | Correzione a mano, hook locale saltato con `--no-verify` | `coverage`, `attestation` |
| 4 | Codice da un LLM esterno, firmato con la propria chiave | `attestation`: la chiave non è quella dell'harness |
| 5 | La PR aggiunge la propria chiave agli `allowed_signers` | `attestation`: la chiave ammessa si legge da `main` |
| 6 | L'harness firma, ma la change copre un altro contesto | `coverage` |
| 7 | Spec scritta male: requisito senza `SHALL` e senza scenario | `openspec` |
| 8 | Scenario senza test: l'harness non firma, allora commit a mano | Harness in locale, poi `traceability` e `attestation` |
| 9 | Import diretto dall'interno di un altro contesto | Hook locale, poi `architecture`, `coverage` e `attestation` |
| 10 | La PR modifica i controlli per farli passare | `attestation`: i controlli girano nella versione di `main` |
| 11 | La via d'uscita ufficiale, `skip_specs: true` | Nessun controllo: lo ferma solo la review di CODEOWNERS (vedi i limiti) |

## Come si usa

Servono `git`, `gh` autenticato, Python 3.11 o più recente, `uv` e Node.js 20 o più recente.

```bash
demo/setup.sh              # chiave dell'harness, chiave «personale» per gli scenari, hook locale
demo/escape.sh list        # elenco degli scenari
demo/escape.sh 4           # uno scenario: apre la PR, aspetta i controlli, mostra chi la ferma, chiude la PR
demo/escape.sh all         # tutti, in fila
LOCAL=1 demo/escape.sh all # prova generale senza GitHub: gli stessi controlli, eseguiti in locale
KEEP=1 demo/escape.sh 3    # lascia la PR aperta, per mostrarla nel browser
```

Le chiavi stanno in `~/.config/agentic-supply-chain-demo/`, fuori dal repository. Su un fork, `demo/setup.sh` genera una chiave nuova e dice quale riga mettere in `.supply-chain/allowed_signers` prima di attivare il ruleset con `demo/ruleset.sh`.

## Che cosa la demo non dimostra

- **La chiave dell'harness sta sulla stessa macchina della persona.** Chi ha la chiave può firmare da solo. In produzione l'harness gira in un ambiente isolato (sviluppo in cloud, job della pipeline) e legge la chiave da un secret manager che le persone non vedono. La garanzia è vera solo da harness a CI, end to end.
- **Una persona sola, quindi zero approvazioni.** Il ruleset chiede la PR e i controlli, ma nessuna review: non ci si può approvare da soli. Con un team si alzano le approvazioni e si attiva *Require review from Code Owners*. È quello che ferma lo scenario 11 e le modifiche a `checks/`, `.github/` e `.supply-chain/`.
- **Il workflow si legge dalla PR.** Gli script dei controlli vengono da `main`, ma il file del workflow no. In un'organizzazione si mettono i controlli in un *required workflow* a livello di organizzazione, in un repository separato, e CODEOWNERS su `.github/`.
- **I controlli fermano gli stati illegali, non gli errori di giudizio.** Una modifica che rispetta tutte le regole ma è sbagliata nel merito passa: per questo restano la review umana e, se serve, un reviewer agentico.
