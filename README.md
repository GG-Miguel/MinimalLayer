# MinimalLayer

Launcher minimalista para iOS 17+, escrito en Linux y compilado en GitHub Actions (macOS).

## Qué incluye

| Parte | Dónde |
|---|---|
| Widget de texto (mediano/grande, fondo negro OLED, apps configurables) | `Sources/Widget/` |
| Barra «Type to Act» con parser de comandos | `Sources/App/HubView.swift`, `CommandParser.swift` |
| Hub: eventos de hoy, recordatorios pendientes, notas, favoritas | `HubView.swift`, `Services.swift` |
| Pausa consciente con cuenta atrás | `PauseView.swift` + intents de Atajos |
| Siri / Spotlight / Botón de Acción (`AppIntents`) | `Sources/App/Intents.swift` |
| Guías de escala de grises, modo concentración y widget | `SettingsView.swift` (pantalla «config») |

## Comandos

```
texto          filtra apps · ⏎ abre la primera
- texto        nueva tarea en Recordatorios
! texto        nota rápida local   (solo «!» lista tus notas)
@Ana: hola     iMessage / SMS
wa Ana: hola   WhatsApp
tel Ana        llamar
? texto        buscar en la web (DuckDuckGo)
```

## Flujo desde Linux

```bash
git add . && git commit -m "v1.1" && git push
```

GitHub > Actions > descarga `MinimalLayer-IPA` > instala el `.ipa` con SideStore o Sideloadly.
El `.ipa` lleva dentro la extensión del widget: con Apple ID gratuito ocupa 2 App IDs (límite: 10 por semana) y la firma dura 7 días.

## Limitaciones de iOS (no evitables sin cuenta de pago o sin jailbreak)

- **Screen Time API** (`FamilyControls`, `ManagedSettings`, `DeviceActivity`): necesita el Apple Developer Program de pago y el permiso `family-controls`. Además, el escudo (`ShieldConfiguration`) solo admite icono, textos y dos botones: no puede mostrar una cuenta atrás. Por eso la pausa se hace con automatizaciones de Atajos.
- **Notificaciones de otras apps**: ninguna app de terceros puede leerlas, así que el hub solo muestra calendario, recordatorios y notas propias.
- **Escala de grises**: no se puede activar por código; ver «config > Escala de grises».
- **Abrir apps**: solo las que tienen URL scheme conocido (`Sources/Shared/AppCatalog.swift`). Añade más ahí.
- **Fondo «transparente»**: un widget no puede leer el fondo de pantalla; usa un fondo negro para que se funda.

## Personalizar

- Bundle ID: cambia `com.tuusuario` en `project.yml` y `Config/App-Info.plist`.
- Apps: añade entradas a `AppCatalog.all` (`id`, nombre, scheme).
