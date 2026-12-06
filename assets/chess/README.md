# Chess assets

Starter art and sounds for the board. Nothing here is synced by Rojo: upload each file to
Roblox (Creator Hub > Development Items, or Studio's Asset Manager), then add its id to
`src/shared/assets/` under the `-- chess` group, using the file name as the key.

| File | Key | Registry |
|---|---|---|
| `pieces/chess<Color><Kind>.png` (12 files) | same as the file name, e.g. `chessWhiteKing` | `images.luau` |
| `sounds/chessMove.ogg` | `chessMove` | `sounds.luau` |
| `sounds/chessCapture.ogg` | `chessCapture` | `sounds.luau` |
| `sounds/chessCheck.ogg` | `chessCheck` | `sounds.luau` |
| `sounds/chessGameOver.ogg` | `chessGameOver` | `sounds.luau` |

Until an id is added, that piece falls back to its Unicode glyph and that sound is skipped,
so ids can be added one at a time.

Piece images are 256x256 PNGs rendered from the DejaVu Sans chess glyphs (free font licence)
with an outline and soft shadow. Sounds are synthesised (no samples), so both are free to use
and can be swapped for nicer art at any time by uploading a replacement under the same key.
