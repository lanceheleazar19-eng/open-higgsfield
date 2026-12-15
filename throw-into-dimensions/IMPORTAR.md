# Importar el audio y los iconos en Roblox Studio

Son **3 archivos** y unos **10 minutos**. Todo es gratis.

| Archivo | Qué es | Dónde se pega su ID |
|---|---|---|
| `assets/audio/TID_Music.ogg` | Toda la música, las secuencias y los ambientes (6 min 11 s, 5,7 MB) | `AudioIds` → `Music` |
| `assets/audio/TID_Sfx.ogg` | Los 54 efectos de sonido (65 s) | `AudioIds` → `Sfx` |
| `assets/icons/TID_Icons.png` | **Los 34 iconos en una sola imagen** (768×768) | `IconAtlas` → `image` |

Los 34 iconos van en una sola imagen a propósito: así es **una sola subida** en lugar de 34. El juego recorta cada icono solo.

Sin estos pasos el juego funciona igual, pero sin música, con unos pocos sonidos internos de Roblox y con emojis en lugar de iconos.

---

## Antes de empezar

1. Descarga del repositorio los 3 archivos de la tabla y `build/ThrowIntoDimensions.rbxl`.
2. Abre `ThrowIntoDimensions.rbxl` en Roblox Studio.
3. **Si vas a publicar el juego en un grupo:** sube los archivos **a ese grupo**. Roblox no deja usar un audio de otro propietario.

## Paso 1: subir los dos audios

1. En Studio, abre **Window → Asset Manager**. En versiones antiguas está en **View → Asset Manager**.
2. Pulsa el botón **Bulk Import** (el icono de la flecha hacia arriba).
3. Selecciona **`TID_Music.ogg`** y **`TID_Sfx.ogg`** a la vez y acepta.
4. Espera. Roblox revisa cada audio y puede tardar unos minutos. Aparecerán en la carpeta **Audio** del Asset Manager.

**Si Bulk Import no funciona:** entra en **create.roblox.com → Creations → Development Items → Audio → Upload Asset** y sube los dos archivos desde ahí.

## Paso 2: subir la imagen de los iconos

1. Con el mismo **Bulk Import** del Asset Manager, sube **`TID_Icons.png`**.
2. Aparecerá en la carpeta **Images**.

> ⚠️ **Importante:** usa Studio para la imagen. Si la subes en la web como *Decal*, el número que copias es el de la calcomanía, no el de la imagen, y los iconos no se ven.

## Paso 3: copiar los IDs

En el Asset Manager, haz **clic derecho** sobre cada archivo → **Copy Asset ID**. Pégalo en un bloc de notas para no perderlo. Son números largos, por ejemplo `1234567890`.

## Paso 4: pegar los IDs en el juego

1. En el **Explorer**, abre **ReplicatedStorage → Shared**.
2. Haz doble clic en **AudioIds** y deja el módulo así, con tus números:
   ```lua
   return {
   	Music = "rbxassetid://NUMERO_DE_TID_Music",
   	Sfx = "rbxassetid://NUMERO_DE_TID_Sfx",
   }
   ```
3. Haz doble clic en **IconAtlas** y cambia solo esta línea:
   ```lua
   	image = "rbxassetid://NUMERO_DE_TID_Icons",
   ```
4. Guarda: **File → Save to File**.

Respeta las comillas y el texto `rbxassetid://` delante del número.

## Paso 5: comprobarlo

1. Pulsa **Play (F5)**.
2. Debería sonar la música del lobby y los botones deberían mostrar los iconos de bloques.
3. Abre el panel **🧪 DEV → pestaña AUDIO**:
   - Arriba pone **«Uploaded audio: music ✔ · effects ✔»** si todo está bien. Una **✖** indica qué ID falta o está mal.
   - Desde ahí puedes escuchar cada pista, cada secuencia de rareza, cada ambiente y los 54 efectos.

## Paso 6: mándame los 3 números

Escríbeme los 3 IDs en el chat. Los guardaré en el repositorio (`src/shared/AudioIds.luau` y `src/shared/IconAtlas.luau`). Así no se pierden cuando regenere el archivo `.rbxl` en la siguiente versión.

---

## Problemas frecuentes

| Problema | Solución |
|---|---|
| Sigue sin sonar la música | Espera unos minutos: puede que Roblox aún esté revisando el audio. Comprueba también que el ID tiene `rbxassetid://` delante. |
| Suena en Studio, pero no en el juego publicado | El juego y los audios tienen propietarios distintos (tú y un grupo). Súbelos con el mismo propietario que el juego. |
| Los iconos salen como emojis | Comprueba que el ID es de la **imagen** (carpeta *Images* del Asset Manager), no de una *Decal*. |
| Los iconos salen mezclados o cortados | La imagen se ha redimensionado. Sube el archivo original `TID_Icons.png` (768×768) sin editarlo. |
| *Output* muestra un error rojo | Copia el texto tal cual (script y línea) y mándamelo. |

## Licencia del audio

Todo el audio es **original de este proyecto** y se puede usar comercialmente en Roblox:

- Las melodías, armonías y arreglos se han compuesto en código (`tools/audio/soundtrack.py`).
- Los instrumentos son samples del banco gratuito **MuseScore General** (licencia MIT; algunas partes en dominio público / CC0).
- No hay ninguna canción comercial ni música de otros juegos.

Aviso de licencia completo: [`assets/audio/CREDITOS.md`](assets/audio/CREDITOS.md).
