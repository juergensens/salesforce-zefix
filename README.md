# Zefix for Salesforce

Handelsregister-Daten aus [Zefix](https://www.zefix.admin.ch) direkt in Salesforce-Accounts übernehmen.
Firmen suchen, als Account anlegen oder bestehende Accounts mit dem Handelsregister abgleichen,
mit Screen Flows, Lightning Web Components und Apex.

Die Komponente ist auf Deutsch, Französisch, Italienisch und Englisch verfügbar. Die Fachbegriffe
entsprechen denen von [zefix.ch](https://www.zefix.ch).

## Funktionen

**Zefix: Account erstellen** (globale Quick Action `Zefix_Create_Account`)

1. Firma suchen: nach Name (mind. 3 Zeichen, `*` als Platzhalter) oder direkt nach UID (`CHE-xxx.xxx.xxx`), optional nur aktive Firmen.
2. Treffer als Tabelle mit Rechtsform, Sitz, Status, UID und Link auf zefix.ch. Die gewählte Firma wird sofort vollständig geladen.
3. Neuer Account mit Name, Rechnungsadresse und allen Zefix-Feldern.

**Zefix abgleichen** (Quick Action `Account.Zefix_Sync`)

1. Die Suche ist mit der UID (`Zefix_UID__c`) vorbelegt. Ist sie gültig, wird der Eintrag direkt geladen, sonst wird nach dem Account-Namen gesucht.
2. Vergleich Account ↔ Handelsregister. Name und Rechnungsadresse werden nur übernommen, wenn sie angekreuzt sind (bei leeren Feldern ist das Häkchen vorgesetzt, bei Konflikten nicht). Warnung bei gelöschten Firmen oder Firmen in Auflösung.
3. Die Zefix-Felder werden immer aktualisiert, inkl. Zeitpunkt des Abgleichs.

**Bausteine für eigene Flows** (Kategorie «Zefix» im Flow Builder)

| Typ               | Name                    | Zweck                                                          |
| ----------------- | ----------------------- | -------------------------------------------------------------- |
| Aktion            | Zefix: Search Companies | Suche nach Name, liefert Treffer als JSON                      |
| Aktion            | Zefix: Get Company      | Registereintrag per EHRAID oder UID                            |
| Aktion            | Zefix: Update Account   | Schreibt die Zefix-Daten auf einen Account oder legt ihn an    |
| Screen-Komponente | Zefix Company Search    | Suchfeld mit Trefferliste, gibt Auswahl und Detail-JSON zurück |
| Screen-Komponente | Zefix Company Picker    | Tabelle für ein vorhandenes Suchergebnis                       |
| Screen-Komponente | Zefix Compare           | Vergleichsansicht Account ↔ Zefix                              |

## Datenmodell

Alle Felder liegen auf **Account** und werden ausschliesslich von Zefix befüllt. API-Namen und
Grund-Labels sind englisch, die Labels sind auf Deutsch, Französisch und Italienisch übersetzt.

| Feld                        | Label (EN / DE)                                             | Typ                                                     |
| --------------------------- | ----------------------------------------------------------- | ------------------------------------------------------- |
| `Zefix_UID__c`              | Zefix UID                                                   | Text (`CHE-xxx.xxx.xxx`)                                |
| `Zefix_EHRAID__c`           | Zefix FCRO-ID / Zefix EHRA-ID                               | Zahl                                                    |
| `Zefix_Name__c`             | Zefix Business Name / Zefix Firmenname                      | Text                                                    |
| `Zefix_FormerNames__c`      | Zefix Former Business Names / Zefix Frühere Firmennamen     | Text                                                    |
| `Zefix_LegalForm__c`        | Zefix Legal Form / Zefix Rechtsform                         | Auswahlliste (18 Rechtsformen gemäss Zefix)             |
| `Zefix_LegalFormCode__c`    | Zefix Legal Form Code / Zefix Rechtsform-Code               | Text (`legalForm.uid`, z.B. `0106`)                     |
| `Zefix_Status__c`           | Zefix Register Status / Zefix HR-Status                     | Auswahlliste (`ACTIVE`, `BEING_CANCELLED`, `CANCELLED`) |
| `Zefix_DeletionDate__c`     | Zefix Deletion Date / Zefix Löschdatum                      | Datum                                                   |
| `Zefix_Canton__c`           | Zefix Canton / Zefix Kanton                                 | Auswahlliste (Kürzel, Label = Kantonsname)              |
| `Zefix_LegalSeat__c`        | Zefix Seat / Zefix Sitz                                     | Text                                                    |
| `Zefix_Street__c`           | Zefix Street / Zefix Strasse                                | Text                                                    |
| `Zefix_PostalCode__c`       | Zefix ZIP Code / Zefix PLZ                                  | Text                                                    |
| `Zefix_City__c`             | Zefix Town / Zefix Ort                                      | Text                                                    |
| `Zefix_Capital__c`          | Zefix Capital / Zefix Kapital                               | Zahl                                                    |
| `Zefix_CapitalCurrency__c`  | Zefix Capital Currency / Zefix Kapitalwährung               | Text                                                    |
| `Zefix_Auditors__c`         | Zefix Auditors / Zefix Revisionsstelle                      | Text                                                    |
| `Zefix_Purpose__c`          | Zefix Purpose / Zefix Zweck                                 | Langer Text                                             |
| `Zefix_SogcPublications__c` | Zefix SOGC Publications / Zefix SHAB-Publikationen          | Langer Text (die letzten 3)                             |
| `Zefix_LastSogcDate__c`     | Zefix Last SOGC Publication / Zefix Letzte SHAB-Publikation | Datum                                                   |
| `Zefix_ExcerptUrl__c`       | Zefix Cantonal Excerpt / Zefix Kantonaler Auszug            | URL                                                     |
| `Zefix_Link__c`             | Zefix Link                                                  | Formel-Link auf zefix.ch, in der Sprache des Users      |
| `Zefix_LastSync__c`         | Zefix Last Sync / Zefix Abgleich am                         | Datum/Zeit                                              |

Die Werte der Auswahllisten sind sprachneutrale Schlüssel (z.B. `CORPORATION`, `LU`, `ACTIVE`).
Die Rechtsform wird über die Zefix-ID zugeordnet. Führt Zefix eine neue Rechtsform ein, bleibt das
Feld leer; ihr Code steht trotzdem in `Zefix_LegalFormCode__c`.

**SHAB-Publikationen** (`Zefix_SogcPublications__c`): die letzten 3 Meldungen aus dem Schweizerischen
Handelsamtsblatt, die neueste zuerst, je mit Publikationsdatum davor und durch eine Leerzeile getrennt:

```
01.07.2026: Bekon-Koralle AG, in Dagmersellen, CHE-… Eingetragene Personen neu: …
```

Übernommen wird der Meldungstext, wie Zefix ihn liefert (Firma, Sitz, UID, Mutationen wie Personen,
Zeichnungsberechtigungen, Kapital, Sitzverlegung). Zefix liefert ihn als HTML. Tags werden entfernt,
HTML-Zeichen wie `&apos;` (Tausender-Apostroph in `CHF 1'000.00`), `&amp;` oder `&nbsp;` umgewandelt und
mehrfache Leerzeichen zusammengefasst. Ältere Meldungen und die Publikationsnummer (`sogcId`) werden nicht
übernommen. Das Datum der neuesten Publikation steht zusätzlich in `Zefix_LastSogcDate__c`. Der
Zweck (`Zefix_Purpose__c`) wird gleich bereinigt.

Bei der Übernahme der Adresse wird die Rechnungsadresse gesetzt (Strasse, PLZ, Ort, Land = CH).
Mit aktivierten _State and Country/Territory Picklists_ wird `BillingCountryCode` gesetzt, sonst `BillingCountry`.

## Sprachen

| Was                                                           | Wo                                                       |
| ------------------------------------------------------------- | -------------------------------------------------------- |
| Texte in Komponenten, Flows und Apex-Meldungen                | Custom Labels (Kategorie «Zefix»), Grundsprache Englisch |
| Übersetzungen der Custom Labels und der globalen Quick Action | `translations/de`, `fr`, `it`                            |
| Feld-Labels, Hilfetexte, Auswahllisten, Account-Quick-Action  | `objectTranslations/Account-de`, `-fr`, `-it`            |

Die Begriffe (Rechtsformen, Status, Kantone, Sitz, Zweck, Revisionsstelle, SHAB/FOSC/FUSC/SOGC,
UID/IDE/IDI) stammen aus den offiziellen Übersetzungen von zefix.ch. Damit sie greifen, muss in der
Org die Translation Workbench aktiv und die Sprache hinzugefügt sein (Setup → Translation Language
Settings). Ohne aktive Übersetzung sehen die User Englisch.

## Voraussetzungen

- Salesforce mit Lightning Experience (Enterprise, Unlimited, Performance oder Developer Edition).
- Zugangsdaten für die **Zefix REST API**. Die API ist kostenlos, verlangt aber Benutzername und Passwort.
  Den Zugang beantragt jede Organisation selbst per E-Mail an **[zefix@bj.admin.ch](mailto:zefix@bj.admin.ch)**
  (Eidgenössisches Amt für das Handelsregister, EHRA). Beschreibung der API:
  [Zefix REST API auf I14Y](https://www.i14y.admin.ch/de/catalog/dataservices/6ef8f5d2-3d6a-4d84-bf60-5e65fde98a87/description).
  Details siehe [Installation, Schritt 1](docs/INSTALLATION.md#1-zefix-zugang-beantragen).

## Installation

Siehe [docs/INSTALLATION.md](docs/INSTALLATION.md). Kurzfassung:

```sh
sf project deploy start -o <org-alias> -d zefix-app -l RunSpecifiedTests \
  -t ZefixMapperTest -t ZefixSearchControllerTest -t ZefixCompareControllerTest \
  -t ZefixCalloutInvocableTest -t ZefixAccountUpdateInvocableTest
```

Danach Zefix-Zugangsdaten in der External Credential _Zefix REST API_ hinterlegen, Permission Set
_Zefix User_ zuweisen, Sprachen aktivieren und die Quick Actions auf die Layouts ziehen.

## Entwicklung

```sh
npm install
npm run test:unit       # Jest-Tests der LWCs
npm run lint
sf org create scratch -f config/project-scratch-def.json -a zefix-scratch
sf project deploy start -o zefix-scratch
```

Die Scratch-Org-Definition aktiviert State and Country Picklists, damit dieser Fall mitgetestet wird.

### Unlocked Package bauen

```sh
sf package create --name "Zefix for Salesforce" --package-type Unlocked --path zefix-app --no-namespace -v <devhub>
sf package version create --package "Zefix for Salesforce" --installation-key-bypass --code-coverage --wait 30 -v <devhub>
sf package version promote --package "Zefix for Salesforce@1.0.0-1" -v <devhub>
```

`sf package create` trägt die Package-Id in `sfdx-project.json` ein. Diese Änderung committen.

## Bekannte Grenzen

- Zefix-Suche findet den Anfang des Firmennamens. Für Teilbegriffe `*` verwenden.

## Lizenz

[MIT](LICENSE) © 2026 Steudler Consulting. Die Lizenz gilt für den Code in diesem Repository. Die
Firmendaten stammen aus Zefix. Für die Zefix REST API gelten die Nutzungsbedingungen des Eidgenössischen
Amts für das Handelsregister (EHRA).
