# Cuvee

Cuvee is a local wine journal for iOS 17 and later. Open Cuvee.xcodeproj, select Cuvee, and run on an iPhone simulator or a signed device. The app follows the system language for English and Simplified Chinese.

## Record and recall

Use the circular corkscrew button to start a memory. Photograph a bottle, select an image, or type directly. A photo, a wine detail, a personal score or a memory is enough. Tap the selected score again to clear it. Notes are limited to 140 user-perceived characters. Existing longer notes remain intact until edited. Detailed tasting fields become available when editing a saved memory.

Save commits the wine, date, score, notes and any replacement photo together. Cancelling leaves the last saved version alone. Tap a bottle to revisit the note, zoom its photo, edit or delete it. Wine details and the optional region and grape reference are separate from the user's observations. The profile icon is reserved and disabled. Sharing is not exposed in this version.

Search matches wine details, dates, notes, tags, places and sensory terms. The leading menu sorts the cabinet. A new record scrolls into view even in a full cabinet. If the active filter would hide it, the filter clears.

## Label recognition

The default path runs Vision text recognition on the device. The user can select a line as a candidate name and apply a detected vintage or grape to empty fields. Suggestions can be ignored, edited or retried. A reading does not verify a wine's identity. No account, developer key, remote quota or photo upload is required.

An optional Debug-only action is available to developers with CUVEE_OPENAI_API_KEY in a private, unshared Xcode scheme. It requires explicit confirmation before sending a resized JPEG to OpenAI. The shared scheme must stay empty. App users do not need to configure credentials. The release UI has no online lookup or shared personal key.

## SwiftData

Application Support/Cuvee/SwiftData/Cuvee.store holds CuveeSchemaV1. Wine stores the wine's identity. WineEntry stores each tasting, its actual date and its memory. BottleAppearance preserves visual metadata for future use. WinePhoto holds references to JPEGs under SwiftData/Photos. The old JSON and Photos directory are untouched. Cloud sync is off. A complete local backup requires the whole SwiftData folder while the app is closed.

RecordMemoryView works on a detached MemoryDraft. Only Save writes to the store. Replacements use a fresh file. Failed writes discard the unsaved ModelContext and reclaim the new file. Successful writes remove obsolete photos after checking remaining references. A failed database open disables writes. Existing drafts from earlier builds are cleaned up after a successful open.

## Art and previews

See [the source artwork, reference sheets and replacement instructions](Design/Assets/README.md). One bottle design is used for both poses. Bottle files retain their original canvas, format and pixels.

Run Product → Test in the Cuvee scheme. Tests use local fixtures with no API key. To preview with isolated data in Debug, use -previewCabinet -cabinetCount 9. Use 0 for the empty state. Add -previewRecord, -previewSearch or -previewCard. Combine -previewCard with -previewStory for a longer memory, -previewEdit for the editor, or -previewPhoto for a synthetic label photo. Never enable these switches for normal use.
