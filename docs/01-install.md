# 01 Installation and licensing

TwinCAT 3 has two parts. XAE (eXtended Automation Engineering) is the development environment where you write and build code. XAR (eXtended Automation Runtime) is the real-time runtime that executes it. On a development PC you normally install both, which lets you run your PLC program locally without any Beckhoff hardware.

## 1. Get the installer

Downloads are free from the Beckhoff website, but you need a (free) Beckhoff account. Search the download finder for "TwinCAT 3 engineering".

There are two installation routes depending on the build:

**Build 4026 and newer** use the TwinCAT Package Manager. You install the package manager first, then select the "TwinCAT Standard" workload (engineering plus runtime). The package manager can integrate TwinCAT into an existing Visual Studio 2022 installation or install the standalone TwinCAT XAE Shell.

**Build 4024** uses a single full setup executable. It installs the engineering, the runtime and the TwinCAT XAE Shell in one go. If you already have a supported Visual Studio version, the installer will offer to integrate into it as well.

For a new setup with no existing projects to maintain, 4026 is the sensible choice. If you need to open projects from an existing machine, match the build that machine uses. A project saved in a newer build can be hard to open in an older one.

## 2. Install

Run the installer as administrator and accept the defaults unless you have a reason not to. A reboot is required at the end. Install paths differ by build:

| Build | Default install folder |
| --- | --- |
| 4024 | `C:\TwinCAT\3.1` |
| 4026 | `C:\Program Files (x86)\Beckhoff\TwinCAT\3.1` |

## 3. Prepare Windows to run the local runtime

To run the PLC on your development PC, Windows has to allow TwinCAT to take over the system timer. Open a command prompt as administrator and run `win8settick.bat` from the `System` folder of your install, then reboot:

```powershell
& "C:\TwinCAT\3.1\System\win8settick.bat"
```

For 4026, use the path under `C:\Program Files (x86)\Beckhoff\TwinCAT\3.1\System\` instead.

You only need to do this once per PC.

### Hyper-V and virtualization based security

The runtime needs direct access to the CPU. On many builds it will refuse to start while Hyper-V, Virtualization Based Security or Memory Integrity (Core Isolation) is active. These are enabled by default on a lot of new Windows 11 machines, and also by WSL2 and Docker Desktop.

If activation fails with a hypervisor related message, see [Troubleshooting](troubleshooting.md#runtime-will-not-start-hypervisor-detected). Engineering work (writing and building code) is not affected, only running it locally.

## 4. Activate a trial license

TwinCAT itself is free to use for engineering. Running code requires runtime licenses, but for development you can generate a 7 day trial license as often as you like.

1. Open your project (see [02 Your first PLC project](02-first-project.md)).
2. In Solution Explorer, expand **SYSTEM** and double click **License**.
3. On the **Order Information (Runtime)** tab, click **7 Days Trial License...**
4. Type the characters shown in the dialog and confirm.
5. Activate the configuration again.

When the trial runs out, repeat the same steps. Trial licenses are only for development. A machine that ships to a customer needs real licenses, usually on a Beckhoff IPC that comes with them, or on a license dongle.

## 5. Check the installation

Look in the Windows system tray for the TwinCAT icon. Its color tells you the runtime mode:

| Icon color | Meaning |
| --- | --- |
| Blue | Config mode. You can scan hardware and activate configurations. |
| Green | Run mode. The PLC is executing. |
| Red | Stopped. |

If the icon is there and you can switch to config mode, you are ready for the next step.

Next: [02 Your first PLC project](02-first-project.md)
