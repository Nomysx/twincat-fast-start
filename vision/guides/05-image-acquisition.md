# 05 Image acquisition and triggering

## Choosing the function block

| Function block | Connects to | Use it when |
| --- | --- | --- |
| `FB_VN_SimpleCameraControl` | Camera or File Source | You only need start, stop, trigger and get image. Swapping a camera for a File Source needs no code change, which is handy for testing. |
| `FB_VN_GevCameraControl` | GigE Vision camera | You need full control from the PLC: explicit initialize, open and close steps, the image queue, image timestamps, undistorted images and calibration data. |
| `FB_VN_FileSourceControl` | File Source | You need File Source specific features such as loading a specific file by name. |

`FB_VN_ReadImage` and `FB_VN_WriteImage` load and save single image files from the PLC without a File Source device. Camera features such as exposure or gain can be changed at runtime with the register access blocks (`FB_VN_ReadRegister_*`, `FB_VN_WriteRegister_*`). The full method lists are in the [image acquisition](../reference/function-blocks/image-acquisition.md) and [file access](../reference/function-blocks/file-access.md) reference pages.

Every instance must be linked to its device through `oidITcVnImageProvider` on the Symbol Initialization tab, see [03](03-first-application.md#3-link-the-function-block-to-the-device).

## The device state machine

Each device has a state of type `ETcVnCameraState`:

| State | Value | Meaning |
| --- | --- | --- |
| TCVN_CS_ERROR | -1 | Something failed. Call `Reset()`. |
| TCVN_CS_INITIAL | 0 | Start state |
| TCVN_CS_INITIALIZING / INITIALIZED | 1 / 2 | Connecting to the device |
| TCVN_CS_OPENING / OPENED | 3 / 4 | Device open, not acquiring |
| TCVN_CS_STARTACQUISITION | 5 | Acquisition starting |
| TCVN_CS_ACQUIRING | 6 | Images can be fetched |
| TCVN_CS_STOPACQUISITION | 7 | Acquisition stopping |
| TCVN_CS_RESETTINGFEATURES | 8 | Camera features being reset |
| TCVN_CS_TRIGGERING | 9 | A software trigger is being sent |
| TCVN_CS_CLOSING | 10 | Closing the connection |

You do not need to walk through these one by one. Calling `StartAcquisition()` repeatedly drives the device from INITIAL to ACQUIRING. It returns `S_PENDING` while it is still on the way and `S_OK` when done. The usual pattern is a `CASE` on `GetState()`:

```iecst
eState := fbCamera.GetState();

CASE eState OF
    TCVN_CS_ERROR:
        hr := fbCamera.Reset();

    TCVN_CS_ACQUIRING:
        hr := fbCamera.GetCurrentImage(ipImageIn);
        IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
            // new image: process it
        END_IF
ELSE
    hr := fbCamera.StartAcquisition();
END_CASE
```

`GetCurrentImage` returns success with `ipImageIn = 0` when no new image has arrived since the last call. Always check both.

## Continuous acquisition

The camera streams at its configured frame rate and the PLC takes whatever image is newest. Camera features, set in the configuration assistant (GenICam standard names):

```
AcquisitionMode = Continuous
TriggerSelector = AcquisitionStart
TriggerMode     = Off
```

Good for monitoring, live display and anything where you do not need one image per part. If processing is slower than the frame rate, images are skipped.

## Triggered acquisition

For inspection you usually want exactly one image per part, taken when the part is in position. Leave the camera acquiring and trigger single frames:

```
AcquisitionMode = Continuous
TriggerSelector = FrameStart
TriggerMode     = On
TriggerSource   = Line1        (hardware trigger on an input line)
TriggerSource   = Software     (trigger from the PLC)
```

Because the camera stays in ACQUIRING, there is no need to start acquisition before every image.

**Software trigger from the PLC.** Call `TriggerImage()` while in ACQUIRING, then poll `GetCurrentImage()` until an image arrives:

```iecst
TCVN_CS_ACQUIRING:
    IF bTakeImage THEN
        hr := fbCamera.TriggerImage();
        IF SUCCEEDED(hr) THEN
            bTakeImage := FALSE;
            bWaiting := TRUE;
        END_IF
    ELSIF bWaiting THEN
        hr := fbCamera.GetCurrentImage(ipImageIn);
        IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
            bWaiting := FALSE;
            // process the image
        END_IF
    END_IF
```

Add a timeout on `bWaiting` so a lost trigger does not stall the machine.

**Hardware trigger.** A sensor or the motion controller pulses the camera's trigger input directly. This gives the most accurate timing because no PLC cycle is involved. The PLC just keeps calling `GetCurrentImage()` and processes whatever arrives. If you need to match images to part positions, `FB_VN_GevCameraControl.GetCurrentImageWithTimestamps()` returns the image together with its timestamps.

Two other modes exist: **SingleFrame** (one image per `AcquisitionStart`) and **MultiFrame** (a fixed number of images per start). They are less common. The [Image acquisition and trigger](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6309749003.html) pages describe them.

Feature names differ between camera makers. Check the camera manual when a name above does not exist. Settings made in the Configuration Assistant are lost when the camera restarts unless you store them as Initialization Commands, see [10](10-beckhoff-cameras.md#initialization-commands).

## File Source

A File Source loads images from disk into the real-time, so you can develop and test without a camera. It works with the same function blocks as a camera.

- **Streaming mode** delivers the next image every cycle of a configured interval, like a streaming camera.
- **Trigger mode** delivers an image when the PLC calls `TriggerImage()`. With `FB_VN_FileSourceControl` you can also request a specific file with `TriggerImageByName()`.

Use lossless formats (BMP or PNG). JPEG compression changes pixel values and can hide or create defects. Images that look gray may still be saved with three channels, so check `F_VN_GetPixelFormat` before converting.

A File Source is meant for individual images. To replay a recorded camera stream, use the Record/Playback feature of the camera object instead.

## Pixel formats

Cameras often send packed or Bayer formats to save bandwidth. Packed formats are unpacked automatically in `GetCurrentImage()`. Bayer images must be converted with `F_VN_ConvertColorSpace` (for example `TCVN_CST_BAYER_RG_TO_RGB`) right after acquisition, before any other processing. This matters most for functions that interpolate, such as lens distortion correction, rotation and calibration.

## Related samples

| Sample | Shows |
| --- | --- |
| [FirstSteps](../samples/FirstSteps/FirstSteps/MAIN.st) | Minimal continuous acquisition |
| [TriggerByName](../samples/FunctionBlocks/ImageAcquisition/TriggerByName/MAIN.st) | File Source in trigger mode, loading files by name |
| [ReadWriteRegister](../samples/FunctionBlocks/CameraRegisterAccess/ReadWriteRegister/MAIN.st) | Reading and writing camera registers from the PLC |
| [RepeatedImageLoading](../samples/FunctionBlocks/FileAccess/RepeatedImageLoading/MAIN.st) | Loading image files with `FB_VN_ReadImage` |
| [WriteImageToFile](../samples/FunctionBlocks/FileAccess/WriteImageToFile/MAIN.st) | Saving images from the PLC |

Next: [06 Cookbook](06-cookbook.md)
