# ONNX inspection pipeline

A complete, modular PLC application that takes images from a camera, runs your own ONNX neural network on them in the TwinCAT real-time, and hands the result to the machine, an operator panel and anything else you connect.

```mermaid
flowchart LR
    CAM[Camera or File Source] --> SRC[FB_CameraSource]
    SRC --> INS[FB_OnnxInspection]
    subgraph INS[FB_OnnxInspection]
        PRE[Preprocessing] --> NN[ONNX model] --> POST[Postprocessing]
    end
    INS --> IO[GVL_OnnxIo<br/>machine signals]
    INS --> HMI[GVL_OnnxHmi<br/>HMI, OPC UA, ADS]
    INS --> REJ[FB_RejectSink<br/>reject pulse]
    INS --> LOG[FB_ImageLoggerSink<br/>images for retraining]
```

This README assumes you have never used TwinCAT. It goes from an empty PC to a running inspection, then shows how to put in your own model, build an HMI and connect the machine. If you already know TwinCAT, skip to [Use your own model](#11-use-your-own-model).

The defaults run Beckhoff's free lemon sample model (good lemon, bad lemon, empty background), so you see the whole chain working before you touch your own model.

## Contents

1. [What you need](#1-what-you-need)
2. [Words you will meet](#2-words-you-will-meet)
3. [Install TwinCAT and Vision](#3-install-twincat-and-vision)
4. [Get the sample model and images](#4-get-the-sample-model-and-images)
5. [Create the TwinCAT project](#5-create-the-twincat-project)
6. [Add an image source](#6-add-an-image-source)
7. [Create the PLC program](#7-create-the-plc-program)
8. [Link, activate and run](#8-link-activate-and-run)
9. [Watch it work](#9-watch-it-work)
10. [How the program is built](#10-how-the-program-is-built)
11. [Use your own model](#11-use-your-own-model)
12. [Build an operator panel](#12-build-an-operator-panel)
13. [Connect the machine](#13-connect-the-machine)
14. [Extend it](#14-extend-it)
15. [Troubleshooting](#15-troubleshooting)

## 1. What you need

- A Windows 10 or 11 PC with at least 8 GB of RAM. No PLC hardware is needed: TwinCAT runs the real-time on the PC itself.
- A free Beckhoff account for the downloads.
- About two hours for the first run.
- Optional: a GigE Vision or Beckhoff camera. Without one, a File Source plays images from disk and the program cannot tell the difference.
- Optional: Python, if you want to inspect ONNX files with [tools/vision/onnx_inspect.py](../../../tools/vision/onnx_inspect.py).

Licenses cost nothing during development. TwinCAT generates 7 day trial licenses as often as you need them (step 8).

## 2. Words you will meet

| Word | Meaning |
| --- | --- |
| XAE | The engineering environment, a Visual Studio based editor where you build the project. |
| Runtime (XAR) | The real-time part that executes the PLC program. On a development PC it runs next to Windows. |
| Config mode / Run mode | The runtime is either stopped and configurable (blue tray icon) or running (green). |
| Activate configuration | Sends the project to the runtime and restarts it. Needed after every change outside the PLC code. |
| PLC task | The timer that calls your program, for example every 50 ms. |
| POU | Program Organization Unit: a program, function block or function. |
| Function block (FB) | Code with its own memory, used as a variable (an "instance"). |
| DUT | Data Unit Type: your own enumerations and structures. |
| GVL | Global Variable List. |
| Interface | A list of methods that several function blocks promise to provide, so they can be swapped. |
| ADS | The protocol all TwinCAT parts talk over. HMI, Python and ADS Image Watch use it to read PLC variables. |
| AMS Net ID | The address of a TwinCAT system, like `5.12.34.56.1.1`. The local one is also reachable as `127.0.0.1.1.1`. |
| Port 851 | The ADS port of the first PLC. |
| Image Provider | The interface a camera or File Source offers to the PLC. |
| Symbol Initialization | The tab where you tell a PLC variable which Image Provider to use. |
| ONNX | An open file format for trained neural networks. PyTorch, TensorFlow and most other tools can export it. |
| Tensor | A block of numbers with several dimensions. The model's input is a tensor such as 1 x 3 x 224 x 224. |

## 3. Install TwinCAT and Vision

1. Install TwinCAT 3 and prepare Windows as described in [docs/01-install.md](../../../docs/01-install.md). Do the `win8settick.bat` step and reboot.
2. If activation later fails with a hypervisor message, Hyper-V, Memory Integrity or WSL2 is blocking the runtime. See [docs/troubleshooting.md](../../../docs/troubleshooting.md#runtime-will-not-start-hypervisor-detected).
3. Install TwinCAT Vision. On build 4026 and newer, close all XAE windows and run in an administrator PowerShell:

```powershell
tcpkg install TF7xxx.Vision.XAE
```

On build 4024, run the `TF7xxx-Vision.exe` setup with **Complete**. Details: [guide 02](../../guides/02-installation-and-setup.md#install-twincat-vision).

Neural network support is part of the Vision installation. It only needs its own license, which you add in step 8.

## 4. Get the sample model and images

1. Download the Beckhoff sample images: [TF7xxx_Sample_Images.zip](https://download.beckhoff.com/download/software/GitHub/TF7xxx/TF7xxx_Sample_Images.zip).
2. Unpack it, for example to `C:\TcVisionSamples`.
3. Open `Images\Functions\NeuralNetwork\TF7xxx_NeuralNetwork`. It contains `LemonModel.onnx` and the lemon images.
4. Copy `LemonModel.onnx` to `C:\Users\Public\TcVision\MlModels`. Create the folder if it does not exist yet.

That folder is the default model folder of the Vision Service, so the PLC can load the model by its file name alone. If the model is not in the images archive, it is also in `TF7810_NeuralNetworkSupplements.zip` from the Beckhoff download finder, in the `ONNX_Samples` folder.

## 5. Create the TwinCAT project

1. Start **TwinCAT XAE Shell** (or Visual Studio with TwinCAT).
2. **File > New > Project**, choose **TwinCAT XAE Project (XML format)**, name it `OnnxInspection`.
3. In the toolbar, check that the target says **&lt;Local&gt;**.
4. In Solution Explorer, double-click **SYSTEM > Real-Time**, open the **Settings** tab and raise the **router memory** to 512 MB. Images live in that memory and the default is far too small.
5. On the same page, give the real-time a core of its own if the dialog offers one (isolated core). For a first test the shared default is fine. More in [guide 02](../../guides/02-installation-and-setup.md#real-time-settings).

## 6. Add an image source

### Without a camera: File Source

1. Right-click **VISION** in Solution Explorer and choose **Add New Item**, then add a Vision application.
2. Right-click the new application, **Add New Item**, choose **File Source**.
3. Open the File Source and add the lemon images from step 4.
4. Leave it in streaming mode. It then delivers the images one after the other in a loop, like a camera.
5. Keep **Image Provider** enabled.

### With a camera

Do the same, but add a **GigE Vision Camera** or a **Beckhoff camera** instead of the File Source, and set exposure and pixel format in its Configuration Assistant. A color camera can deliver RGB or Bayer: the program handles both. See [guide 03](../../guides/03-first-application.md#1-create-the-vision-device) and [guide 10](../../guides/10-beckhoff-cameras.md).

The lemon model was trained on lemons on a plain background, so with a camera you will get meaningless results until you use your own model (section 11). The chain itself works with any image.

## 7. Create the PLC program

### 7.1 The PLC project

1. Right-click **PLC**, **Add New Item**, choose **Standard PLC Project**, name it `OnnxPlc`.
2. In the new project, right-click **References**, **Add Library**, and add `Tc3_Vision`, `Tc2_EtherCAT` and `Tc2_Utilities`. Type the name into the search box.
3. Open **SYSTEM > Tasks > PlcTask**:
   - Set the **cycle time** to 50 ms for now. Section 9 shows how to set it properly.
   - Untick **Floating point exceptions**. Vision functions need this.
   - Tick **Watchdog stack** if the option is there.

### 7.2 How the files map to TwinCAT objects

TwinCAT keeps each object in its own XML file, so you create the objects in XAE and paste the text from the `.st` files in this folder. A POU editor has two panes: declaration at the top, implementation at the bottom. In the files:

- Everything above `// ---- Implementation ----` goes into the declaration pane, everything below into the implementation pane. Do not paste the marker line itself.
- A line like `// ---- Method Run ----` starts a method. Create the method (right-click the function block, **Add > Method**), then paste the `METHOD` line and its `VAR` blocks into the declaration pane and the code that follows into the implementation pane. `METHOD PRIVATE` means: set the access specifier to PRIVATE in the dialog.
- DUTs and GVLs have one pane: paste the whole file.

### 7.3 Create the objects in this order

The order matters only so the build never meets a type it does not know yet.

| Order | File | Create it as |
| --- | --- | --- |
| 1 | [GVLs/GVL_OnnxParam.st](GVLs/GVL_OnnxParam.st) | GVLs folder: **Add > Global Variable List** |
| 2 | [DUTs/E_OnnxVerdict.st](DUTs/E_OnnxVerdict.st), [E_OnnxColorOrder](DUTs/E_OnnxColorOrder.st), [E_OnnxOutputType](DUTs/E_OnnxOutputType.st), [E_OnnxPipelineState](DUTs/E_OnnxPipelineState.st) | DUTs folder: **Add > DUT**, type **Enumeration** |
| 3 | [DUTs/ST_OnnxModelConfig.st](DUTs/ST_OnnxModelConfig.st), [ST_OnnxResult](DUTs/ST_OnnxResult.st), [ST_OnnxStatistics](DUTs/ST_OnnxStatistics.st), [ST_OnnxHmi](DUTs/ST_OnnxHmi.st) | **Add > DUT**, type **Structure** |
| 4 | [GVLs/GVL_OnnxHmi.st](GVLs/GVL_OnnxHmi.st), [GVL_OnnxIo](GVLs/GVL_OnnxIo.st) | **Add > Global Variable List** |
| 5 | [ITFs/I_OnnxPostprocessor.st](ITFs/I_OnnxPostprocessor.st), [I_OnnxResultSink](ITFs/I_OnnxResultSink.st) | Make an ITFs folder, **Add > Interface**, then **Add > Interface Method** for each method |
| 6 | [POUs/F_OnnxVerdictText.st](POUs/F_OnnxVerdictText.st) | POUs folder: **Add > POU**, type **Function**, return type `STRING(15)` |
| 7 | [FB_OnnxModel](POUs/FB_OnnxModel.st), [FB_OnnxPreprocessor](POUs/FB_OnnxPreprocessor.st) | **Add > POU**, type **Function Block** |
| 8 | [FB_ClassificationPost](POUs/FB_ClassificationPost.st), [FB_BinaryScorePost](POUs/FB_BinaryScorePost.st) | Function Block, tick **Implements** and choose `I_OnnxPostprocessor` |
| 9 | [FB_RejectSink](POUs/FB_RejectSink.st), [FB_ImageLoggerSink](POUs/FB_ImageLoggerSink.st) | Function Block, **Implements** `I_OnnxResultSink` |
| 10 | [FB_CameraSource](POUs/FB_CameraSource.st), [FB_OnnxInspection](POUs/FB_OnnxInspection.st) | Function Block |
| 11 | [POUs/F_OnnxDrawResult.st](POUs/F_OnnxDrawResult.st) | Function, return type `HRESULT` |
| 12 | [POUs/MAIN.st](POUs/MAIN.st) | Replace the contents of the existing `MAIN` |

With **Implements** ticked, TwinCAT creates the interface methods for you. Open each one and replace its contents with the text from the file.

`FB_exit` is a special method name: TwinCAT calls it when the function block is removed, for example on a download. It releases the images the block still holds, so memory does not leak.

### 7.4 Build

**Build > Build Solution**. The error list should show no errors. Warnings about unused variables are fine.

If there are errors, double-click each one. The most common causes are a missing library (step 7.1), an object created in the wrong order, or the implementation marker pasted into the code.

## 8. Link, activate and run

1. **Link the image source.** Double-click the PLC **instance** (the node `OnnxPlc Instance` under the PLC project, not the project itself), open the **Symbol Initialization** tab, find `MAIN.fbSource.fbCamera.oidITcVnImageProvider` and choose your File Source or camera in the **Value** column. This is the only connection between PLC and image source.
2. **Activate.** Click **Activate Configuration** in the toolbar and confirm the restart in run mode.
3. **Licenses.** On the first activation TwinCAT asks for licenses. Open **SYSTEM > License**, go to **Order Information (Runtime)** and click **7 Days Trial License**. You need TC3 Vision Base, TC3 Neural Network Realtime Inference and, with a camera, the connector license (TC3 GigE Vision Connector or the one for Beckhoff cameras). TwinCAT adds the needed licenses to the list by itself when it builds. Then activate again.
4. **Run.** Click **Login**, accept the download, then **Start** (F5).

## 9. Watch it work

### The image

Open **TwinCAT > Windows > ADS Image Watch**, choose the local target and port 851, and select `GVL_OnnxHmi.ipResultImage`. You see each lemon with the verdict, the class and the confidence written on it, green for OK, red for NOK, orange for UNSURE.

### The values

While logged in, open `GVL_OnnxHmi` and expand `stHmi`:

| Variable | What to expect |
| --- | --- |
| `eState` | `LOADING_MODEL` for a few seconds, then `READY` |
| `sModelInputs`, `sModelOutputs` | `input.1` and `367`, read back from the lemon model |
| `stResult.sClassName` | `Good quality`, `Bad quality` or `Empty background` |
| `stResult.fConfidence` | Between 0 and 1 |
| `stResult.fProcessingMs` | Time for one image |
| `stStatistics` | Counters per verdict and class, average and maximum time |

### Change things online

Double-click the **Prepared value** column of a variable, type a value, and press **Ctrl+F7** to write it. Try:

- `stHmi.stConfig.fMinConfidence := 0.99`. More results become UNSURE.
- `stHmi.bResetStatistics := TRUE`. Counters restart.
- `stHmi.bEnable := FALSE`. The inspection stops, `eState` shows `DISABLED`.

### Set the cycle time

Let it run for a few minutes and look at `stStatistics.fMaxMs`, the slowest image so far. Set the task cycle time to that value plus about 30 percent. If the task overruns (the PLC shows exceed counters on the task's Online tab), the cycle is too short. [Guide 09](../../guides/09-job-pool-and-job-tasks.md) shows how to spread the work over more CPU cores.

## 10. How the program is built

Every piece has one job, so you can replace a piece without touching the rest.

| Object | Job |
| --- | --- |
| `FB_CameraSource` | Talks to the camera or File Source. Streaming or triggered, with a trigger timeout. |
| `FB_OnnxModel` | Loads the ONNX file, tests it, reads back the layer names. Reloads on command. |
| `FB_OnnxPreprocessor` | Turns a camera image into exactly the tensor the model expects. |
| `I_OnnxPostprocessor` | Turns the raw model output into a verdict. |
| `FB_ClassificationPost` | For classifiers: softmax, best class, confidence, verdict per class. |
| `FB_BinaryScorePost` | For models with a single score: threshold with an unsure band. |
| `FB_OnnxInspection` | Runs the chain, keeps statistics, tells the result sinks. |
| `I_OnnxResultSink` | Anything that wants each result. |
| `FB_RejectSink` | Reject pulse for NOK, and optionally UNSURE and ERROR. |
| `FB_ImageLoggerSink` | Saves chosen images as PNG for retraining. |
| `F_OnnxDrawResult` | Writes the result onto the image. |
| `ST_OnnxModelConfig` | Everything about the model. A new model is a new configuration, not new code. |
| `GVL_OnnxHmi` | The single place an HMI, OPC UA or ADS client needs. |
| `GVL_OnnxIo` | The signals to and from the machine. |

### What happens to each image

1. `FB_CameraSource` reports `bNewImage`.
2. `FB_OnnxPreprocessor` decodes Bayer, sets the channel count and color order, cuts the region of interest, resizes, converts to REAL, scales, subtracts the mean, divides by the standard deviation and puts the channels in the order the model wants.
3. `F_VN_ExecuteNeuralNetwork` runs the model.
4. The chosen postprocessor reads the output and fills in `ST_OnnxResult`.
5. Statistics are updated, every registered sink gets `OnResult`, MAIN sets the outputs and draws the overlay.

### The verdicts

| Verdict | Meaning |
| --- | --- |
| `OK` | The winning class is mapped to OK and confident enough. |
| `NOK` | The winning class is mapped to NOK and confident enough. |
| `NO_PART` | The model sees no part (for the lemon model: empty background). |
| `UNSURE` | The best class is below `fMinConfidence`. Treat it as "a person should look at this". |
| `ERROR` | Something in the chain failed. `stResult.hrResult` holds the error code. |
| `SKIPPED` | No model loaded or inspection disabled. |

Which class gives which verdict is set per class in `aClassVerdict`, so a model with ten classes can still map them onto OK and NOK.

## 11. Use your own model

### 11.1 Export and check

1. Train with images from the real camera, at a fixed input size. Write down every preprocessing step of your training code.
2. Export to ONNX. For PyTorch 2.9 and newer pass `dynamo=False`. Code for PyTorch and Keras: [guide 11, step 2](../../guides/11-machine-learning-and-neural-networks.md#2-export-to-onnx).
3. Run Beckhoff's `OnnxCompatibilityCheck.exe` on it: [guide 11, step 3](../../guides/11-machine-learning-and-neural-networks.md#3-check-compatibility).
4. Optional: print the input and output shapes and the matching PLC values with

```powershell
python tools\vision\onnx_inspect.py my_model_v1.onnx
```

### 11.2 Copy it to the target

Copy the file to `C:\Users\Public\TcVision\MlModels` on the PC that runs TwinCAT. **Give every version a new file name** (`my_model_v1.onnx`, `my_model_v2.onnx`): the Vision Service caches model files, so a changed file with the same name may not be picked up.

### 11.3 Fill in the configuration

Everything goes into `GVL_OnnxHmi.stHmi.stConfig`. You can change it online, or change the defaults in [ST_OnnxModelConfig](DUTs/ST_OnnxModelConfig.st) so they survive a restart.

| Field | Take it from |
| --- | --- |
| `sModelFile` | The file name from 11.2 |
| `nInputWidth`, `nInputHeight`, `nInputChannels` | The input shape from the compatibility check |
| `eInputLayout` | `TCVN_DL_4D_NCHW` for PyTorch and most ONNX files, `TCVN_DL_4D_NHWC` for Keras |
| `eColorOrder` | `BGR` if training loaded images with OpenCV (`cv2.imread`), otherwise `RGB` |
| `ePadding` | How training made images square: stretch = `TCVN_PM_NONE`, center crop = `TCVN_PM_CROP_CENTER`, pad = `TCVN_PM_LETTERBOX` |
| `fScale`, `aMean`, `aStd` | The normalization of the training code, see the table below |
| `eOutputType` | `CLASSIFICATION` for one value per class, `BINARY_SCORE` for a single value |
| `bApplySoftMax`, `bApplySigmoid` | FALSE if the model already ends with that layer |
| `nNumClasses`, `aClassNames`, `aClassVerdict` | Your class list, in the order of the training labels |
| `fMinConfidence` | Start at 0.8, then tune with real parts |

Common normalizations:

| Training code | `fScale` | `aMean` | `aStd` |
| --- | --- | --- | --- |
| PyTorch with ImageNet normalization (`ToTensor` + `Normalize`) | 0.00392156862745098 | 0.485, 0.456, 0.406 | 0.229, 0.224, 0.225 |
| Values 0 to 1, nothing else | 0.00392156862745098 | 0, 0, 0 | 1, 1, 1 |
| Values -1 to 1 (Keras MobileNet `preprocess_input`) | 0.00784313725490196 | 1, 1, 1 | 1, 1, 1 |
| Raw 0 to 255 | 1.0 | 0, 0, 0 | 1, 1, 1 |

The fourth element of `aMean` and `aStd` is unused for three channel images; keep it at 0 and 1.

### 11.4 Load it

Set `GVL_OnnxHmi.stHmi.bReloadModel := TRUE`. No restart needed. Then check:

- `eState` becomes `READY`. If it shows `MODEL_ERROR`, look at `nModelErrorId` in [section 15](#15-troubleshooting).
- `sModelInputs` and `sModelOutputs` show the layer names of your model.
- `stResult.nScores` equals your number of classes.

### 11.5 Prove it matches training

The best test: take a handful of images, run them through your training code and through the PLC (File Source with the same images), and compare `stResult.aScores` with the Python output. They should agree to about two decimal places. If they do not, the preprocessing differs. Check color order first, then normalization, then padding.

### 11.6 Collect images for the next version

`FB_ImageLoggerSink` saves NOK and UNSURE images by default, to `C:\Users\Public\TcVision\Images`, with the verdict and class in the file name. Label them, add them to the training set, export a new version with a new file name, and reload. The UNSURE images are the most valuable ones: they are exactly where the model is weak.

## 12. Build an operator panel

All values an operator needs are in `GVL_OnnxHmi`. Commands (`bTrigger`, `bReloadModel`, `bResetStatistics`) are reset by the PLC, so a button only has to write TRUE.

### TwinCAT HMI

1. Install TwinCAT HMI (TF2000) engineering. Engineering and local testing need no paid license.
2. **File > New > Project**, choose **TwinCAT HMI Project**.
3. Add the Vision packages: right-click the HMI project, **Manage NuGet Packages**, choose the Beckhoff package source and install `Beckhoff.TwinCAT.HMI.Vision` and `Beckhoff.TwinCAT.HMI.Vision.Controls`. From HMI 1.14 they are also available through the TwinCAT Package Manager ("Beckhoff Offline Packages" source).
4. Connect the HMI server to the PLC: in the HMI configuration, under **Server > ADS**, set the runtime to your AMS Net ID (local: `127.0.0.1.1.1`) and port 851.
5. Connect the Vision extension: under **Server > TcHmiVision > General**, set the same AMS Net ID and port.
6. Map the symbols: in the HMI configuration window, browse to the PLC symbols, find `GVL_OnnxHmi.stHmi` and map it.
7. Build the page:
   - A **TcHmiVnImage** control with its **Image** attribute bound to `GVL_OnnxHmi.ipResultImage`. The Vision extension lists every displayable image of the PLC, so you pick it from a list.
   - Text blocks bound to `stHmi.stResult.sClassName`, `stResult.fConfidence`, `stStatistics.nOk`, `nNok`, `nUnsure`, `fAverageMs`.
   - Buttons that write TRUE to `stHmi.bTrigger`, `stHmi.bReloadModel` and `stHmi.bResetStatistics`.
   - A text box for `stHmi.stConfig.sModelFile` and a numeric input for `stHmi.stConfig.fMinConfidence`.
   - Check boxes for `stHmi.bTriggerMode`, `bSaveNokImages`, `bSaveUnsureImages`.
8. Start the HMI with the live view in the editor or in a browser.

Menu names move a little between HMI versions. The [TwinCAT HMI packages](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/8095367947.html) pages of the Vision manual have the current screens, including the [Image Watch control](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/11331063307.html).

### Other clients

- **OPC UA.** `stHmi` already carries `{attribute 'OPC.UA.DA' := '1'}`. With the TwinCAT OPC UA Server (TF6100) installed, it appears in the OPC UA address space, ready for SCADA systems and third party panels.
- **Python.** Read and write by name over ADS, for example a supervision dashboard or a script that swaps models at night. Setup: [docs/06-ads-python.md](../../../docs/06-ads-python.md).

```python
import pyads

plc = pyads.Connection("127.0.0.1.1.1", pyads.PORT_TC3PLC1)
with plc:
    print(plc.read_by_name("GVL_OnnxHmi.stHmi.stResult.sClassName", pyads.PLCTYPE_STRING))
    print(plc.read_by_name("GVL_OnnxHmi.stHmi.stResult.fConfidence", pyads.PLCTYPE_LREAL))
    plc.write_by_name("GVL_OnnxHmi.stHmi.stConfig.sModelFile", "my_model_v2.onnx", pyads.PLCTYPE_STRING)
    plc.write_by_name("GVL_OnnxHmi.stHmi.bReloadModel", True, pyads.PLCTYPE_BOOL)
```

Writes from outside go straight past your PLC logic. Only write the command and setting fields, never the outputs.

## 13. Connect the machine

`GVL_OnnxIo` holds the machine signals. Variables declared with `AT %I*` and `AT %Q*` show up in the I/O tree after a build and can be linked to EtherCAT terminals, to a fieldbus coupler or to another controller. Unlinked they do nothing, so the program also runs on a PC without I/O.

1. Switch to config mode, right-click **I/O > Devices**, **Scan**.
2. Build the PLC project.
3. Under the PLC instance in the I/O tree, right-click each variable, **Change Link**, and pick the terminal channel.
4. Activate the configuration.

| Signal | Direction | Behavior |
| --- | --- | --- |
| `bTriggerIn` | Input | Rising edge takes an image when `stHmi.bTriggerMode` is TRUE |
| `bReadyOut` | Output | Model loaded and camera delivering images |
| `bBusyOut` | Output | Triggered, image not processed yet |
| `bOkOut`, `bNokOut`, `bUnsureOut`, `bNoPartOut`, `bErrorOut` | Output | Result of the last image. Held until the next image, cleared by a new trigger |
| `bRejectOut` | Output | Timed pulse (`FB_RejectSink.tPulse`) for a reject gate |
| `nClassOut` | Output | Winning class index, -1 for none |
| `nImageIdOut` | Output | Changes with every result |

### A clean handshake with the machine PLC

1. Wait for `bReadyOut`.
2. Part in position: set `bTriggerIn`.
3. `bBusyOut` goes TRUE, the result outputs are cleared.
4. `bBusyOut` goes FALSE and `nImageIdOut` changes: the result outputs are valid now.
5. Reset `bTriggerIn` and move the part on.

For trigger mode, switch the image source to trigger mode as well (camera: `TriggerMode = On`, `TriggerSource = Software`; File Source: trigger mode in its settings), then set `stHmi.bTriggerMode := TRUE`. See [guide 05](../../guides/05-image-acquisition.md#triggered-acquisition). A hardware trigger wired straight to the camera works too: leave `bTriggerMode` FALSE and the program processes each image as it arrives.

## 14. Extend it

### Your own postprocessing

Models that do not fit the two built-in types (regression, several outputs, anomaly maps) get their own function block. Create a function block that implements `I_OnnxPostprocessor`:

```iecst
FUNCTION_BLOCK FB_FillLevelPost IMPLEMENTS I_OnnxPostprocessor
VAR_INPUT
    fMinLevel   : LREAL := 0.45;
    fMaxLevel   : LREAL := 0.55;
END_VAR

// ---- Method Evaluate ----
METHOD Evaluate : HRESULT
VAR_INPUT
    ipOutput    : ITcVnImage;
END_VAR
VAR_IN_OUT CONSTANT
    stConfig    : ST_OnnxModelConfig;
END_VAR
VAR_IN_OUT
    stResult    : ST_OnnxResult;
END_VAR
VAR
    hr          : HRESULT;
    ipValue     : ITcVnImage;
    aShape      : TcVnArray33_UDINT := [2, 1, 0];
    aValue      : TcVnVector4_LREAL;
END_VAR

hr := F_VN_ReshapeImage(ipOutput, ipValue, aShape, S_OK);
hr := F_VN_GetPixel(ipValue, aValue, 0, 0, hr);
IF SUCCEEDED(hr) THEN
    stResult.fConfidence := aValue[0];          // here: the predicted fill level
    stResult.nScores := 1;
    stResult.aScores[0] := LREAL_TO_REAL(aValue[0]);
    IF aValue[0] >= fMinLevel AND aValue[0] <= fMaxLevel THEN
        stResult.eVerdict := E_OnnxVerdict.OK;
    ELSE
        stResult.eVerdict := E_OnnxVerdict.NOK;
    END_IF
END_IF
FW_SafeRelease(ADR(ipValue));
Evaluate := hr;
```

Declare an instance in MAIN, pass it in and switch the output type:

```iecst
fbInspection(
    bEnable                 := GVL_OnnxHmi.stHmi.bEnable,
    bReloadModel            := GVL_OnnxHmi.stHmi.bReloadModel,
    ipCustomPostprocessor   := fbFillLevel,
    stConfig                := GVL_OnnxHmi.stHmi.stConfig);
```

and set `stConfig.eOutputType := E_OnnxOutputType.CUSTOM`.

### Your own result sink

Anything that should react to results implements `I_OnnxResultSink`: a counter per shift, a traffic light, a message to the machine log, a database writer, a second station waiting for this one. Register it once in MAIN next to the others:

```iecst
fbInspection.AddSink(fbShiftCounter);
```

`OnResult` is called once per image with the result and the original image. `Cyclic` is called every PLC cycle, for timers and function blocks that need several cycles. Up to `GVL_OnnxParam.cMaxSinks` sinks can be registered.

### Several cameras or models

Each station is one `FB_CameraSource` plus one `FB_OnnxInspection` with its own configuration. Give each its own `ST_OnnxHmi` in `GVL_OnnxHmi` (for example an array), copy the block of MAIN per station and link each `fbCamera.oidITcVnImageProvider` to its own camera. Two models on the same image work the same way: two inspections, both fed with `fbSource.Image()`.

### Keep the machine fast

The neural network can take tens of milliseconds. Do not let that slow the machine control:

- Put MAIN in its own PLC task with a slower cycle, and keep motion and machine logic in a fast task. Exchange data through GVLs.
- Give the Vision task an isolated core and add Vision job tasks on free cores, so `F_VN_ExecuteNeuralNetwork` runs in parallel: [guide 09](../../guides/09-job-pool-and-job-tasks.md).
- Use a region of interest (`bUseRoi`) when the part covers only part of the image. Less data to resize, and the model sees the part larger.

## 15. Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| Build errors about unknown types | A library is missing (step 7.1) or an object was created before the types it uses (step 7.3). |
| `MAIN.fbSource.fbCamera.oidITcVnImageProvider` is not on the Symbol Initialization tab | The build failed, or you opened the PLC project instead of the PLC instance. |
| `eCameraState` stays below `TCVN_CS_ACQUIRING` | The Image Provider is not linked, or the camera has a network problem. See [guide 05](../../guides/05-image-acquisition.md). |
| `eState` is `MODEL_ERROR`, `nModelErrorId` 16#700 | File not found or not an ONNX file. Check the name and that it is in `C:\Users\Public\TcVision\MlModels` on the PC that runs TwinCAT. |
| `nModelErrorId` 16#006 | The Vision Service is not running. See [guide 07](../../guides/07-troubleshooting.md#the-vision-service-is-offline). |
| `nModelErrorId` 16#70E | The test run with the input size failed. Input size or layout in `stConfig` does not match the model. Compare with the compatibility check. |
| `nModelErrorId` 16#719 or 16#745 | Loading took too long. Raise `tLoadTimeout` for large models. |
| Other model errors | Run `OnnxCompatibilityCheck.exe` on the file. The [error table in guide 11](../../guides/11-machine-learning-and-neural-networks.md#5-load-the-model) lists more codes. |
| A new model version does not seem to load | Same file name as before. Use a new name for each version. |
| Every result is `ERROR` | Look at `stResult.hrResult`. 16#70E (INCOMPATIBLE) means a mismatch between `stConfig` and the image or model: channel count, number of classes, a YUV pixel format, or a region of interest outside the image. |
| Results differ from the training notebook | Preprocessing differs. Check color order, normalization and padding, in that order (11.5). |
| Always the same class with high confidence | Often a wrong `fScale` (0..255 data into a 0..1 model) or a wrong layout. |
| Task overruns, exceed counter rises | Cycle time shorter than `stStatistics.fMaxMs`. Raise it, move Vision to its own task, or add job tasks. |
| PLC stops with a floating point exception | **Floating point exceptions** is still on for the task (step 7.1). |
| `nDropped` of the image logger rises | Images arrive faster than the disk writes them. Save fewer verdicts. |
| No image in ADS Image Watch | Wrong port (851) or wrong symbol. Pick `GVL_OnnxHmi.ipResultImage`. |
| Router memory warnings | Raise the router memory (step 5). If free memory shrinks over time, an image is not released somewhere in your own additions. |

The code follows the Tc3_Vision reference in this repository (manual version 2.6.0). If your library version reports an unknown function or a changed parameter, check that function's page in the [reference](../../reference/README.md).

## Related

- [guide 11](../../guides/11-machine-learning-and-neural-networks.md): the background to every step of this example
- [examples/onnx-classifier](../onnx-classifier/MAIN.st): the same idea in a single program, easier to read but harder to extend
- Beckhoff's [NeuralNetwork sample](../../samples/Functions/NeuralNetwork/NeuralNetwork/MAIN.st) with the lemon model
