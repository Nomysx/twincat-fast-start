# 10 Beckhoff cameras

Beckhoff sells its own industrial cameras for TwinCAT Vision. They are GigE Vision cameras, so technically they work like any other GigE Vision camera. The differences are in licensing, in the camera object you use in XAE, and in a few things that are easier because camera, software and support come from one place.

Most of this guide applies to every GigE Vision camera in TwinCAT, because the configuration tools are the same. Where something is specific to Beckhoff cameras, it says so.

## The hardware

The Beckhoff Vision portfolio includes:

- **Area scan cameras** such as the VCS2000 series: GigE Vision cameras with 2.5 Gbit/s, C-mount lenses, in monochrome, color and polarization versions, and with protected housings for harsh environments. Example: [VCS2000-0500](https://www.beckhoff.com/en-us/products/vision/cameras/vcs2000-area-scan-cameras-2-5-gbit-s/vcs2000-0500.html), 5 megapixels, monochrome.
- **Vision units** such as the VUI2000 series, which combine camera, illumination and a focusable lens in one housing. Example: [VUI2000-0208](https://www.beckhoff.com/en-us/products/vision/units/vui2000/vui2000-0208.html).
- Lenses and illumination as accessories.

Sensor, resolution, frame rate, interface and power data are on each product page and change as the range grows, so they are not copied here. Two choices matter for the software side:

- **Monochrome for measuring, color only when you need color.** Color models deliver Bayer images that must be converted before processing, and the interpolation costs resolution. See [05](05-image-acquisition.md#pixel-formats) and [08](08-camera-calibration.md#image-requirements).
- **Polarization models** pair with the polarized image functions `F_VN_AngleAndDegreeOfLinearPolarization` and `F_VN_PolarizedImageGlareReduction`, which help with glare on shiny parts. See the [polarized image reference](../reference/functions/polarized-image.md).

## Licenses for the camera connection

The camera connection needs its own license, separate from the image processing library.

| License | Cameras | Notes |
| --- | --- | --- |
| TF7000 GigE Vision Connector | 2 | Base license, works for GigE Vision cameras of any make, including Beckhoff |
| TF7001 / TF7002 / TF7003 | +2 / +4 / +8 | Extensions to TF7000. They can be combined up to 2+2+4+8 = 16 cameras. |
| TF7020 Beckhoff Camera Connector | up to 64 | Beckhoff cameras only. Cameras from other makers cannot be used with it. |

For a machine with only Beckhoff cameras, TF7020 covers up to 64 of them with one license, so you do not have to stack extensions. As soon as a camera from another maker is involved, you need TF7000 (plus extensions) for it.

The Beckhoff Camera Connector and the Beckhoff camera object were added in TwinCAT Vision 4.0.5.10 on build 4024 and 5.5.10 on build 4026. Older versions only have the GigE Vision camera object.

TwinCAT works out the required licenses when it compiles the project. After adding a license, an **Activate Configuration** is needed; an online change does not pick it up.

## Beckhoff camera object versus GigE Vision camera object

Under an application in the VISION node you can add either a **GigE Vision Camera** or a **Beckhoff camera**. Both work identically, with the same tabs, assistants and PLC function blocks. The Beckhoff camera object only differs in two points:

- Only Beckhoff cameras can be linked to it. The manufacturer filter in the Camera Initialization Assistant is always on and cannot be switched off.
- The check is repeated when the connection is established, so the Configuration Assistant and run mode refuse a camera from another maker.

Use the Beckhoff camera object for Beckhoff cameras. Under the TF700x licenses a Beckhoff camera can also run in a plain GigE Vision camera object, since those licenses cover GigE Vision cameras of any make.

## Creating the camera

The target must be in config mode, the camera connected, and the TwinCAT real-time Ethernet driver installed on its port ([02](02-installation-and-setup.md#network-for-gige-vision-cameras)).

1. Select the application under the VISION node, right-click, **Add New Item...**.
2. Choose **Beckhoff camera**, give it a name, and check the options:
   - **Image Provider** is the interface to the PLC function blocks. Keep it.
   - **Ads Communicator** is only needed to record camera streams on the Record/Playback tab. If you will never record, switch it off; that also removes its extra task.
3. Select or create the network device for the port. Only one network device with one IP stack may exist per physical port. **New...** lists the ports with the real-time driver installed and creates device and IP stack.
4. If the port has no IPv4 address yet, TwinCAT offers to assign a fixed one. Do so.
5. In the Camera Initialization Assistant, click **Discover Devices**, select the camera and confirm.

TwinCAT then reads the GenApi description file from the camera, which describes all of its parameters, and builds the configuration tree from it. To link the object to another physical camera later, right-click it and choose **Choose Target Camera**.

**Set Ip Address for Device** in the same assistant forces a new IP address on the camera for the current session only. It is not stored in the camera. For a lasting address, either give the camera a persistent IP in its GigE Vision settings or use Force IP in the Initialization Commands (see below).

## The Configuration Assistant

Double-click the camera object and open the **Configuration Assistant**. **Start Acquisition** shows the live image while you change settings.

The tree has three groups:

- **TcCOM Parameters**: how TwinCAT talks to the camera (timeouts, packet size and so on), see [TcCOM parameters](#tccom-parameters-worth-knowing).
- **GigE Vision**: standard information about the camera and its IP configuration.
- **Camera Features**: everything the camera offers according to its GenApi file, named after the GenICam Standard Features Naming Convention where the maker follows it.

The visibility filter offers **Beginner**, **Expert** and **Guru** as defined by the camera, **All** for every feature including hidden ones, and **Common**. Common is a short list of the features most people need (exposure, gain, pixel format, trigger and so on). You can add or remove features in it; the list is saved with the project.

Values you change locally are marked orange until written to the camera:

| Button | Effect |
| --- | --- |
| Write Value | Writes one changed feature |
| Write Local Changes | Writes all orange features |
| Revert Local Changes | Discards changes not yet written |
| Read Camera Parameters | Reloads all values from the camera |

Typical settings to make here are the pixel format, exposure time, gain, region of interest, frame rate and the trigger setup from [05](05-image-acquisition.md). Some features depend on each other. Changing the pixel format, for example, can make the camera reset its region of interest.

## Initialization Commands

A GigE Vision camera starts with its factory settings after every power cycle. Everything you set in the Configuration Assistant is gone after a restart unless it is written again. The **Initialization Commands** do that: a stored list of feature values that TwinCAT writes to the camera when it initializes it. They are comparable to the startup list of an EtherCAT device.

The alternative is a **UserSet**, a parameter set stored inside the camera that it can load on startup. Not every camera has UserSets, which is why TwinCAT offers Initialization Commands for all of them. You can also combine both: the Initialization Commands can select and load a UserSet.

### Creating them

On the **Initialization Commands** tab:

1. Check what the list contains. It has three groups:
   - **ForceIP**: send a Force IP command on initialization, using `CameraIPAddress` from the Image Acquisition module. The command is addressed to the camera's MAC address, so after replacing the camera you must create the Initialization Commands again. Off by default.
   - **UserSet**: load the selected UserSet in the camera. Off by default.
   - **Camera Features**: the feature values themselves, filtered by **All** (every writable feature) or **Common**. On by default. Tick or untick individual features.
2. Click **Create and test the selected Initialization Commands**. TwinCAT writes the commands to the camera, reads them back and compares.
3. Review the result. **Warnings** mean the camera changed a value after it was written; check that the result is still what you want. **Errors** mean a value could not be written; **Create anyway** stores the list without those features. **Fatal** errors are timeouts with no answer from the camera, and must be fixed first.
4. Save the project.

The status window shows an **Iteration** count. 1 means everything was accepted at the first attempt. If it regularly needs more than two, switch off `EnableConcatenatedCommands` in the Image Acquisition module.

**Order matters.** Features are written in the order of the list. A common problem is the region of interest: if the offsets are written before width and height, the camera may reject the offset because the full width does not leave room for it, and then reset the region. Move `Width` and `Height` above `OffsetX` and `OffsetY` with the arrow buttons. When a feature must be written twice, copy it with **Copy element** and place the copy further down.

### When they are applied

The `InitializationAutoMode` parameter of the Image Acquisition module decides when the camera is initialized:

| Mode | Behavior |
| --- | --- |
| `AUTOINIT_SO` | During startup of the TcCOM object. Startup time is limited, so with Initialization Commands this usually falls back to the next mode. |
| `AUTOINIT_AFTER_SO` | Default. The camera is initialized when the PLC first opens it, for example with `StartAcquisition()` or `OpenCamera()`. |
| `NO_AUTOINIT` | Only when the PLC calls `FB_VN_GevCameraControl.InitializeCamera()`. For full control over when initialization happens. |

`InitializationTimeout` (default 2000 ms) limits how long the transfer may take. Cameras with long command lists may need more.

## TcCOM parameters worth knowing

The camera object has three TcCOM modules. Most parameters can stay at their defaults; change them only to fix a real connection problem, and reload the objects afterwards.

| Module | Parameter | Default | When to touch it |
| --- | --- | --- | --- |
| Image Acquisition | `CameraIPAddress` | | Used by Force IP. Recreate the Initialization Commands after changing it. |
| Image Acquisition | `InitializationAutoMode` | `AUTOINIT_AFTER_SO` | See above |
| Image Acquisition | `InitializationTimeout` | 2000 ms | Long Initialization Command lists |
| Image Acquisition | `EnableConcatenatedCommands` | On | Switch off if a camera misbehaves when several commands are sent together |
| GVCP | `TransmissionTimeout` | 600 ms | Control channel timeouts. Keep it below `HeartbeatRate`. |
| GVCP | `MaxTimeouts` | 3 | Control channel timeouts |
| GVCP | `HeartbeatRate` | 1000 ms | Rarely. Many cameras drop the connection after a few seconds without heartbeat. |
| GVSP | `MaxPacketSize` | 1500 bytes | Raise for jumbo frames (up to 9000 with a suitable driver) |
| GVSP | `MinPacketDelay` | 0 | Raise to spread packets out when several cameras share a port |
| GVSP | `BlockTimeout` | 5000 µs | Raise if images time out while packets still arrive |
| GVSP | `MaxResendRequests` | 1 | Raise on a network that loses packets now and then |

If GVCP timeouts happen while creating Initialization Commands, the **ADS Communication Timeout** in the assistant settings should be at least `TransmissionTimeout` times `MaxTimeouts`.

## Record and playback

The **Record/Playback** tab records a camera stream into a `.tcs` file together with the image timestamps, and plays it back into the PLC later. Unlike a File Source, playback reproduces the real timing and the raw pixel format of the camera. That makes it the right tool for testing at your desk with images from the machine.

- Recording needs a live camera, the Ads Communicator module, and a camera that writes valid timestamps into its image headers.
- Recording and playback cannot run at the same time. Playback switches the object into simulation mode.
- Use an SSD and at least 8 GB of RAM. On slower storage, reduce the frame rate with the **Image Offset** parameter.
- Switch between recording and simulation only from this tab. Do not activate or deactivate the camera TcCOM objects by hand, because the tab also rewires links in the background.
- Streams are stored in `C:\Users\Public\TcVision\CameraStreams` by default.

## Diagnostics

When images go missing or the connection drops, work from the network up:

1. **RT Ethernet adapter**, **Statistics** tab: are frames sent and received, are there errors? **Recv Utilization** above about 98% means the port is overloaded, typically with several cameras on one port.
2. **IP stack**, **Parameter (Online)** tab: error counters by category.
3. **GVCP module** of the camera, **Parameter (Online)**: the control channel (heartbeat, register access, commands). Only the two `nSuccess` counters should increase. Timeouts here point to the GVCP parameters above.
4. **GVSP module**, **Parameter (Online)**: the image data. Only `nSuccess` and `nCompletedBlocks` should increase. Rising `nResendRequests` are an early warning even while images still arrive. For block timeouts, raise `BlockTimeout`. `nBlockIdOverflows` counting up is normal.

If the counters do not explain it, a Wireshark capture of the camera port is the next step. The bandwidth and network notes in [07](07-troubleshooting.md#images-arrive-with-missing-lines-or-frames-are-dropped) cover the usual causes.

## Keeping versions consistent

The camera TcCOM objects and the `Tc3_Vision` library must have the same version, and that version must match the installed Vision Service and engineering extensions. Mixing versions is not supported.

- Check and change the TcCOM versions under **SYSTEM > TcCOM Objects > Project Objects**: select the version, right-click an object ID and choose **Reload TMI/TMC Description(s) with changed version**.
- Check the effective `Tc3_Vision` version in the library properties of the PLC project.
- The official samples repository has a script `SetTcCOMModuleVersion.ps1` that sets the version in all sample projects at once.
- After updating Vision on the engineering PC, avoid an online change to a target with an older version. Interface pointers to images and containers can clash between versions.

## Replacing a camera in the field

A short checklist for swapping a broken camera on a running machine:

1. Same model, or at least the same sensor and pixel format, so the PLC program and the Initialization Commands still fit.
2. Give the new camera the old IP address (persistent IP), or use Force IP. With Force IP, create the Initialization Commands again, because they contain the MAC address of the old camera.
3. With TF7020, the new camera must be a Beckhoff camera; the Beckhoff camera object refuses anything else.
4. Create and test the Initialization Commands, activate the configuration.
5. Recalibrate. A new camera has a slightly different sensor position, so at least the extrinsics change, and the intrinsics too if the lens was moved to the new camera. See [08](08-camera-calibration.md).

## Related pages

| Source | Content |
| --- | --- |
| [Beckhoff Camera objects](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/16815403275.html) | The Beckhoff camera object |
| [Licensing model](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/5751572875.html) | All Vision licenses |
| [Creating a GigE Vision camera](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/5480580107.html) | The creation dialogs with screenshots |
| [Camera configuration samples](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/4958251787.html) | Common feature settings (trigger, binning, exposure) |
| [Initialization Commands](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6199141643.html) | Configuration, creation and troubleshooting |
| [TcCOM parameters](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6137522187.html) | All module parameters |
| [Record/Playback](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6112688907.html) | Recording and playing back streams |
| [Camera communication](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/11127871883.html) | The diagnostic counters |
| [Image acquisition reference](../reference/function-blocks/image-acquisition.md) | `FB_VN_GevCameraControl` and `FB_VN_SimpleCameraControl` methods |

Next: [11 Machine learning and neural networks](11-machine-learning-and-neural-networks.md)
