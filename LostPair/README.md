# LOST PAIR · v0.2 (“the first visit”)
Open `LostPair.rbxlx` in Roblox Studio and press Play. The game opens in English; the **Español** button (top right) switches language at any time, even mid-visit.

A customer walks in, sets an orange box on the counter, the lid opens (skippable), and you turn the sneaker with your finger or mouse under the loupe to find clues on the 3D model. Photograph the Half Moon’s copper stitches with the phone, post it to the DISTRICT FEED, and Inés comments “I have the right shoe.” before walking in with her own box. Keeping the left shoe ends with the pair reunited on the pedestal; selling it leaves a SOLD tag on the empty shelf and Inés arrives too late.

Sources live in `src/` (see LEEME.md for the table). After editing, run `python3 generar.py` to rebuild the place file. `tests/ejecutar.sh` compiles every script with the real Luau compiler, runs selene, rule and locale tests, and full-game simulations against a mock of the Roblox API. `arte/vista_previa/` holds approximate previews rendered outside Roblox (not Studio screenshots).

To add a language, append an entry to `src/Locales.lua` following the Spanish one; English strings are the keys and placeholders (`%s`, `%d`) must keep their order. Missing entries fall back to English.
