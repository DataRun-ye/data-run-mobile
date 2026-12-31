# Scanning UX in the products that define the task

> **Origin:** web research on 2026-12-28 for the [scan flow design](../design.md). An agent read the vendors' public
> pages; two claims (SparkScan's error pause, D365's several-barcodes question) were checked again by the designer.
> docs.scandit.com and learn.microsoft.com were read as downloaded HTML. m3.material.io was read from the content files
> the site loads. Research is evidence, not authority.

The task: a team leader receives 10-20 bales and some loose nets. They stand, with a phone in one hand. Each code names
one physical thing, and a bale's label carries two barcodes.

Labels: **source says** (URL) or **inference** (ours).

## 1. Continuous scanning

- **Source says:** Scandit SparkScan puts a "large, semi-transparent floating button" (the trigger) and a "small camera
  preview" over the app's own screen. Users can drag both.
  ([how it works](https://docs.scandit.com/sdks/android/sparkscan/how-it-works/))
- **Source says:** SparkScan can scan one code at a time (`SINGLE`, the default) or continuously (`CONTINUOUS`).
  Continuous scanning "stops after 10 seconds without a scan" (`inactiveStateTimeout`). Holding the trigger also
  scans continuously. ([settings](https://docs.scandit.com/sdks/android/sparkscan/settings-reference/))
- **Source says:** D365's camera scans continuously, and "there's no scanning time-out". It outlines each code it
  recognizes. ([camera scanning](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/scan-bar-codes-using-a-camera))
- **Source says:** D365's mixed license plate receiving goes back to the scan screen after each item, "without having
  to make a confirmation at each step", when the barcode carries the quantity.
  ([mixed license plate receiving](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/mixed-license-plate-receiving))
- **Inference:** scanning keeps going and adds an item without a confirm step. The products differ on when the camera
  rests: after 10 s (SparkScan) or never (D365). Our phones are low-end, so a rest after a quiet spell costs one tap
  and saves battery and heat.

## 2. Feedback on accept and reject

- **Source says:** SparkScan shows accept or reject by "the color and the sound or vibration". Sound, haptics and
  visual feedback are all on by default. ([settings](https://docs.scandit.com/sdks/android/sparkscan/settings-reference/))
- **Source says:** a rejected scan gets "a message, a color, and an error sound or vibration". The scanner then pauses
  for a timeout the app sets. A timeout under 2 s lets users "keep scanning without touching the app", and one over
  10 s interrupts them. ([how it works](https://docs.scandit.com/sdks/android/sparkscan/how-it-works/))
- **Source says:** D365 has separate sounds for success, "double scan" and error, with adjustable sound level and
  vibration. ([user settings](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/user-settings))
- **Source says:** a success haptic is "a short, crisp vibration pattern", and an error is "a longer or double-pulse
  vibration pattern". ([D365 haptics](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/haptic-feedback))
  Android's `CONFIRM` is "short and light" and `REJECT` is "stronger".
  ([Android haptics](https://developer.android.com/develop/ui/views/haptics/haptic-feedback))
- **Source says:** Scandit plays audio "only if the device is not muted".
  ([Label Capture](https://docs.scandit.com/sdks/android/label-capture/get-started/))
- **Inference:** three signals are needed: accepted, duplicate and refused. Each gets its own sound, vibration, colour,
  icon and words. A muted phone still shows the colour, icon and words, so these must carry the meaning on their own.

## 3. Duplicates

- **Source says:** SparkScan shows "an error state for a barcode that was already scanned". Its `codeDuplicateFilter`
  is time based: 1.5 s when the scan intention is manual, otherwise a smart filter that tells an intentional duplicate
  from an accidental re-trigger. ([how it works](https://docs.scandit.com/sdks/android/sparkscan/how-it-works/),
  [AI scanning](https://docs.scandit.com/sdks/android/ai-powered-barcode-scanning/))
- **Source says:** Odoo's stock module refuses a serial used twice: "You cannot use the same serial number twice."
  ([stock_move_line.py](https://github.com/odoo/odoo/blob/18.0/addons/stock/models/stock_move_line.py)) The Barcode
  app's own wording is in closed code and was not checked.
- **Source says:** MatrixScan Count has `expectsOnlyUniqueBarcodes` for when "no duplicates are present".
  ([get started](https://docs.scandit.com/sdks/android/matrixscan-count/get-started/))
- **Inference:** the engine's time filter only stops one code from firing on every camera frame. A second read of a
  code already in the record is a real duplicate, and the user sees it: a distinct signal, and the existing row shown.

## 4. Running count

- **Source says:** MatrixScan Count's "counter badge counts the number of codes scanned". Against an expected list, a
  progress bar replaces it. ([intro](https://docs.scandit.com/sdks/android/matrixscan-count/intro/))
- **Source says:** Odoo shows progress per line ("3/3"), colours finished lines green, and a GS1 scan shows "50/50
  Units processed". ([transfers](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/barcode/operations/process_transfers.html),
  [GS1 usage](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/barcode/operations/gs1_usage.html))
- **Inference:** the count stays in view while scanning, and it counts nets, not scans. Counted against expected is shown
  only when the expected number is known.

## 5. Undo and correction

- **Source says:** Material 3's snackbar "can contain a single action", such as Undo. "Only one snackbar may be displayed
  at a time." Snackbars dismiss themselves "after 4–10 seconds". Important messages belong in dialogs.
  ([snackbar](https://m3.material.io/components/snackbar/guidelines))
- **Source says:** Odoo edits a line with +1/−1 and a keypad
  ([receipts](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/barcode/operations/receipts_deliveries.html)).
  D365 shows the list of scanned items so users can "modify or correct the quantity"
  ([mixed license plate](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/mixed-license-plate-receiving)).
  MatrixScan Count has a reset and a redo, but no undo for one item.
- **Not found:** "undo last scan" as a named pattern in any of these sources.
- **Inference:** an Undo on the last accept, plus a visible list where any row can be opened to change its count or
  remove it, with Undo after a removal. No confirm dialogs.

## 6. A label with two barcodes

- **Source says:** Scandit Label Capture defines a label as "a collection of text and barcode fields that are meant to be
  scanned in one scan process". Each field can be optional or mandatory.
  ([intro](https://docs.scandit.com/sdks/android/label-capture/intro/),
  [definitions](https://docs.scandit.com/sdks/android/label-capture/label-definitions/))
- **Source says:** its success sound plays "even when the label is still missing required fields", so the app turns it
  off and gives its own feedback only once the label is complete.
  ([get started](https://docs.scandit.com/sdks/android/label-capture/get-started/))
- **Source says:** its validation flow lists the fields captured and missing, and finishes once all required fields are
  "scanned or manually entered". ([advanced](https://docs.scandit.com/sdks/android/label-capture/advanced/))
- **Source says:** when several barcodes are in view, SparkScan shows an aimer and the user confirms one with the
  trigger. D365 "asks you to identify the correct bar code". MatrixScan Count can leave out codes by symbology, count or
  regex. ([SparkScan](https://docs.scandit.com/sdks/android/sparkscan/how-it-works/),
  [D365](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/scan-bar-codes-using-a-camera),
  [MatrixScan Count](https://docs.scandit.com/sdks/android/matrixscan-count/advanced/))
- **Inference:** our two barcodes are one label ([spec](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/spec.md),
  "What practice settles", item 2), so there is nothing to choose between them. The app reads both and signals only when
  the label is complete. While only one barcode is in view, it gives a quiet hint and no sound.

## 7. Typed fallback

- **Source says:** a D365 field set to scanning still lets the user "enter information manually if the bar code is
  unreadable or damaged". The camera page leads to manual entry through a pencil.
  ([field setup](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/configure-field-names-priorities),
  [camera](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/scan-bar-codes-using-a-camera))
- **Source says:** Odoo advises making lot and serial scanning optional, because "a broken barcode would block
  validation". ([lots and serials](https://www.odoo.com/documentation/18.0/applications/inventory_and_mrp/barcode/setup/serial_numbers_lots.html))
- **Source says:** D365 maps each GS1 Application Identifier to a field and sets a policy for unknown AIs (Error or
  Skip). ([GS1 in D365](https://learn.microsoft.com/en-us/dynamics365/supply-chain/warehousing/gs1-barcodes))
- **Inference:** typed entry is always reachable from the scan screen, under a label in words. It asks for what is printed
  after each AI in brackets, so the user copies what they see. It runs the same checks as a scan.

## 8. Reading in the field: light, aiming, contrast

- **Source says:** D365 lets the user change the scan marker's colour and thickness, because a pale marker is hard to see
  "in bright sunlight". It also has a flashlight. For glossy labels it advises: "change the angle slightly to avoid
  glare". ([camera](https://learn.microsoft.com/en-us/dynamics365/supply-chain/supply-chain-management-mobile-app/scan-bar-codes-using-a-camera))
- **Source says:** Material 3 asks for text contrast of 4.5:1 (3:1 for large text and graphics), and warns that low
  contrast is hard to see "on a very sunny day". Touch targets should be at least 48 × 48 dp.
  ([contrast](https://m3.material.io/foundations/designing/color-contrast),
  [structure](https://m3.material.io/foundations/designing/structure))
- **Inference:** the frame has a thick, light border over a dark scrim. Text over the camera sits on opaque surfaces: at
  50 % black over a white scene, white text measures 3.95:1, below 4.5.

## 9. Lists (Material 3)

- **Source says:** a list item needs a container and a label text. Overline, supporting text, trailing text or icon, and
  leading avatar, icon or media are optional. Item heights are 56, 72 or 88 dp, with 48 dp touch targets.
  ([specs](https://m3.material.io/components/lists/specs))
- **Source says:** "Limit supporting text to one to three lines." "Don't rely on color as the only visual cue."
  Swipe actions need an alternative. ([guidelines](https://m3.material.io/components/lists/guidelines))
- **Inference:** a scanned row is a two-line item: a leading row number, a headline that names the thing, one supporting
  line, and the count as trailing text. Any action is reached by opening the row, not by a swipe.

## Not found or not loaded

- The GS1 Logistic Label Guideline PDF (gs1.org returned 403), so nothing here comes from GS1 on where the SSCC sits.
  **Observed** on a scan of a real bale label, the one the scanned-code research decodes (the image is not in a
  repository): the two
  barcodes run parallel, one above the other. The content barcode is about twice as long as the SSCC
  ([the labels decoded](https://github.com/DataRun-ye/data-run-api/blob/b19cc7174ad8e838ee87d3af4131e213d76e9a8a/docs/features/scanned-code/research/2026-12-28-gs1-barcode-practice.md#0-the-two-labels-decoded)).
- Whether Scandit's OCR fallback reads GS1-128 printed text with AIs in brackets.
- A D365 page that shows how a scan error looks on screen.
