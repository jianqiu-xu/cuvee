# Cuvee

Cuvee is a local wine journal for iOS 17 and later. Open Cuvee.xcodeproj, select Cuvee, and run on an iPhone simulator or a signed device. The app follows the system language for English and Simplified Chinese.

## Record and recall

Use the circular corkscrew button to start a memory. Photograph a bottle, select an image, or type directly. A photo, a wine detail, a personal score or a memory is enough. Drag to score from 1 to 10. Return to the left edge or tap the clear button to leave it unrated. Notes are limited to 140 user-perceived characters. Existing longer notes remain intact until edited. Detailed tasting fields become available when editing a saved memory.

Save commits the wine, date, score, notes and any replacement photo together. Cancelling leaves the last saved version alone. Tap a bottle to revisit the note, zoom its photo, edit or delete it. Wine details and the optional region and grape reference are separate from the user's observations. The profile icon is reserved and disabled. Sharing is not exposed in this version.

Search matches wine details, dates, notes, tags, places and sensory terms. The cabinet starts with the newest saved memory. Use the leading menu to change the order. Tap the cabinet to dismiss the keyboard and keep the search text. A new record scrolls into view even in a full cabinet. If the active filter would hide it, the filter clears.

## Label recognition

The top-right camera opens capture with the Album icon to the left of the shutter. Without a camera, it opens the photo picker. Vision reads the photo and a read-only SQLite index matches visible producer and wine names. When available, Apple Foundation Models extracts fields from the OCR transcript on-device. Only text supported by the transcript is accepted from the model. If unavailable or unsuccessful, Vision and the catalog still work. Only empty fields are filled. Review the expanded details before saving. Saved records and manual edits take priority over a new scan.

[LWIN by Liv-ex](https://www.liv-ex.com/lwin/) via [Open Wine Atlas](https://github.com/doma17-wc/open-wine-atlas), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The 2026-10-21 snapshot has 184,842 wine records and 33,146 producer records. Open Wine Atlas filtered spirits, beer and retired entries, then assigned places. Cuvee indexed names, codes and wine types and resolved region and appellation names. Coverage and place precision vary. See Cuvee/Resources/LWIN-Credits.txt and Atlas-Licenses.txt. Rebuild with `python3 Tools/build_catalog.py /path/to/open-wine-atlas/web/data` using the same revision for all four JSON files. Keep this database separate from user SwiftData.

Apple Private Cloud Compute (PCC) is disabled in Debug and Release. No entitlement or signing change is included. After approval, configure the entitlement and add `CUVEE_ENABLE_PCC` to a dedicated test configuration. The app also needs a consent flow that passes `allowPCC: true` to `LabelReader.read` for that scan only. Existing callers default to false. Neither gate alone triggers authentication or generation.

For eligible scans on iOS 27+, RecognitionCoordinator may use PCC for incomplete local results. It sends up to 1,600 characters of filtered OCR text. It never passes the photo, journal or personal score to PCC. It validates fields against the submitted text. Vintage, type and catalog ID remain local. Unavailable service, exhausted quota, errors or a five-second timeout keep the local reading. Cancellation discards the scan. RecognitionCoordinatorTests use an injected mock without contacting Apple.

The optional photo-based BottleIdentifying provider is injected into RecordMemoryView separately. Release has no provider by default. A future third-party provider should use server-side credentials and explicit consent.

Label recognition extracts varieties from multilingual phrases and blends. A shortened producer name needs a separate wine match. The catalog and explicit label text provide Red, White, Rosé or Sparkling metadata in the existing optional Wine.wineType field. Sparkling rosés use Sparkling. Unknown types stay unset. The tasting color and bottle artwork are independent. Existing memories are not reclassified in bulk.

An optional Debug-only action is available to developers with CUVEE_OPENAI_API_KEY in a private, unshared Xcode scheme. It requires explicit confirmation before sending a resized JPEG to OpenAI. The shared scheme must stay empty. App users do not need to configure credentials. The release UI has no online lookup or shared personal key.

## SwiftData

Application Support/Cuvee/SwiftData/Cuvee.store holds CuveeSchemaV1. Wine stores the wine's identity. WineEntry stores each tasting, its actual date and its memory. BottleAppearance preserves visual metadata for future use. WinePhoto holds references to JPEGs under SwiftData/Photos. The old JSON and Photos directory are untouched. Cloud sync is off. A complete local backup requires the whole SwiftData folder while the app is closed.

RecordMemoryView works on a detached MemoryDraft. Only Save writes to the store. Replacements use a fresh file. Failed writes discard the unsaved ModelContext and reclaim the new file. Successful writes remove obsolete photos after checking remaining references. A failed database open disables writes. Existing drafts from earlier builds are cleaned up after a successful open.

## Art and previews

Wine card titles use [Bodoni Moda Italic](https://github.com/google/fonts/tree/main/ofl/bodonimoda), SIL OFL 1.1. The font and license are in Cuvee/Resources. See [DEVELOPMENT.md](DEVELOPMENT.md) for the current checklist.

See [the source artwork, reference sheets and replacement instructions](Design/Assets/README.md). One bottle design is used for both poses. Bottle files retain their original canvas, format and pixels.

Run Product → Test in the Cuvee scheme. Tests use local fixtures with no API key. To preview with isolated data in Debug, use -previewCabinet -cabinetCount 9. Use 0 for the empty state. Add -previewRecord, -previewSearch or -previewCard. Combine -previewCard with -previewStory for a longer memory, -previewEdit for the editor, or -previewPhoto for a synthetic label photo. Never enable these switches for normal use.
