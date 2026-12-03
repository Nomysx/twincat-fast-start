# 03 Your first Vision application

This builds the [part counter](../examples/part-counter/MAIN.st) example from scratch. It works with a real camera or with a File Source, so you can do it without hardware.

## 1. Create the Vision device

1. Put TwinCAT in config mode.
2. In Solution Explorer, right click **VISION** and add an application.
3. Right click the application and choose **Add new item...**.
4. Pick the device type:
   - **File Source** if you have no camera. After creating it, open it and add a few image files. BMP is the safest format because it is lossless.
   - **GigE Vision Camera** or **Beckhoff camera** if a camera is connected. The dialog asks for a network device; create one on the port the camera is plugged into (only ports with the real-time Ethernet driver are offered). Then search for the camera and select it.
5. Keep the **Image Provider** option enabled. It is the interface the PLC uses. The ADS Communicator is only needed if you want to record camera streams.

For a camera, use the configuration assistant on the camera object to set exposure, pixel format and trigger mode before going further. The live preview there is the quickest way to get a usable image.

## 2. Create the PLC project

1. Add a standard PLC project.
2. In the PLC project's **References**, add the library **Tc3_Vision**.
3. On the PLC task, turn off **Floating point exceptions** and turn on **Watchdog stack** (see [02](02-installation-and-setup.md#task-settings)).
4. Replace `MAIN` with [examples/part-counter/MAIN.st](../examples/part-counter/MAIN.st). Everything above the `// ---- Implementation ----` line goes in the declaration pane, the rest in the implementation pane.
5. Build. There should be no errors.

## 3. Link the function block to the device

The PLC function block does not find the camera by itself. You connect them once in the project:

1. After a successful build, double click the PLC **instance** (the node under the PLC project, not the project itself).
2. Open the **Symbol Initialization** tab.
3. Find `MAIN.fbCamera.oidITcVnImageProvider` and select your device's Image Provider in the **Value** drop down.

If the tab is missing, the build failed or `fbCamera` is not declared yet.

## 4. Activate and run

1. Activate the configuration and confirm the restart in run mode. Generate trial licenses if asked.
2. Log in to the PLC and start it.
3. Open **TwinCAT > Windows > ADS Image Watch**, pick the local target and port 851, and select `MAIN.ipImageResDisp`.

You should see the image with green outlines and the part count in the corner. `MAIN.nPartCount` holds the count for the rest of your program.

Tune `fThreshold` and `fMinArea` online until the count is right for your images. With a File Source, the images loop, so you can watch the effect on all of them.

## What the program does

The example is short on purpose, but every Vision program you write will have the same structure:

**A state machine around the device.** `GetState()` returns where the camera is in its start-up sequence. The program calls `StartAcquisition()` until the device is streaming, `GetCurrentImage()` while it is, and `Reset()` on error. See [05 Image acquisition](05-image-acquisition.md).

**A chain of `F_VN_` calls sharing one `hr`.** Every Vision function takes the previous result as its last argument and does nothing if that result is already an error. You write the processing as a straight list of calls and check `hr` once at the end. See [04 Programming model](04-programming-model.md#hresult-and-the-hrprev-chain).

**A watchdog around the expensive part.** Contour search time depends on the image content. The watchdog stops it if it runs over budget, so the task cannot overrun. `nProcessed` tells you whether the result is complete.

**Display at the end.** Images are moved into `ITcVnDisplayableImage` variables for ADS Image Watch as the last step, after all processing.

## Where to go next

- The official [FirstSteps](../samples/FirstSteps/FirstSteps/MAIN.st) sample is the minimal version: acquisition and display, nothing else.
- [06 Cookbook](06-cookbook.md) maps common inspection tasks to functions and samples.
- To run your own neural network on the images, follow the [ONNX inspection pipeline](../examples/onnx-pipeline/README.md) example.
- To react to a part arriving instead of processing a stream, switch the camera to triggered mode. See [05 Image acquisition](05-image-acquisition.md#triggered-acquisition).

Next: [04 Programming model](04-programming-model.md)
