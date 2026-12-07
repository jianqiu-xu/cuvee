# Cuvee

A memory of a bottle, then a card you can share.

Open `Cuvee.xcodeproj` in Xcode 16 or later. Select the Cuvee scheme and an iPhone simulator, then run. To run on a device, choose your team under Signing.

This project was put together on a machine without Xcode. It has not been compiled here, and a simulator was not run.

## Version one

- **Memories.** An illustrated cabinet. Four saved memories sit on each shelf. Search, sort, and a rated-only filter sit above it.
- **Capture.** Camera or album of the whole bottle. The photo stays in the app's private storage. Screens show a stored flat image.
- **First impression.** One scroll: color, aroma, body, sweetness, finish, a score, a memory line, tags, place, and occasion. The same sheet edits a card later.
- **The wine.** Confirm producer, vintage, region, appellation, and grape. After a camera or album photo, Cuvee asks OpenAI to read the label and fills those fields. The call goes through `BottleIdentifying`, so another recognizer can replace `OpenAIWineLookup` without changing the camera, the wine sheet, or the cabinet. The key is the `CUVEE_OPENAI_API_KEY` environment variable, or one line in a gitignored `OpenAI.local` file. Neither is committed. With no key, the wine sheet says the lookup failed and leaves the fields empty. One sentence, chosen from the region and grape, is stored when you leave this screen.
- **Save and share.** The card is the flat bottle, the score, and the memory line. Tags stand in for the line when the line is empty.

A bottle is four blocks: identity, impression, memory, and picture. Saving one does not rewrite the others. Empty fields stay empty. When a lookup key is present, the photo is sent to OpenAI to read the label. The bottle record stays on this phone.

The flat bottle is one placeholder, `Cuvee/Assets.xcassets/FlatBottle.imageset/FlatBottle.png`. It is copied into the bottle's storage once. It is not drawn again per bottle. The cabinet lays that stored drawing in the rack, neck toward the back. If the file is missing or unusable, the shelf shows a plain drawn bottle instead. Producer, vintage, and score stay outside the drawing.

Cabinet previews still use the sample identity Domaine Sample, 2019, Burgundy, Volnay, Pinot Noir. A photo from the camera or album does not.
