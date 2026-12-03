# 02 Installation and system setup

This assumes TwinCAT 3 itself is already installed. If not, start with [docs/01-install.md](../../docs/01-install.md).

## Install TwinCAT Vision

Close all Visual Studio and XAE Shell windows and put TwinCAT in config mode first.

**Build 4026 and newer.** Vision is a workload in the TwinCAT Package Manager. From an administrator PowerShell:

```powershell
tcpkg list TF7
```

```powershell
tcpkg install TF7xxx.Vision.XAE
```

`TF7xxx.Vision.XAE` is for engineering PCs. Target systems that only run the application need `TF7xxx.Vision.XAR`, which contains the Vision Service. The Package Manager UI does the same with a few clicks.

**Build 4024.** Run the `TF7xxx-Vision.exe` setup as administrator. Choose **Complete** on an engineering PC. On a pure runtime system only the Vision Service (TC3 Vision Service XAR) can be installed, so Complete is fine there too.

The Vision Service must be installed on every target that runs a Vision application, not only on the engineering PC.

## Licenses

Licenses are handled like any other TwinCAT function:

1. Open **SYSTEM > License** in the project.
2. On **Manage Licenses**, tick each Vision license you need, for example TC3 Vision Base and TC3 GigE Vision Connector.
3. On **Order Information (Runtime)** click **7 Days Trial License...**, type the code and confirm.
4. Restart TwinCAT.

[01 Overview](01-overview.md#which-license-each-function-group-needs) lists which license covers which functions.

## Real-time settings

Vision needs more from the real-time configuration than a normal PLC project. All of these are under **SYSTEM > Real-Time > Settings** and need an activation afterwards.

**Router memory.** Every image and container lives in the router memory, and a single camera image can be several megabytes. The default is far too small for Vision. Start with a few hundred megabytes and adjust once you know your image sizes and how many images you keep at once. On 4024 the maximum is 1024 MB. From 4026 the limit is set by the available RAM, and there is an additional Core Memory setting to check. The router memory is taken away from Windows, so do not give it 1 GB on a machine with less than 4 GB of RAM. The Settings tab shows configured, allocated and available memory. If available memory does not come back to the same value after a TwinCAT restart, your program is leaking images or containers.

**CPU cores.** Shared cores are fine for first tests. For a real application, run Vision on an isolated core so Windows cannot steal time in the middle of an image. Changing the core split needs a reboot of the target.

## Task settings

Open the PLC task under **SYSTEM > Tasks** and change two options that are easy to miss:

| Option | Setting for Vision | Why |
| --- | --- | --- |
| Floating point exceptions | Off | Some Vision functions raise floating point exceptions internally. With the option on they can stop the system. Only leave it on if motion or safety code runs in the same task, and then move Vision to its own task. |
| Watchdog stack | On | Required for `F_VN_StartRelWatchdog` and `F_VN_StartAbsWatchdog`. Without it watchdogs do nothing. |

If you use Vision job tasks for parallel processing, turn floating point exceptions off there too.

A new PLC project runs every 10 ms. Depending on image size and the algorithms you use, processing one image can take longer than that. Measure the execution time with real images (the task's Online tab shows it), then set the cycle time from the slowest case plus a margin. If machine control needs a faster cycle, put Vision in its own slower task.

Vision devices get their own tasks automatically when you create them. Leave their cycle times alone unless you have a specific reason.

## Network for GigE Vision cameras

GigE Vision cameras talk to the TwinCAT real-time Ethernet driver directly. Windows networking is not involved at runtime.

1. **Install the real-time Ethernet driver** on each port that will connect a camera: **TwinCAT > Show Realtime Ethernet Compatible Devices...**, select the adapter under Compatible devices and install. On a target without XAE, run `TcRteInstall.exe` from the TwinCAT `System` folder. The adapter must appear under "Installed and ready to use devices (realtime capable)".
2. **Give each camera its own port** if you can. Several cameras on one port work, but need extra IP stack configuration and careful bandwidth planning.
3. **Turn off other protocols** on camera ports in the Windows adapter properties, leaving only the TwinCAT Ethernet protocol. Other protocols can send packets that disturb image transfer. IPv4 only needs to stay on if the camera gets its address by DHCP or link-local during first setup.
4. **Set a fixed IP address** in the TwinCAT IP stack of the adapter: open the IP stack in the I/O tree, **Parameter (Init)** tab, expand **TcIoIpSettings**, set `IpAddress` and `SubnetMask`, and set `ManualSettings` to TRUE.
5. **Consider jumbo frames** for high resolution or high frame rate cameras. They need the TwinCAT Intel driver (TcI2xx for Gigabit, TcIXgbe for 10 Gigabit) on a compatible Intel controller such as I210, I219 or I226, and every device on the path must support them. The [Jumbo Frames](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/20988696459.html) and [Bandwidth management](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/22185723659.html) pages explain the numbers.

If you only want to try the software, skip all of this and use a File Source, which loads images from disk.

## Where Vision keeps its files

| What | Default folder |
| --- | --- |
| File Source images | `C:\Users\Public\TcVision\FileSources\<id>` |
| Recorded camera streams | `C:\Users\Public\TcVision\CameraStreams` |
| Images read or written by the PLC | `C:\Users\Public\TcVision\Images` |
| Containers | `C:\Users\Public\TcVision\Containers` |
| Machine learning models and ONNX files | `C:\Users\Public\TcVision\MlModels` |
| Calibration results | `C:\Users\Public\TcVision\CalibrationResults` |
| Individual calibration patterns (engineering PC) | `C:\Users\Public\TcVision\CalibrationPattern` |

On industrial PCs with a write filter, make sure these folders are excluded from it, or data will be lost on reboot.

Next: [03 Your first Vision application](03-first-application.md)
