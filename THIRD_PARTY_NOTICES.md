# Third-party notices

## X-Plane Plugin SDK (`third_party/XPSDK`)

Version 4.2.0, Copyright (c) 2008, Sandy Barbour and Ben Supnik. Distributed under a
BSD-style (MIT-like) licence that allows use, copying, modification and redistribution,
provided the copyright notice is retained and the names of the authors, X-Plane or
Laminar Research are not used to endorse derived products. The full text is in
[`third_party/XPSDK/license.txt`](third_party/XPSDK/license.txt) and must stay with those files.

## libusb-win32 (Windows installer, optional screen and lights step)

Version 1.4.0.2, [mcuee/libusb-win32](https://github.com/mcuee/libusb-win32). The installer carries its x64 driver
(`libusb0.sys`), library (`libusb0.dll`) and `install-filter.exe`, only for the optional step that lets the app
send the stick's screen and light requests. The driver is under the GNU GPL and the library under the GNU LGPL; the
licence texts are installed with them (`driver\COPYING_GPL.txt`, `driver\COPYING_LGPL.txt`). The files are fetched
at build time from the project's release and checked against its SHA-256 (`tools/win_package.sh`); they are not
kept in this repository.

## Trademarks and independence

X-Plane is a trademark of Laminar Research. Logitech, Saitek and X52 are trademarks of
Logitech International S.A. This project is independent: it is not affiliated with,
endorsed by or sponsored by either company. It contains no Logitech code or files; the USB
protocol knowledge comes from the open documentation of the
[libx52](https://github.com/nirenjan/libx52) project, and no libx52 code is included.
