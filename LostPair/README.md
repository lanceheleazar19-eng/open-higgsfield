# Lost Pair
Open LostPair.rbxlx in Roblox Studio and press Play. The shop opens in English. Use Español in the upper right to switch immediately; select English to switch back. Language selection is local to the current session.

The English text is the source language. src/Locales.lua contains the ordered languages and their dictionaries. To add a language, append an entry following the Spanish example. Use the language's native name for the selector. Keep English keys and preserve the order and types of format placeholders (%s, %d). Missing entries fall back to English. Server messages carry source keys and arguments so they can be translated even after the player changes languages. Keep internal navigation identifiers independent of screen text.

After editing, run python3 generar.py and reopen the generated place. In Studio check the tutorial, reveal, loupe, news, photo, shop upgrade, share trades and shop sign in both languages; switch in the middle of a customer visit.
