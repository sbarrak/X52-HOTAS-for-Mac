# Button map update, 2.1.1 (#244, #242)

## What changed
- The throttle table is under the throttle picture and the joystick table under the joystick picture.
- The Pinkie page shows the same pictures, and the hold note is in its opening paragraph.
- The "P Pinkie: Shift" rows are gone. Rows where Pinkie has a real job (brakes; the F-14's trim shift) stay.
- With Pinkie held, a job that would repeat the mode's is shown as a dash, and later pages no longer say "also
  Pinkie" for it (#242). The F-14 keeps its jobs under Pinkie.

## Method
The Word files were edited by script from backups of the 2.1.0 maps, and each PDF was exported from its Word file
with Microsoft Word ("best for printing").

## Checks
- `tools/check_docx.py`: no problems in the 20 standard Word files.
- 3222 joystick and throttle table cells of the standard maps compared with their profiles. 32 differ and are
  expected: 30 "A tap" cells are a dash because A only has a hold there, one Skyhawk cell is the G1000-only AP FLC,
  and the F-14 upper E ring is an axis, not a button.
- 20 standard PDFs exported today. Page counts are the same as before (7; F-14 5; F-4 4).
- Pages 1 and 2 of every standard map were rendered and looked at.

## Not checked
- Pages 3 and later were not looked at; their changes are shorter text in existing cells, and page counts are
  unchanged.
- The sentences on later pages were not compared with the profiles by a second, independent check.
- Nothing was tried on a stick or in the simulator.
