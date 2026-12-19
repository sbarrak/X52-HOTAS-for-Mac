#!/bin/bash
# docx_to_pdf.sh: exports Word files to PDF (next to each file) with Microsoft Word, in one run.
#   tools/docx_to_pdf.sh "docs/mapping/A.docx" "docs/mapping/B.docx" ...
# Word is sandboxed: for each PDF it may show "Grant File Access"; choose Select..., then Grant Access.
[ $# -gt 0 ] || { echo "usage: $0 file.docx ..."; exit 2; }
list=""
for f in "$@"; do
  abs="$(cd "$(dirname "$f")" && pwd)/$(basename "$f")"
  list="$list\"$abs\", "
done
osascript <<OSA
with timeout of 1800 seconds
  tell application "Microsoft Word"
    repeat while (count of documents) > 0
      close document 1 saving no
    end repeat
    repeat with p in {${list%, }}
      set src to p as text
      set dst to (text 1 thru -6 of src) & ".pdf"
      open (POSIX file src)
      set d to active document
      save as d file name dst file format format PDF
      close d saving no
    end repeat
  end tell
end timeout
OSA
