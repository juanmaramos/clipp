# Changelog

All notable changes to Clipp will be documented in this file.

## 2.7.8

- Fix a crash in typed shortcut processing after returning to another app.
- Keep popup actions together beneath a single divider.

## 2.7.7

- Always ask before clearing clipboard history and pins. The confirmation explains that snippets are kept.
- Reorder the popup actions to Settings, About Clipp, history clearing, and Quit Clipp. Only the visible clear action is available to clicks, keyboard navigation, and accessibility controls.
- Remove the app name from the popup header and use Search history or Search snippets as the field placeholder.

## 2.7.6

- Match shifted punctuation in typed shortcuts using the active keyboard layout.
- Return a recoverable error for invalid clipboard history positions in Shortcuts and export images to separate temporary files.
- Show Passing tint along inserted snippet text, with a brief stationary cue when Reduce Motion is on.
- Start Sparkle when Clipp launches so automatic checks work without opening Settings.
- Update Sparkle to 2.10.1 for security fixes and sign releases with the tool from the same Sparkle package used to build Clipp.
- Add creator credit and a project link to About Clipp and General settings.
- Explain what pins save, how to add them, and what you can edit in Pins settings.
- Simplify the Search field and Menu bar icon controls in Appearance.
- Clarify history limits, preview settings, search matching, and app capture rules.
- Skip clipboard history capture when the frontmost app cannot be identified and capture is limited to listed apps.
- Fall back to the active screen when the saved popup display is unavailable.

## 2.7.5 — 2026-10-09

- Move keyboard event matching onto a dedicated runloop so a stalled main thread cannot block ordinary key and shortcut dispatch while expansion is idle.
- Expire uncommitted replacements and replay their held delimiter and queued key pairs before late Accessibility or clipboard preparation can mutate the target.
- Keep committed replacements serialized until temporary clipboard cleanup completes, and revalidate the focused app and text field before mutation.

## 2.7.4 — 2026-10-09

- Pass Command, Control, and Option shortcuts through before text-app checks when no replacement is in progress.
- Keep modifier releases ordered with queued shortcuts during replacement, so chords such as Command-Tab are replayed intact.

## 2.7.3 — 2026-10-01

- Let already-pressed keys and modifiers release during expansion, while preserving the order of newly typed key pairs and Space delimiters.
- Stop suppressing physical keyboard events after a paste, avoiding dropped releases or typing immediately afterward.
- Check the focused text field only when a complete shortcut matches, and use elapsed-time deadlines for replacement waits so slow Accessibility replies do not multiply the delay.

## 2.7.2 — 2026-10-01

- Recover disabled or invalid keyboard listeners and recheck expansion permission while typed shortcuts are enabled, including after sleep.
- Report Ready only after verifying the listener is enabled. Keep replacement errors visible during healthy background checks.
- Use Accessibility authorization for text expansion without requiring a redundant Input Monitoring grant. Simplify the permission button and document how to refresh a stale macOS permission entry.
- Make Save snippet the native primary action, using the system accent color when changes can be saved.

## 2.7.1 — 2026-09-08

- Settings now use one resizable window that keeps its size when switching categories and remembers the last size, position, and category.
- Fix clipped General instructions with native, scrolling forms shared by General, Appearance, and History.
- Let Pins, Snippets, and Time saved adapt to the available space. Keep snippet Save/Revert controls visible while scrolling advanced options and previews.
- Cap window height to the current display’s usable area and restore off-screen Settings windows when displays change.

## 2.7.0 — 2026-09-07

- Build 62 fixes the legacy Sparkle public-key mismatch, adds pre-publication signature verification, and uses a dedicated Clipp Homebrew tap to avoid conflicts.

### Added
- Native Snippets settings with editable shortcuts, preview, starter examples, and import/export.
- Local text expansion with case and boundary rules, immediate or Space-delimited triggers, app exclusions, and explicit permission status.
- Date, time, timestamp, relative-day, and clipboard fields. Date/time formats, locale, and time zone are configurable per snippet.
- A Snippets filter in the popup and Create snippet, Paste as plain text, and full-preview context actions.
- Optional expansion sound and visual feedback that does not take focus.
- Local Time saved statistics with reuse/expansion counts, adjustable estimates, a calculation legend, and pause/reset controls.

### Changed
- Plain numbers always search. Command-1 through Command-9 activate visible history results, following the existing copy/paste preference.
- Search excerpts keep the first match visible and use a softer highlight.
- Debug builds use a separate application identifier and cannot install public updates.

### Quality and distribution
- Preserve user preferences during updates; login launch is no longer forced on.
- Restore History settings and group capture/privacy choices there.
- Validate ignore expressions; an invalid old rule no longer disables valid rules.
- Make Skip next copy independent of persistent capture pause.
- Explain missing paste permission and offer copy mode.
- Recover from database errors without discarding existing data.
- Preserve existing container data when moving to Developer ID distribution outside App Sandbox.
- Simplify snippet options, add readable date presets, and confirm snippet deletion.
- Keep library navigation visible when the search field is hidden.
- Remove unused review/shortcut helpers and clipboard-content logging.
- Separate CI from explicit release publication; use a single increasing production build number.
- Add Homebrew installation and update its cask from each signed release ZIP.
- Re-enable the history regression suite and test migration, privacy, and storage failures.

### Fixed
- Keep OCR work off the UI thread while applying recognized text to SwiftData on the main actor.
- Finish pending filtering before keyboard selection and clear stale selections when a search has no results.
- Space-delimited expansion verifies the shortcut before the destination can autocorrect it.
- Keyboard shortcuts are handled before the search field editor.
- Sparkle updater initialization compiles with current Swift Observation.
- The test suite imports the renamed Clipp module.

## [1.0.1] - 2026-02-06

### Fixed
- Fixed instant number paste - numbers now work correctly (1-9)
- Search auto-focuses when typing letters (maintains search usability)
- Fixed window positioning to appear below menu bar icon
- Fixed max window height (500px instead of full screen)

## [1.0.0] - 2026-02-06

### Added
- **Instant number paste** - Press `1-9` to instantly paste clipboard items (Clipy-style)
- Fixed keyboard shortcut display showing correct modifier symbols (⌘, ⌥, etc.)
- Improved window positioning - menu always stays within screen bounds
- Static shortcut display (no dynamic swapping on modifier press)
- Added clear descriptions for settings shortcuts

### Changed
- Renamed from Maccy to Clipp
- Changed default menu bar icon from arrow to clipboard
- Removed Storage settings tab
- Updated About panel with new branding
- Simplified footer with essential actions only

### Fixed
- Cmd+, shortcut now works correctly even when search is focused
- Viewport bounds checking prevents menu from going off-screen
- Number shortcuts now display as bare numbers (not with modifiers)

### Removed
- Removed downward arrow menu bar icon option
- Removed special thanks from About panel

---

Based on [Maccy](https://github.com/p0deje/Maccy) by Alex Rodionov
