# Security summary template

Deliver one of these after every new networked system. Copy the **template**, fill it in for the
system you built, and delete the placeholder lines.

The filled-in section below is **only an illustration**. It describes `shopService.luau` from this
skill's examples. It is not a real system, and its checks are not requirements for other features.

---

## Template

### Security summary: `<system name>`

**Remotes involved:** `<remote>` (`client → server` | `server → client`), …

**Server validates**
- `<remote>(<args>)`: shape via `remotes.assert`, then `<existence / ownership / state / range / cost>`
- Rate: `<cooldown or limit, or "none — see scope cuts">`

**Exploiter could try → why it fails**
| Attempt | Outcome |
|---|---|
| `<wrong types / out-of-range / missing args>` | `<which check rejects it>` |
| `<spam the remote>` | `<rate limit, or why spam is harmless>` |
| `<act in the wrong state / on something they don't own>` | `<state/ownership check>` |
| `<send an outcome instead of intent>` | `<no such remote; the server decides>` |

**Scope cuts (intentionally simple)**
- `<what was left out and why>`

---

## Example (illustration only: the shop example)

### Security summary: Shop

**Remotes involved:** `buyItem` (client → server)

**Server validates**
- `buyItem(itemId)`: a string of 1–32 bytes via `remotes.assert`; the item must exist in the server-only `CATALOG`; player data must be loaded; `coins >= price`
- Rate: 0.25 s per-player cooldown

**Exploiter could try → why it fails**
| Attempt | Outcome |
|---|---|
| Send a number, table or huge string as `itemId` | Rejected by `remotes.assert` |
| Send an unknown id | Not in `CATALOG`, so it's ignored |
| Send their own price | Impossible: the price is never sent; the server reads `CATALOG` |
| Buy with insufficient coins | Coins are checked server-side against `Data[player]` |
| Spam `buyItem` | The cooldown drops extra calls |
| Set coins on the client | Client writes are local-only; server data is authoritative and overwrites them |

**Scope cuts (intentionally simple)**
- The cooldown is per server (`os.clock()`), not persisted.
- No logging or kicking for repeated invalid requests.
