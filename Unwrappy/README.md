# Unwrappy

Entscheidet per Los, wer als Nächstes ein Geschenk auspackt. Jedes Geschenk ist ein Los: Wer mehr hat, ist wahrscheinlicher dran. Für iPhone ab iOS 26, auf Englisch und Deutsch.

| Ordner | Inhalt |
| --- | --- |
| `Sources/Unwrappy` | Oberfläche |
| `Packages/GiftCore` | Personen, Zähler und Ziehung, ohne Apple-SDK testbar |
| `Support/en.lproj`, `Support/de.lproj` | Texte; eine weitere Sprache ist ein weiterer Ordner plus Eintrag in `Info.plist` und `xtool.yml` |
| `Support/AppIcon.icon` | App-Icon für Icon Composer (Liquid Glass) |
| `ShotTests` | spielt die App im Simulator durch und macht Bilder |

## Bauen

**Auf dem Mac (GitHub Actions):** Ein Push auf `swift-rewrite` startet `.github/workflows/ios.yml` auf dem eigenen Runner mit dem Label `weihnachten`. Die unsignierte IPA liegt danach als Artefakt `Unwrappy-ipa` am Lauf.

**Unter Windows (xtool in WSL):** Hier bleibt das Icon flach, weil xtool `.icon`-Dateien nicht übersetzt.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -Action ipa
```

`-Action dev` startet die App auf dem angeschlossenen iPhone, `-Action test` prüft die Ziehungslogik.

## TestFlight

`.github/workflows/testflight.yml` braucht die Secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64` und `APPLE_TEAM_ID`. Ein Tag `tf/probe-1` signiert nur, ein Tag `tf/1.0.0-1` lädt Version 1.0.0 hoch. Die Build-Nummer zählt GitHub selbst hoch.

## Icon ändern

`Support/render-icon.py` erzeugt die Ebenen in `AppIcon.icon` und die flache `AppIcon.png` aus derselben Geometrie. Wer das Icon in Icon Composer weiterbearbeitet, sollte das Skript danach nicht mehr ausführen, sonst überschreibt es die Änderungen.
