# Glacier Blue design system

| Brand token | Hex | Role |
| --- | --- | --- |
| Deep Glacier | `#0A1F44` | Dark canvas and foreground on light surfaces |
| Ocean Blue | `#0D3E7C` | Dark surface and light filled action |
| Glacier Primary | `#1579E6` | Brand primary, dark selection, light focus |
| Sky Blue | `#5BAFF9` | Dark focus, icons, and outlines |
| Ice Blue | `#B9DEFF` | Light selection, dark supporting text and filled action |
| Frost White | `#EAF6FF` | Light canvas and dark-theme foreground |

Dark surfaces pair Ocean Blue with Frost White. Light surfaces pair white with Deep Glacier. Success, warning, and error use `#22C55E`, `#F59E0B`, and `#EF4444`. Pair status with a text label and an accessible foreground. Keep media previews on neutral canvases.

Plus Jakarta Sans ships locally. Display text uses 40 and 32sp bold. Headings use 28, 24, and 20sp semibold. Titles use 18 and 16sp. Body uses 16, 14, and 12sp. Small labels use 11sp. Layout follows a 4–48dp spacing scale with 16–24dp gutters, 48dp touch targets, and radii of 8–28dp for standard surfaces. Motion tokens are 120, 200, 300, and 400ms. Navigation and modal motion honor reduced motion.

## Components

- `lumora_components.dart` provides actions, search, text fields, navigation, and empty states.
- `lumora_media.dart` provides neutral previews, before/after comparison, sliders, category chips, and named color swatches.
- `lumora_feedback.dart` provides safe-area sheets, dialogs, snackbars, skeletons, errors, and progress.
- `lumora_cards.dart` provides caller-controlled preset, export, and sharing UI. The studio row belongs to the studio feature and reads the availability registry.

## Screen flow

Native Android launch uses Deep Glacier and the provisional mountain motif. Flutter resolves preferences to first-launch language choice, the returning guest workspace, or recovery. Launch feedback is tied to the local read. The welcome uses editorial imagery. Tour pages explain planned presets, the intended editing workflow, and offline use and permissions. Onboarding supports swipe, continue, Back, and skip. Settings replays the tour without changing preferences. The page indicator announces current position and wraps at large text scales.

Home starts work first. From the top: the recovery banner when there is one, a large New video tile beside Photo, four tools (Product, Social, Campaign, Presets), recent projects as a thumbnail grid, then curated collections. The empty state is one short card, because the create tiles sit above it. The app bar has Search and, on Home, Favorites; Profile is a tab only. Tiles stack and tools use two columns when text is large or the window is narrow. Project thumbnails fill their frame and may crop the edges. Section actions use the active icon color, because the primary color is too faint for text on the background. Studio details stay informational where editing is not available. Profile preserves guest settings and onboarding replay.

Directory and preset filters are labeled horizontally scrollable strips. Search routes preserve the query on Back. The bundled catalog uses neutral, rounded media frames with captions that identify illustrative previews. Detail routes put preview and text side by side on tablets and stack them at larger text settings. Use the status text and disabled primary action to communicate planned processing. Favoriting uses the labeled 48dp heart action with checked semantics. Compact windows use bottom navigation. At 600dp wide and 400dp high the shell uses a rail. The directory uses two columns when content width and font scale allow.

## Creative workspace

The workspace is media-first. A 56dp toolbar holds Back, the photo name, Undo, Redo, full-screen preview, and Export. Under the title, a one-line save status reads Not saved yet, Unsaved changes, Saving, Saved, or Couldn't save; a retry button appears after a failed save. The neutral canvas follows (`LumoraEditorColors`, #15181D dark and #E6E8EB light), then a contextual panel and the tool strip on phones. At 840dp wide, or 600dp wide in landscape, tools move to a 300–360dp side panel. User media is never tinted. The canvas has no glow, gradient, or card frame. The crop frame is a 1px white line over a 3px shadow, with 3px corner brackets and a dark scrim outside. Rule-of-thirds guides appear only while dragging. Zoom controls sit in a small scrim pill in the canvas corner.

Tools are Presets, Light, Color, Effects, Detail, and Crop, with icons and short labels. A selected tool uses the readable action role and a 2px underline. Unavailable tools (Detail in Phase 05) are dimmed and explain why through semantics and a tooltip. Aspect ratio chips scroll on phones and wrap in side panels. The selected chip uses the action and on-action roles. In side panels at least 560dp tall, the tool tabs stay pinned above the scrolling panel, and each tool opens at its top.

### Editing panels

- Preset thumbnails are rendered from the user's photo, 76dp square with a small radius. The selected look has a 2px action-colored border and a check badge, and favorites show a heart. Original is always first. Phones use a horizontal strip, and side panels use a grid. A one-line note states that previews show each preset on the user's photo.
- Applying a look shows its name, a favorite action, and an Intensity slider. Save as preset, Reset all adjustments, and Manage your presets follow as secondary actions.
- Sliders put the label and a tappable value on one row and the track below. The value opens a numeric dialog with the range and refuses out-of-range input. A reset icon appears only when the control differs from neutral, and its space is reserved so values do not shift. The active track runs from the neutral point, with a tick at neutral, so bipolar controls read from the center. Values use tabular figures and a true minus sign. Exposure shows EV with two decimals.
- Light shows the histogram first (luma filled, RGB as lines, on a neutral surface) with a caption that reports pure black and pure white percentages, then Basic and Curve segments and Auto enhance.
- The curve editor uses a square neutral graph with quarter grid lines, the identity diagonal, and a 28dp hit radius around each point. Channel chips choose Master, Red, Green, and Blue. Previous, next, add, and remove buttons and Input and Output sliders make every point editable without dragging.
- Color mix uses eight band chips with a color swatch and a check on the selected band, followed by Hue, Saturation, and Luminance sliders.
- Each group ends with a text Reset action that is disabled at neutral.

### Compare

A scrim pill in the lower start corner holds Hold to see the original (press and hold; screen readers toggle it) and Before and after side by side. The split view draws a 2px white divider with a 32dp round handle and Before and After tags on a scrim, never over a tinted image. The divider is a semantic slider with increase and decrease actions. While a render is pending, a 2dp linear progress bar appears at the top of the canvas.

### Custom preset sheets

The save sheet has a name field that starts with an editable default name, fully selected, and a 40-character counter. Include checkboxes list the adjustment groups, and groups with no changes are disabled. A privacy note says crop, rotation, and the photo are never saved, and that presets stay on the device. Manage your presets lists each preset with a menu for rename, duplicate, and delete; delete asks for confirmation.

Import is a quiet list of two system sources with a privacy note. Recoverable errors appear inline as a surface with an error-colored leading edge, a title, guidance, and Choose another photo. The preview screen shows the photo on the neutral canvas and only extracted metadata in label and value rows. Discard confirmation uses a neutral Keep editing action and a filled Discard action.

## Projects and export

- The library is image first. Thumbnails sit on the neutral editor canvas with a small radius and `contain` fit, so photos are never cropped or tinted. The title and edited time sit below. A 48dp more-actions button sits on a round scrim over the thumbnail's corner in the grid and beside the row in the list.
- The header holds the page title and a filled New project action, then search, the sort menu, and grid, list, and storage icon buttons. Damaged projects are listed separately with a plain explanation.
- The recovery banner sits at the top of Home on the primary container role, with Open project and Dismiss.
- Export puts the composition preview first on the neutral canvas, drawn to scale from the saved thumbnail with the real canvas, padding color, or checkerboard for transparency, followed by the pixel size and an enlargement note when relevant. Settings follow in sections. The Export action stays pinned at the bottom and becomes the stage label, progress bar (determinate only while rendering), and Cancel while exporting. Tablets and landscape use a preview pane and a 320–400dp settings column.
- The result shows the decoded file on the neutral canvas, its details, status lines with a check that appear only after the platform confirms, Save to gallery as the filled action, Share as outlined, and Continue editing and Back to projects as text actions.

## Social Studio

The canvas dominates. A main tool row stays at the bottom; a second row appears only for a selection. Properties open in bottom sheets that commit one undo step on Save. From 840 dp the layer list is a side panel. Numeric position and size fields are the alternative to gestures. Snap guides are magenta to stand apart from selection blue.

## Product Studio

- The workspace is canvas first. The mask tool shows the cutout on the transparency checkerboard; every other tool shows the composition at the canvas's real aspect ratio. The brush trace is drawn in sky blue with a deep glacier ring at the brush size, so it reads on light and dark photos.
- Zoom in, zoom out, fit, and compare occupy a reserved 48dp strip below the mask canvas or along its leading edge when a wide canvas has room for four targets. Compare is a sticky toggle with a selected state, not a hold gesture.
- Tools are Remove, Background, Position, Shadow, Adjust, and Templates. At 840dp, or 600dp in landscape, they sit in a two-row grid above a side panel; otherwise in a bottom strip under a panel capped at 42% of the height.
- Panels use the shared adjustment slider (drag drafts, release commits, typed values). Erase and Restore are one segmented control. Notes about honest limits, such as the flat shadow and unavailable automatic removal, use the secondary text role with a leading icon.
- Templates are tiles with a preview rendered from the person's product, the template name, and its pixel size; the applied tile has a primary outline, and a modified template shows Based on and Reset to template.
- Product export follows Projects and export: the composition preview is rendered from the saved state, with a progress bar until it is ready.


Use tested role pairs for normal text (4.5:1), focus, and meaningful graphics (3:1). Let text scale and scroll. Label actions, show focus, and include the actual availability of disabled features.

[Flutter accessibility testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing), verified 2026-12-15.

Social keeps media on the neutral editor surface. The selection outline and zoom are view-only. The two horizontal strips separate creation and page tools from selected-layer and viewport actions. Brand colors affect artwork only. On small screens scroll each row independently. Layer position, extent and angle can also be edited through sliders.

Campaign Studio follows the same roles. The main action of a screen sits in a bottom bar (`actionBarPadding`): full width on phones, at most 640 dp and centred on wide screens. No floating action buttons. Setup is a numbered list of steps with a check when done. Pack tiles show a real render with a neutral photo area; their height grows with the text size. Prices never wrap across lines; in a narrow list at large text they scale down. Status words (Draft, Generated, Edited, Exported, Failed) are text, not color alone. Tabs scroll at large text sizes instead of truncating.

Video Studio keeps the preview on the neutral editor surface and the result's matte in black. The playhead is fixed in the middle and the clips scroll under it. Without a selection the tool row holds Split, Format and Add clip; a selected clip adds its own tools. On phones an open tool takes the place of the tool row, and of the timeline except for Trim, so the preview stays visible. From 840 dp tools sit in a side panel; in phone landscape the preview is beside the controls. Every drag has a button or slider that does the same: trim steps of 0.1 s, Earlier and Later, crop sliders. Trim handles are 48 dp wide outside the clip.
