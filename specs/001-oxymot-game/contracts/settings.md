# Contract: Settings (GSettings)

**Date**: 2026-12-29
**Feature**: `001-oxymot-game`
**Implements**: FR-001, FR-007, FR-008; research R-06.

## Schema

- **Schema id**: `org.oxymot`
- **Path**: `/org/oxymot/`
- **File**: `data/org.oxymot.gschema.xml`
- **Backend**: dconf (standard GNOME); works inside Flatpak and Snap sandboxes.

## Keys

### `language`

| Property | Value |
|----------|-------|
| Type | `string` (enum) |
| Allowed values | `'fr'`, `'en'` |
| Default | Determined at **first launch** from OS locale: `fr*` → `'fr'`; `en*` → `'en'`; **anything else → `'en'`** (FR-007 English fallback) |
| Persistence | Written on change; read at every round creation |
| Mutability | **Starting page only** — never during a round (FR-008) |

Implementation note: the schema default is `'en'`; the OS-locale mapping is applied once at first launch (when no stored value exists yet) and then persisted, so subsequent launches are stable even if the OS locale changes.

### `word-length`

| Property | Value |
|----------|-------|
| Type | `int32` |
| Range | **7–10** inclusive (FR-001) |
| Default | `7` |
| Persistence | Written on change; read at every round creation |
| Mutability | **Starting page only** |

## Schema XML sketch (reference)

```xml
<schemalist>
  <schema id="org.oxymot" path="/org/oxymot/">
    <key name="language" type="s">
      <choices>
        <choice value="fr"/>
        <choice value="en"/>
      </choices>
      <default>"en"</default>
      <summary>Game language</summary>
    </key>
    <key name="word-length" type="i">
      <range min="7" max="10"/>
      <default>7</default>
      <summary>Target word length</summary>
    </key>
  </schema>
</schemalist>
```

## Validation targets

1. Fresh profile + locale `fr_FR` → first launch persists `language='fr'`.
2. Fresh profile + locale `de_DE` → first launch persists `language='en'` (FR-007 fallback).
3. `word-length` outside 7–10 is rejected by the schema range.
4. Values persist across application restarts.
5. Mid-round, no code path writes either key (FR-008) — verified by code review + integration test on the UI layer.
