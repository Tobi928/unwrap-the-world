# Unwrap the World

Ein Paket an „die Erde“, eingewickelt in unendlich viel Luftpolsterfolie. 3D-Incremental in der Ego-Perspektive, gebaut mit **Godot 4.7**.

## Projekt öffnen

1. Repository mit GitHub Desktop klonen (*File → Clone repository*).
2. Godot 4.7 starten, im Projekt-Manager auf **Importieren** klicken und die Datei `project.godot` in diesem Ordner wählen.
3. Mit **F5** (oder dem Play-Knopf oben rechts) starten.

## Steuerung

| Taste | Aktion |
| --- | --- |
| W A S D | laufen |
| Maus | umschauen |
| Leertaste | springen |
| Linksklick | Blase platzen lassen, Karton öffnen |
| E | Werkbank benutzen, Folie abreißen, Müll wegwerfen |
| Rechtsklick | Gadget (Plopp-Hammer) |
| Esc | Maus freigeben |

## Entwickler-Tasten

Funktionieren nur beim Starten aus dem Godot-Editor, nicht in der fertigen Version.

| Taste | Aktion |
| --- | --- |
| T | ganze Bahn auf dem Tisch platzen lassen |
| G | Kapitelziel sofort erreichen (die nächste Bahn bringt den Umzugsbescheid) |

## Ordner

| Ordner | Inhalt |
| --- | --- |
| `scenes/player` | Ego-Spieler, Kamera |
| `scenes/wrap` | Blase, Folie |
| `scenes/chapters` | ein Ort pro Kapitel |
| `scenes/ui` | Anzeigen, Fadenkreuz, Werkbank |
| `scripts/game` | Spielstand, Plopps, Upgrades |
| `data` | Upgrades, Blasentypen, Notizen zum Bearbeiten ohne Code |
| `assets` | Modelle, Texturen, Sounds |

## Stand

- [x] Schritt 1: Projekt und Steuerung
- [x] Schritt 2: Eine Blase platzt
- [x] Schritt 3: Die Folie
- [x] Schritt 4: Plopps und Werkbank (endlose Folienbahn aus dem Karton, Abreißen, Mülleimer, größerer Tisch)
- [x] Schritt 5: Blasentypen, Maschinen und Gadgets
- [x] Schritt 6: Notizen und Sammelmappe
- [x] Schritt 7: Kapitel 2, das Lager (30.000 Plopps → Umzugsbescheid, Karton durch Tür B tragen, Stampfstiefel)
- [ ] Schritt 8: Speichern, Feinschliff, Testversion
