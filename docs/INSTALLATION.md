# Installation und Einrichtung

## 1. Zefix-Zugang beantragen

Die Zefix REST API (`https://www.zefix.admin.ch/ZefixPublicREST`) ist kostenlos, verlangt aber
Benutzername und Passwort. Jede Organisation beantragt ihren eigenen Zugang beim Eidgenössischen
Amt für das Handelsregister (EHRA):

- **E-Mail an [zefix@bj.admin.ch](mailto:zefix@bj.admin.ch)** mit Organisation, Kontaktperson und
  kurzem Verwendungszweck (z.B. «Abgleich von Firmendaten im CRM Salesforce»).
- Beschreibung der API, Endpunkte und Bedingungen:
  [Zefix REST API im I14Y-Katalog](https://www.i14y.admin.ch/de/catalog/dataservices/6ef8f5d2-3d6a-4d84-bf60-5e65fde98a87/description).

Das EHRA schickt Benutzername und Passwort zurück. Bis dahin lässt sich alles installieren und
einrichten, nur die Suche liefert HTTP 401.

## 2. Installieren

**Als Package** (wenn eine Package-Version veröffentlicht ist): Installations-Link öffnen und
«Für Admins installieren» wählen.

**Aus dem Quellcode:**

```sh
sf org login web -a meine-org
sf project deploy start -o meine-org -d zefix-app -l RunSpecifiedTests \
  -t ZefixMapperTest -t ZefixSearchControllerTest -t ZefixCompareControllerTest \
  -t ZefixCalloutInvocableTest -t ZefixAccountUpdateInvocableTest
```

Installiert werden:

| Typ                 | Name                                                                                 |
| ------------------- | ------------------------------------------------------------------------------------ |
| External Credential | Zefix REST API (`Zefix_REST_API`, Basic Auth, Principal `BasicAuth`)                 |
| Named Credential    | Zefix REST API (`ZefixRestApi`)                                                      |
| Felder              | 22 `Zefix_*`-Felder auf Account                                                      |
| Apex                | `ZefixClient`, `ZefixMapper`, Controller, Flow-Aktionen, Tests                       |
| LWC                 | `zefixCompanySearch`, `zefixCompanyPicker`, `zefixCompareView`, `zefixI18n` (Labels) |
| Flows               | `Zefix_Create_Account`, `Zefix_Sync_Account`                                         |
| Quick Actions       | `Zefix_Create_Account` (global), `Account.Zefix_Sync`                                |
| Permission Set      | Zefix User (`Zefix_User`)                                                            |
| Custom Labels       | Alle Texte der Oberfläche (Kategorie «Zefix»)                                        |
| Übersetzungen       | DE, FR, IT für Custom Labels, Felder, Auswahllisten und Quick Actions                |

## 3. Sprachen aktivieren

Grundsprache ist Englisch. Für Deutsch, Französisch oder Italienisch:

1. Setup → **Translation Language Settings** → Translation Workbench aktivieren, falls noch nicht aktiv.
2. Die gewünschten Sprachen hinzufügen und auf _Active_ setzen.

Die Übersetzungen sind im Package bzw. im Quellcode enthalten. Jeder User sieht die Oberfläche in
seiner eigenen Sprache (persönliche Einstellungen → Language).

## 4. Zugangsdaten hinterlegen

1. Setup → **Named Credentials** → Register **External Credentials** → _Zefix REST API_.
2. Unter **Principals** beim Principal `BasicAuth` → _Bearbeiten_.
3. Unter **Authentication Parameters** Benutzername und Passwort des Zefix-Zugangs eintragen, speichern.

Die Zugangsdaten bleiben in der Org. Sie sind weder im Package noch im Repository enthalten.

## 5. Berechtigungen

Permission Set **Zefix User** allen Usern zuweisen, die Zefix verwenden. Es gibt Zugriff auf
die Felder, die Apex-Klassen, die Flows und den Principal der External Credential.

Die User brauchen zusätzlich Lese-/Schreibrechte auf Account (Name, Rechnungsadresse) über ihr
Profil oder ein anderes Permission Set. Felder ohne Schreibrecht werden beim Speichern übersprungen
und im Flow gemeldet.

## 6. Quick Actions platzieren

- **Zefix abgleichen** (`Account.Zefix_Sync`, englisch _Zefix Sync_): Setup → Object Manager →
  Account → Page Layouts (bzw. Lightning Record Page → Highlights Panel) → Action hinzufügen.
- **Zefix: Account erstellen** (`Zefix_Create_Account`, englisch _Zefix: Create Account_): Setup →
  Publisher Layouts → Global Layout → Action hinzufügen. Alternativ auf die Account-List-View oder in eine App
  einbinden.

Wer die Zefix-Felder auf dem Account sehen will, fügt sie dem Layout hinzu, z.B. in einem eigenen
Abschnitt «Handelsregister».

## 7. Testen

1. Quick Action _Zefix: Account erstellen_ öffnen, nach einer bekannten Firma suchen, Treffer wählen,
   _Weiter_. Der Account wird angelegt.
2. Auf einem bestehenden Account _Zefix abgleichen_ starten und die Vorschläge prüfen.

## Fehlerbehebung

| Meldung                                                | Ursache                                                                                  |
| ------------------------------------------------------ | ---------------------------------------------------------------------------------------- |
| HTTP 401                                               | Zugangsdaten fehlen oder sind falsch (Schritt 4), oder dem User fehlt das Permission Set |
| Oberfläche auf Englisch statt in der Sprache des Users | Sprache in der Translation Workbench nicht aktiv (Schritt 3)                             |
| «We couldn't access the credential(s)…»                | User hat keinen Zugriff auf den Principal: Permission Set zuweisen                       |
| Account kann nicht angelegt werden                     | Pflichtfelder, Validation Rules oder Duplicate Rules der Org                             |
| «There's a problem with this country…»                 | Land «Schweiz» (CH) ist in den Country Picklists nicht aktiv                             |

## Eigener Named-Credential-Name

Alle Flow-Aktionen und die Komponente _Zefix Company Search_ haben einen optionalen Parameter
_Named Credential_. Leer bedeutet `ZefixRestApi`.
