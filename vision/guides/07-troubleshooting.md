# 07 Troubleshooting

Problems that come up most often with TwinCAT Vision, roughly in the order you meet them.

## The camera does not show up when searching

- The port has no TwinCAT real-time Ethernet driver. Check **TwinCAT > Show Realtime Ethernet Compatible Devices...** and install it on that adapter.
- No network device and IP stack exist for that port in the I/O tree yet. Creating the camera object offers to create them.
- The camera and the adapter are in different subnets. For first contact, let the camera fall back to a link-local address with IPv4 enabled on the adapter, then give both fixed addresses (see [02](02-installation-and-setup.md#network-for-gige-vision-cameras)).
- Another program, such as the camera maker's viewer, still holds the camera. Close it.
- TwinCAT is not in config mode.

## The state stays below ACQUIRING or jumps to ERROR

- `oidITcVnImageProvider` is not linked on the Symbol Initialization tab, or it points to a device that no longer exists. Rebuild, relink and activate.
- The license is missing or the trial expired. Check SYSTEM > License.
- The Vision Service is offline (see below). File Sources need it to start.
- Call `Reset()` in the ERROR state and `StartAcquisition()` again. Keep calling `StartAcquisition()` every cycle until it returns `S_OK`; one call is not enough because it returns `S_PENDING` while starting.

## The Vision Service is offline

The **Service Configuration** tab of the VISION node shows the connection state. If the service fails once, a TwinCAT restart usually brings it back. If it never starts after boot, register it again from an administrator prompt with TwinCAT in config mode:

```powershell
cd C:\TwinCAT\3.1\Components\Vision\TcVision
```

```powershell
.\TcVnService.exe /tc3serverreg
```

On build 4026 the folder is under `C:\Program Files (x86)\Beckhoff\TwinCAT\3.1\Components\Vision\TcVision`. With the Usermode Runtime the service has to be started by the runtime through its `StartManConfig.xml`; see [Using the TwinCAT 3 Usermode Runtime](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/18950049035.html).

## Images arrive with missing lines, or frames are dropped

Almost always bandwidth or network setup:

- Other protocols are still enabled on the camera port. Leave only the TwinCAT Ethernet protocol.
- Several cameras share one port and together exceed what it can carry. Lower the frame rate or packet rate, or use one port per camera.
- The packet size is larger than the path supports. Either configure jumbo frames on every device in the path, or reduce the camera's packet size.
- The device task cycle was changed. Return it to the default.

The [Bandwidth management](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/22185723659.html) and [Network diagnostics](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/19475982731.html) pages go into detail.

## The system stops with an exception in a Vision function

- **Floating point exceptions** is still enabled on the task. Turn it off for Vision tasks and their job tasks.
- A method was called on an interface pointer that is 0. Guard every method call with `<> 0` and `AND_THEN`, or use the `F_VN_` function instead. See [04](04-programming-model.md#interface-pointers).
- An interface pointer was copied with `:=` and one copy was released, leaving the other pointing to freed memory.

## Router memory runs out (NOMEMORY, 16#70A)

- The router memory is too small for your images. Increase it under SYSTEM > Real-Time > Settings.
- Your program leaks. Typical causes are interface pointers in `VAR` of functions or methods that are never released, or pointers overwritten with `:=` without releasing the old object first. Watch "Available" on the router memory display: if it keeps dropping while the program runs, something is not released.

## Exceed counter increases, cycle overruns

- Image processing takes longer than the task cycle. Measure with real images and set the cycle accordingly, or move Vision to its own slower task.
- Processing time depends on image content and occasionally spikes. Put watchdogs around content dependent functions ([04](04-programming-model.md#watchdogs)) and make sure **Watchdog stack** is enabled.
- Vision runs on a shared core and Windows load interferes. Use an isolated core.
- Process only a region of interest instead of the full image.

## Functions return INCOMPATIBLE (16#70E)

The input image does not match what the function expects. Usual suspects: a three channel image where gray is required (check with `F_VN_GetPixelFormat` and convert), a Bayer image that was never converted, or two images of different size passed to an arithmetic function. Images from a File Source that look gray may still have three channels.

## ADS Image Watch shows nothing

- The variable must be of type `ITcVnDisplayableImage`. Plain `ITcVnImage` variables are not listed.
- The displayable image is filled after the condition that checks for a new image, so it stays empty while no image arrives. Check `GetCurrentImage` first.
- The wrong target or PLC port is selected. Port 851 is the first PLC runtime.
- When the display size is smaller than the image, Image Watch scales it down in the real-time before transfer, so an image saved from Image Watch may not be full resolution. Use `FB_VN_WriteImage` to save originals.

## Code reading finds nothing

`S_FALSE` means the function ran correctly and found no code. Improve contrast and focus, make sure the code is large enough in pixels, restrict the search to an ROI, and try the `Exp` variants that expose more parameters. The [Result evaluation during Code Reading](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6917879563.html) page explains the result values.

## Asking Beckhoff for help

Beckhoff support will usually ask for a Support Information Report. The [Support Information Report](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/20992403851.html) page describes how to create one in XAE. Include the TwinCAT and Vision versions and, if possible, an image that shows the problem.

Next: [08 Camera calibration](08-camera-calibration.md)
