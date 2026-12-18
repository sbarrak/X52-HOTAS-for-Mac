<div align="center">

# X52 Pro

### Your joystick. Finally on your Mac.

Program the Saitek / Logitech X52 and X52 Pro for X-Plane 12.<br>
A plugin and a menu bar app. Free and open source.

[![Download](https://img.shields.io/badge/Download%20for%20Mac-2f6fed?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/sbarrak/X52-HOTAS-for-Mac/releases/latest)
[![Download for Windows](https://img.shields.io/badge/Download%20for%20Windows-2f6fed?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/sbarrak/X52-HOTAS-for-Mac/releases/tag/v2.1.3)

<sub>Apple Silicon · macOS 13 or newer · X-Plane 12</sub><br>
<sub>Windows 10 or 11, 64-bit (Intel and AMD), or Windows 11 on ARM · X-Plane 12</sub>

<br>

<img src="docs/images/app-home-frost.png" alt="The X52 Pro app's Home page in the Frost skin: the stick, throttle and stick screen above tiles for buttons, lights, alarms, clock, axes, test and calibration" width="820">

<sub>The Home page in the Frost skin, one of <a href="DETAILS.md#skins">eight looks</a> for the app.</sub>

<br>

<table>
<tr>
<td align="center"><img src="docs/images/home-crystal.png" alt="Crystal's Home page: cards for axes, buttons, lights, test, screen and clock, and alarms" width="400"><br><sub><b>Crystal</b></sub></td>
<td align="center"><img src="docs/images/home-glass-cockpit.png" alt="Glass Cockpit's Home page: dials for the axes, alarm lamps, the stick position, the stick's screen and the lights" width="400"><br><sub><b>Glass Cockpit</b></sub></td>
</tr>
<tr>
<td align="center"><img src="docs/images/home-navigator.png" alt="Navigator's Home page: rows for programming and for the stick and screen, beside a live column" width="400"><br><sub><b>Navigator</b></sub></td>
<td align="center"><img src="docs/images/home-hangar.png" alt="Hangar's Home page: the stick on stage beside the pressed button, the axes, lights and alarms" width="400"><br><sub><b>Hangar</b></sub></td>
</tr>
<tr>
<td align="center" colspan="2"><img src="docs/images/skin-military.png" alt="Military's Home page with the F-4 profile: the stick and throttle over the armament display and live tiles" width="400"><br><sub><b>Military, with the F-4 profile</b></sub></td>
</tr>
</table>

<sub>Each skin draws its own Home page. <a href="DETAILS.md#skins">See what each one shows.</a></sub>

</div>

## What you get

You own a great HOTAS, and now your Mac can make the most of it. X52 Pro brings your stick and throttle to life in
X-Plane 12: every button, every light and the little screen, set up the way you like to fly. It is free, open source,
and ready for your aircraft from the first flight. Here are 15 things to enjoy:

- **Up to six jobs per button**, with the three-position mode dial and the pinkie switch.
- **Any X-Plane command, dataref or keystroke** on a button, or import the buttons X-Plane already has on your stick.
- **Macros** that run several commands and keystrokes in a row, with waits between them.
- **Tap, hold and let go** can each do something different.
- **Live lights** that follow the sim: red while the parking brake is on, green when it is off.
- **Flashing alarms** for stall, unsafe gear, low fuel, overspeed, autopilot disconnect and more.
- **A cockpit panel on the stick's screen:** radios, transponder, autopilot and more, driven by the two wheels.
- **Your own screen pages** with live flight data, built in an editor with a live preview.
- **Ready-made profiles** for the aircraft that come with X-Plane 12, each with a printable map of the stick.
- **Eight skins**, from see-through glass to a hangar workbench and camouflage.
- **A live Home page** in every skin but Classic, showing what your stick is doing.
- **Military mode**, with a missile, cannon and bomb that flash when you fire them from the stick.
- **Program on a picture** of your stick and throttle, and find anything with Command-K.
- **Smooth, precise axes** with dead zones, curves and guided calibration.
- **Clutch safe mode:** explore your buttons by name without triggering anything.

## Install

1. **[Download](https://github.com/sbarrak/X52-HOTAS-for-Mac/releases/latest)** the disk image, open it and drag **X52 Pro** to **Applications**.
2. Open it. If macOS blocks it the first time: **System Settings > Privacy & Security > Open Anyway** (macOS 13 and 14: right-click, then **Open**).
3. In the setup window, check the X-Plane 12 folder and press **Install**: plugin, aircraft profiles and guides.
4. Restart X-Plane.

### On Windows

1. **[Download](https://github.com/sbarrak/X52-HOTAS-for-Mac/releases/tag/v2.1.3)** `X52-Pro-2.1.3-Setup.exe` and run it. The same installer serves Intel and AMD PCs and Windows 11 on ARM (Snapdragon), where it installs the app built for ARM. The app needs no administrator rights. If Windows says it protected your PC, choose **More info > Run anyway** (the program is not signed with a paid certificate).
2. The app opens. In the setup window, check the X-Plane 12 folder and press **Install**: plugin, aircraft profiles and guides.
3. **Optional, for the stick's screen and lights:** tick **Install the screen and lights driver** on the installer's last page and read the note below first. Buttons, axes and macros work without it; only the screen and lights stay off.
4. Restart X-Plane.

> [!WARNING]
> **The screen and lights step has been tried on one Windows 10 stick, where the screen and lights work.** An earlier user had lost the stick in Windows after adding libusb-win32's filter by hand ([issue #235](https://github.com/sbarrak/X52-HOTAS-for-Mac/issues/235)): the filter was registered but its driver file, `libusb0.sys`, was missing. The installer's step copies the files first, adds the filter to the X52 only, and takes it off again if Windows does not accept the stick.
>
> **What the step does:** it asks Windows for administrator rights, copies libusb-win32 1.4.0.2 (`libusb0.sys` and `libusb0.dll`) into Windows, adds the filter to the X52, and writes `install-driver.log` in the app's `driver` folder. Afterwards, unplug the stick and plug it in again (the step's window asks for this if Windows could not restart the stick by itself). It is off unless you tick it, and quiet updates never run it. Tell us how it went in the [issues](https://github.com/sbarrak/X52-HOTAS-for-Mac/issues).
>
> **Do not** add the filter by hand with libusb-win32's own tools (the zip's `install-filter` or its Filter Wizard) and do not use **Install all class filters**: the zip's tool adds the filter without its driver file, and class filters touch many other devices. Do **not** use **Zadig**: it replaces the joystick driver, so X-Plane loses every axis and button.
>
> **To undo it:** Start menu > **X52 Pro screen and lights driver > Remove the driver filter from the stick**, then unplug the stick and plug it back in. If Windows still does not recognise it, right-click it in **Device Manager**, choose **Uninstall device** and plug it in again.
>
> On Windows 11 on ARM, do not expect the screen and lights to work in X-Plane: libusb-win32 installs only its ARM library there, which the x64 plugin cannot load. The step is not offered there.

The app lives in the taskbar's notification area: click its icon to open the window, right-click it for the menu. To remove it, see [Uninstall on Windows](docs/install/uninstall-windows.txt).

**Updates** (from 2.1.0): when a new version is out, press **Update and restart**. The app installs it and opens setup to update the plugin, profiles and guides. Your own profiles, and guides or skins you edited, are never overwritten.

## Fly

- **Your aircraft is ready.** Each aircraft that comes with X-Plane 12 has a profile, and X-Plane picks it by itself.
- **Change a button** in the app, or in X-Plane under **Plugins > X52 Pro > Program buttons...**. The mode dial and the pinkie switch give a button up to six jobs.
- **Tell X-Plane to leave those buttons alone:** setup installs an X-Plane joystick profile with nothing assigned, "X52 - No assignments". In **Settings > Joystick**, choose it as the Active Profile (setup reminds you when it finishes). Or set only the buttons you program to *Do nothing*, and the main hat, the mouse nub, the stick and the throttle to *None*. If X-Plane still has the stick or throttle while the plugin drives them, the stick's screen blinks **X-PLANE ALSO HAS** until it is changed.
- **Switch profiles from the stick:** hold the clutch (i), push the main hat up or down, then right.

## A guide for every aircraft

Each of those aircraft also has a printable map of the stick. **Open guides** in the app shows them.

<div align="center">
<img src="docs/images/aircraft-guide.png" alt="First page of the Cessna Citation X button map: the throttle and joystick with every assignment" width="820">
</div>

<br>

<div align="center">

**[Read the details →](DETAILS.md)**

**About the Windows version:** it has been tested only in a Windows virtual machine (Windows 11 on ARM, in Parallels on a Mac). It has not yet been tested on a PC with Windows and X-Plane installed, or with a stick connected. If you try it, please [report](https://github.com/sbarrak/X52-HOTAS-for-Mac/issues) how it went.

[Manual](docs/manual/X52-Pro-Manual.docx) · [Profiles](profiles/README.md) · [Changelog](CHANGELOG.md) · [Uninstall](DETAILS.md#uninstall) · [Uninstall on Windows](docs/install/uninstall-windows.txt) · [Report a bug](https://github.com/sbarrak/X52-HOTAS-for-Mac/issues) · [Donate](https://paypal.me/sbarrak)

<sub>MIT License. Not affiliated with Laminar Research, Logitech or Saitek. X-Plane is a trademark of Laminar Research; Logitech, Saitek and X52 are trademarks of Logitech International S.A.</sub>

<sub>#x52 #x52pro #xplane #xplane12 #hotas #saitek #logitech #joystick #flightsim #macos #applesilicon</sub>

</div>
