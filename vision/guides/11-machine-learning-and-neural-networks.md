# 11 Machine learning and neural networks

TwinCAT Vision has two separate toolsets for learned models, and it helps to know which one you need before you start:

| | Classic machine learning | Neural networks |
| --- | --- | --- |
| Product | TF7800 Machine Learning | TF7810 Neural Network |
| Model comes from | Created and trained in the PLC with `F_VN_Create*` functions | Trained anywhere you like (PyTorch, TensorFlow, ...), exported as ONNX, loaded into the PLC |
| Input | A short vector of features you compute yourself (area, mean color, texture values...) | The image itself, as a tensor |
| Typical use | Sorting parts by a few measured properties, color classes, spotting outliers in measured values | Surface defects, OK/NOK classification on appearance, segmentation, object detection |
| Training data | Tens to hundreds of samples | Usually hundreds to thousands of labeled images |
| Import of external models | Not supported | ONNX only |

If your plan is "train a network in Python and run it on the PLC", you want the neural network part. Read on from [Neural networks from ONNX](#neural-networks-from-onnx). The classic part is covered further down in [Classic machine learning](#classic-machine-learning).

## Licenses and requirements

| License (as shown in the reference) | Product | Covers |
| --- | --- | --- |
| TC3 Neural Network Realtime Inference | TF7810 | `F_VN_ExecuteNeuralNetwork*` and `F_VN_GetNeuralNetworkLayerNames*` |
| TC3 Machine Learning Realtime Inference | TF7800 | All `F_VN_Create*`, `Train*`, `Predict*` functions, feature scaling and transforms, and the texture features `F_VN_HaralickFeatures` and `F_VN_Granulometry` |
| TC3 Vision Base | TF7100 | Loading and saving models (`FB_VN_ReadNeuralNetwork`, `FB_VN_ReadMlModel`, `FB_VN_WriteMlModel`) and all tensor pre and post processing (`F_VN_ConvertDataLayout`, `F_VN_ReshapeImage`, `F_VN_SoftMax`, `F_VN_Sigmoid`, `F_VN_NonMaxSuppression`, `F_VN_Reduce`, `F_VN_ReduceArg`) |

TF7810 includes the licenses TF3800, TF3810 and TF7800, so with a neural network license the classic machine learning functions are available too.

Requirements for both:

- TwinCAT 3.1.4024.59 or later
- A 64-bit IPC or Embedded PC, at least performance class PL50 (for example a 4-core Intel Atom). More is better for neural networks.
- Classic machine learning came with TwinCAT Vision 4.0.4.8, neural networks with 4.0.6.5 (build 4024) and 5.6.5 (build 4026). Check your installed version in the Service Configuration under the VISION node.

As with all Vision licenses, TwinCAT determines what is needed while compiling, so the license appears once a function is actually used in the code.

---

## Neural networks from ONNX

### The whole path at a glance

1. **Train** the model in your usual framework, with a fixed input size.
2. **Export** it to ONNX.
3. **Check** it with Beckhoff's Neural Network Compatibility Check on a Windows PC.
4. **Copy** the `.onnx` file to the target IPC, into the ML model folder.
5. **Load** it once with `FB_VN_ReadNeuralNetwork`.
6. **Prepare** each camera image so it matches exactly what the model saw during training.
7. **Run** it with `F_VN_ExecuteNeuralNetwork`.
8. **Interpret** the raw output: softmax, arg max, thresholds, non-maximum suppression.
9. **Measure** the run time with real images, and tune.

The steps that go wrong most often are 2 (export settings) and 6 (preprocessing that differs from training). The sections below go through each step.

### 1. Train with deployment in mind

A few choices during training save a lot of trouble later:

- **Fixed input size.** Pick one input size, for example 224 x 224, and export with it. Dynamic shapes work but need extra testing (see below).
- **Small architectures first.** The model runs on a CPU core inside the real-time. Compact classification backbones in the ResNet18 or MobileNet class are a realistic start; very large models may not fit your cycle time at all.
- **Write down the preprocessing.** Input size, resize method, color order (RGB or BGR), value range (0 to 1 or 0 to 255), mean and standard deviation per channel, and channel layout. You will have to rebuild every one of these steps in the PLC.
- **Train with images from the real camera.** Same camera, lens, lighting and pixel format as on the machine. A model trained on phone photos rarely survives contact with an industrial camera.

### 2. Export to ONNX

**PyTorch.** For PyTorch 2.9 and newer, the default exporter produces a graph structure that TwinCAT Vision cannot process. Pass `dynamo=False` to use the older TorchScript based exporter:

```python
import torch

model = build_model()                       # your network
model.load_state_dict(torch.load("best.pt", map_location="cpu"))
model.eval()                                # important: freezes dropout and batch norm

dummy = torch.randn(1, 3, 224, 224)         # N, C, H, W with the training input size

torch.onnx.export(
    model,
    dummy,
    "classifier_v1.onnx",
    input_names=["input"],
    output_names=["logits"],
    dynamo=False,                           # required for PyTorch 2.9+
)
```

Giving the input and output layers readable names helps later, because some PLC functions select layers by name.

**TensorFlow / Keras.** Convert a saved model with the `tf2onnx` tool, for example `python -m tf2onnx.convert --saved-model model_dir --output classifier_v1.onnx`. Keras models usually expect NHWC layout (channels last), PyTorch models NCHW (channels first). This matters in step 6.

If the compatibility check later complains about the opset, export again with an older opset version (the `opset_version` argument in PyTorch, `--opset` in tf2onnx).

### 3. Check compatibility

Beckhoff provides the **Neural Network Compatibility Check** as a separate download, `TF7810_NeuralNetworkSupplements.zip`, on the Beckhoff website. It contains:

- `OnnxCompatibilityCheck.exe`, the actual checker
- `CheckModelCompatibility.ps1`, a PowerShell wrapper that asks for the model path
- `ONNX_Samples` with a sample model

Run it on your model before going anywhere near the PLC:

```powershell
.\OnnxCompatibilityCheck.exe classifier_v1.onnx
```

For a model with a dynamic input shape, pass the shape to test with, comma separated, and separate several inputs with semicolons:

```powershell
.\OnnxCompatibilityCheck.exe classifier_v1.onnx "1,3,224,224"
```

In the PowerShell wrapper, the same can be preset with `$modelPath` and `$inputShape` in its first lines. Given a folder instead of a file, it checks every model in it in alphabetical order.

The output tells you most of what you need for the PLC code:

- **Model inputs**: the number of inputs, then name and shape of each, for example `'input' [1, 3, 224, 224]`. For inputs with more than two dimensions it also prints the `ETcVnDataLayout` to convert to, for example `TCVN_DL_4D_NCHW`. This assumes a batch size of 1 and fewer channels than width or height.
- **Model outputs**: name and shape of each output, for example `'logits' [1, 3]` for a classifier with three classes.
- **dynamic** instead of a shape means the input size is not fixed in the file. Test it with an explicit shape as above.
- If the model cannot be executed, the tool tries to name the cause: an unsupported operator or data type, or an opset that is too new. When it names an operator, look at the layer before it as well; the reported one can be a follow-up error.

Write down the input name, shape and layout, and the output name and shape. They become constants in your PLC code.

The repository has a small offline helper for the same job: [tools/vision/onnx_inspect.py](../../tools/vision/onnx_inspect.py) prints inputs, outputs, opset and operators of a model and suggests the matching PLC constants. It does not replace Beckhoff's check, because only that one knows what TwinCAT Vision supports.

### 4. Put the file on the target

`FB_VN_ReadNeuralNetwork` reads the file through the Vision Service on the target. A relative path is resolved against the **Default ML-Model Directory** from the Service Configuration, which is `C:\Users\Public\TcVision\MlModels` unless you changed it. Absolute paths work too, up to 255 characters.

Two practical points:

- **Give each model version a new file name**, for example `classifier_v1.onnx`, `classifier_v2.onnx`. The Vision Service caches files it has read, so a changed file under an old name is not picked up. The alternative is switching off the File Content Cache in the Service Configuration (the service has to be stopped for that change), but versioned names are simpler and also tell you which model is running.
- **Exclude the folder from the write filter** on IPCs that use one, or models copied in the field are gone after a reboot.

### 5. Load the model

Load once, in the cycles after startup, and keep the interface pointer for as long as the model is used:

```iecst
VAR
    fbReadModel   : FB_VN_ReadNeuralNetwork;
    ipModel       : ITcVnNeuralNetwork;
    aTestShape    : TcVnArray33_UDINT := [4, 1, 3, 224, 224];   // dims, then N, C, H, W
    bLoadModel    : BOOL := TRUE;
    bModelReady   : BOOL;
    nLoadError    : UDINT;
END_VAR

IF bLoadModel THEN
    IF NOT fbReadModel.bBusy THEN
        FW_SafeRelease(ADR(ipModel));       // drop an old model before loading a new one
    END_IF
    fbReadModel(
        sFilePath           := 'classifier_v1.onnx',
        ipDestNeuralNetwork := ipModel,
        aInputShape         := aTestShape,
        bRead               := TRUE,
        nTimeout            := T#10S);
    IF NOT fbReadModel.bBusy THEN
        bModelReady := NOT fbReadModel.bError AND ipModel <> 0;
        nLoadError  := fbReadModel.nErrorId AND 16#FFF;
        fbReadModel(sFilePath := '', bRead := FALSE);
        bLoadModel  := FALSE;
    END_IF
END_IF
```

Things to know about `FB_VN_ReadNeuralNetwork`:

- It works asynchronously over several cycles, triggered by a rising edge on `bRead`. While `bBusy` is TRUE it ignores new commands.
- `aInputShape` is optional. When set, TwinCAT runs the model once with that input shape before handing it to the PLC, and returns `INCOMPATIBLE` if that fails. The first element is the number of dimensions, followed by the size of each dimension. Pass `0`, or set the first element to 0, to skip the test. The test is especially worth it for models with dynamic input shapes.
- Without `nTimeout` the default `VISION_ADS_TIMEOUT` applies. Large models can take longer to load, so set it explicitly.

| nErrorId AND 16#FFF | Meaning |
| --- | --- |
| 16#006 | Vision Service not reachable, usually not running ([07](07-troubleshooting.md#the-vision-service-is-offline)) |
| 16#700 | General error: file not found, path unreachable or not an ONNX file |
| 16#70B | Invalid parameter, typically the interface pointer |
| 16#70E | INCOMPATIBLE: the execution test with `aInputShape` failed |
| 16#719 | Timeout while loading |
| 16#745 | The function block's own timeout (`nTimeout`) expired |

To confirm the layer names from the PLC side, ask the model:

```iecst
VAR
    sInputNames  : STRING(255);
    sOutputNames : STRING(255);
END_VAR

hr := F_VN_GetNeuralNetworkLayerNamesExp_String(ipModel, sInputNames, 255, TCVN_LNT_INPUTS, hr);
hr := F_VN_GetNeuralNetworkLayerNamesExp_String(ipModel, sOutputNames, 255, TCVN_LNT_OUTPUTS, hr);
```

Several names come back separated by `;`. If the string is too short the function cuts it off and returns `S_FALSE`.

### 6. Prepare the input

`F_VN_ExecuteNeuralNetwork` does no preprocessing at all. The image you pass in must already be the tensor the model expects, in size, element type, value range and layout. Every difference from training costs accuracy, often without any error message: the model simply answers wrong.

**How Vision stores tensors.** A tensor is an ordinary `ITcVnImage`. A normal camera image is height x width with the channels interleaved per pixel, in `USINT` elements. A model input is usually `REAL` elements in NCHW or NHWC order. You convert step by step with the normal image functions and finish with a layout conversion.

A typical chain for an RGB classifier trained with PyTorch and ImageNet style normalization:

```iecst
// 1. Size: resize to the model input. LETTERBOX keeps the aspect ratio and pads,
//    CROP_CENTER keeps the aspect ratio and crops, NONE stretches.
hr := F_VN_ResizeImageExp(ipImageIn, ipTensor, 224, 224,
        TCVN_IT_BILINEAR, TCVN_PM_CROP_CENTER, aBlack, hr);

// 2. Element type and value range: USINT 0..255 to REAL 0..1
hr := F_VN_ConvertElementTypeExp(ipTensor, ipTensor, TCVN_ET_REAL, 1.0 / 255.0, 0, hr);

// 3. Normalization per channel: (x - mean) / std
hr := F_VN_SubtractVectorFromImage(ipTensor, aMean, ipTensor, hr);
hr := F_VN_DivideImageByVector(ipTensor, aStd, ipTensor, hr);

// 4. Layout: from Vision's default to what the model expects
hr := F_VN_ConvertDataLayout(ipTensor, ipTensor, TCVN_DL_DEFAULT, TCVN_DL_4D_NCHW, hr);
```

with `aMean := [0.485, 0.456, 0.406]` and `aStd := [0.229, 0.224, 0.225]` as `TcVnVector4_LREAL`, which are the ImageNet values most pretrained PyTorch models use. Use whatever your training code used.

Check each item against your training code:

| Item | What to check | PLC function |
| --- | --- | --- |
| Channels | Gray camera but RGB model, or the reverse | `F_VN_GetPixelFormat`, `F_VN_ConvertColorSpace` (for example `TCVN_CST_GRAY_TO_RGB`) |
| Bayer images | Must be converted first | `F_VN_ConvertColorSpace` with the Bayer transform of your camera |
| Color order | Vision delivers RGB. Models trained on images loaded with OpenCV often expect BGR. | `F_VN_ConvertColorSpace` with `TCVN_CST_RGB_TO_BGR` |
| Size and aspect | Same resize method as in training (stretch, crop or letterbox) | `F_VN_ResizeImageExp` |
| Region | If the model was trained on crops, crop the same region | `F_VN_SetRoi` or a copy of the region before resizing |
| Element type and range | 0..1 or 0..255 as `REAL` | `F_VN_ConvertElementTypeExp` |
| Normalization | Mean and standard deviation per channel | `F_VN_SubtractVectorFromImage`, `F_VN_DivideImageByVector` |
| Layout | NCHW (PyTorch) or NHWC (Keras), as printed by the compatibility check | `F_VN_ConvertDataLayout` |
| Other shapes | Flat vectors, sequences, extra dimensions | `F_VN_ReshapeImage` |

The data layouts in `ETcVnDataLayout` are hexadecimal codes where each digit stands for one dimension in its storage order:

| Constant | Value | Typical use |
| --- | --- | --- |
| `TCVN_DL_DEFAULT` | 0 | Let the function derive it from the number of dimensions of the source (0x12 for 2D, 0x123 for 3D, 0x1234 for 4D) |
| `TCVN_DL_2D_HW`, `TCVN_DL_2D_WH` | 0x12, 0x21 | Single channel 2D data |
| `TCVN_DL_3D_CHW`, `TCVN_DL_3D_HWC` | 0x123, 0x231 | Images without batch dimension |
| `TCVN_DL_4D_NCHW` | 0x1234 | PyTorch and most ONNX models |
| `TCVN_DL_4D_NHWC` | 0x1342 | TensorFlow / Keras |

`F_VN_ReshapeImage` changes the shape without moving data. It takes a single channel image and a `TcVnArray33_UDINT` with the number of dimensions first and then the size of each; one size may be 0 and is then calculated from the element count. Use it when a model wants, for example, a flat `[1, 1024]` vector.

**Verify the preprocessing once.** Take one image, run it through your Python preprocessing and model, and through the PLC chain. The outputs should agree to a few decimal places. If the top class agrees but the confidence is clearly different, a normalization or resize step differs. This one test catches more problems than anything else in this guide.

### 7. Run the model

Choose the execution function by how many inputs and outputs the model has:

| Function | Inputs | Outputs |
| --- | --- | --- |
| `F_VN_ExecuteNeuralNetwork` | 1 | 1 |
| `F_VN_ExecuteNeuralNetwork_SO` | 1 | 1 chosen by name (`sOutputName`) |
| `F_VN_ExecuteNeuralNetwork_MO` | 1 | Several, as a container of images. `ipOutputNames` selects them; 0 returns all unconnected outputs. |
| `F_VN_ExecuteNeuralNetwork_MI` | Several | 1 |
| `F_VN_ExecuteNeuralNetwork_MISO` | Several | 1 chosen by name |
| `F_VN_ExecuteNeuralNetwork_MIMO_String` | Several | Several, names given as one `;` separated string |

`F_VN_ExecuteNeuralNetwork_SingleLayerOutput` and `_MultiLayerOutput` also exist and do much the same as `_SO` and `_MO`.

For a single input, single output model:

```iecst
hr := F_VN_ExecuteNeuralNetwork(ipModel, ipTensor, ipOutput, hr);
```

For several inputs, pass a pointer to an array of tensors, the array size, and the input names in the same order, separated by `;`. The array size must equal the number of model inputs.

```iecst
VAR
    aInputs : ARRAY[0..1] OF ITcVnImage;
END_VAR

hr := F_VN_ExecuteNeuralNetwork_MI(
        ipNeuralNetwork := ipModel,
        pSrcImages      := ADR(aInputs),
        nSrcArraySize   := 2,
        sInputNames     := 'image;metadata',
        ipDestImage     := ipOutput,
        hrPrev          := hr);
```

The output is created for you as an image with the shape of the output layer. A classifier output `[1, 3]` becomes a single row with three `REAL` values. For multi-output variants, take the individual outputs out of the container with `F_VN_GetAt_ITcVnImage`.

All execution functions can split work across Vision job tasks, see [09](09-job-pool-and-job-tasks.md). For neural networks this is often where job tasks pay off most.

### 8. Interpret the output

What the numbers mean depends on the model. The common cases:

**Classification.** The output holds one score per class. If the model ends without softmax (the usual case when exported from a training setup that used cross entropy loss), apply it in the PLC, then take the maximum:

```iecst
hr := F_VN_SoftMax(ipOutput, ipOutput, TRUE, hr);            // TRUE flattens to a single row
hr := F_VN_MaxPixelValue(ipOutput, aMaxValue, aMaxPos, hr);
nClass      := aMaxPos[0];                                  // column = class index
fConfidence := aMaxValue[0];                                // 0..1 after softmax
```

Do not accept every answer. A minimum confidence (for example 0.8) and a separate "unsure" outcome that sends the part to manual inspection is much safer than forcing a decision.

**Multi-label classification or binary decisions.** Each output is an independent yes/no score. Apply `F_VN_Sigmoid` (or `F_VN_SigmoidExp` with shift and steepness) and threshold each value.

**Segmentation.** The output is a score map per class, typically `[1, C, H, W]`. To get the best class per pixel, rearrange it with `F_VN_ConvertDataLayout` so that the class scores become the channels of each pixel (from `TCVN_DL_4D_NCHW` to `TCVN_DL_4D_NHWC`), then use `F_VN_ReduceArg` along the channel dimension (`nDim := 2`, `eReduceType := TCVN_RT_REDUCE_MAX`). Check the shapes on the way with `F_VN_GetImageInfo`, because the details depend on the model. For a single class mask, apply `F_VN_Sigmoid` and threshold instead. Resize the result back to the camera image size to use it with the normal contour and blob functions.

**Object detection.** Detectors output raw box candidates whose format depends on the model family, so decoding is model specific. The usual approach in the PLC:

1. Copy the output tensor into a PLC array with `F_VN_ExportImage` (use `F_VN_GetImageInfo` for the size).
2. Loop over the candidates, convert each to a rectangle in image coordinates and a score, and skip low scores early.
3. Put the rectangles into a container of `TcVnRectangle_DINT` and the scores into a container of `REAL`.
4. Remove duplicates with `F_VN_NonMaxSuppression`, giving a score threshold and an overlap (IoU) threshold, both between 0 and 1. It returns the indices of the boxes to keep. `F_VN_NonMaxSuppressionExp` adds class indices, so boxes of different classes do not suppress each other, plus a limit on the number of results.

**Regression or anomaly scores.** Read the values directly with `F_VN_GetPixel` or `F_VN_ExportImage` and compare with limits you determined on good and bad parts.

`F_VN_Reduce` (sum, average, maximum, minimum along rows, columns or channels) and `F_VN_ReduceArg` (index of the maximum or minimum) cover most other reductions.

### 9. Run time and performance

- **Measure on the target**, with real images, over many cycles, and look at the maximum. The NeuralNetwork sample measures with `F_GetActualDcTime64` around the whole chain, the same way as shown in [09](09-job-pool-and-job-tasks.md#measuring-the-gain).
- **Put inference in its own task** with a cycle time that fits the measured worst case, on an isolated core, with floating point exceptions off.
- **Use job tasks** on spare isolated cores.
- **Reduce the work**: a smaller input size, a crop of the relevant region instead of the full image, or a smaller model. Halving width and height roughly quarters the work of most layers.
- **Release per-image tensors** after use (`FW_SafeRelease`), or reuse the same variables every cycle, so router memory does not grow.
- Keep the model pointer loaded. Loading takes far longer than running.

### Built-in neural networks

Some Vision functions already use neural networks internally, without any ONNX file from you:

- `F_VN_DetectCodesNeuralNetwork` finds 1D and 2D codes in an image before reading them, with models selected by `ETcVnCodeDetectionModel`. It needs the Code Reading license. See the [CodeDetection](../samples/Functions/CodeReading/CodeDetection/MAIN.st) sample.
- The OCR functions can use DNN based models, installed as a separate package.

### Troubleshooting neural networks

| Symptom | Likely cause |
| --- | --- |
| `bError` with 16#006 when loading | Vision Service not running |
| `bError` with 16#700 when loading | Wrong path, file not on the target, or not an ONNX file |
| `INCOMPATIBLE` when loading with `aInputShape` | The test shape does not match the model, or the model uses something TwinCAT does not support. Run the compatibility check. |
| Model loads but `F_VN_ExecuteNeuralNetwork` fails | Input tensor shape, element type or layout differs from the model input. Compare with the compatibility check output. |
| Model runs but answers are wrong or always the same class | Preprocessing differs from training: color order, normalization, value range, resize method or layout. Do the Python versus PLC comparison. |
| A new model file has no effect | Same file name as before and the Vision Service still has the old one cached. Use a new file name. |
| Exception or system stop during execution | Floating point exceptions enabled on the task or a job task |
| Cycle overruns | Inference slower than the cycle. Measure, move to its own task, reduce input size, add job tasks. |
| Router memory keeps dropping | Per-image tensors never released |
| Export with PyTorch 2.9+ fails the check | Exported with the new exporter. Export again with `dynamo=False`. |

A complete program that ties all of this together is in [examples/onnx-classifier](../examples/onnx-classifier/MAIN.st). For a real machine, [examples/onnx-pipeline](../examples/onnx-pipeline/README.md) splits the same chain into reusable function blocks with a configuration structure, machine signals, an HMI interface, a reject output and an image logger for retraining. Its README starts from an empty PC, so it also works as a first project. Beckhoff's own [NeuralNetwork](../samples/Functions/NeuralNetwork/NeuralNetwork/MAIN.st) sample does the same with the `LemonModel.onnx` sample model.

---

## Classic machine learning

Classic machine learning works on **samples**: short vectors of numbers that describe an object. You decide what goes into the vector, for example the area and roundness of a contour and its mean color. A set of samples is a **batch**. The models are created, trained and run entirely in the PLC.

### Model types

| Model | Classification | Anomaly detection | Regression | Clustering | Feature transformation |
| --- | --- | --- | --- | --- | --- |
| Boost Classifier | x | | | | |
| K-Means++ (KMPP) | | x | | x | |
| K-Nearest Neighbors (KNN) | x | x | x | | |
| Linde-Buzo-Gray (LBG) | | x | | x | |
| Linear Discriminant Analysis (LDA) | | | | | x |
| Normal Bayes Classifier (NBC) | x | x | | | |
| Principal Component Analysis (PCA) | | | | | x |
| Random Forest (RTrees) | x | | x | | |
| Simplified TopoART (STA) | x | x | x | x | |
| Support Vector Machine (SVM) | x | x | x | | |
| SVM with stochastic gradient descent (SVM-SGD) | x | | | | |

Classification and regression are **supervised**: every training sample needs a label (a class number or a target value). Anomaly detection and clustering are **unsupervised**: the model learns from the samples alone. LDA is supervised, PCA unsupervised.

For a first classifier, KNN is the easiest to get working and to understand. Anomaly detection with only good parts available (the common case in production) works with the models marked in that column, or with the novelty value that KNN, NBC and STA return alongside a classification.

### Workflow

1. **Define the result** you need: which classes, or which value, or simply "normal versus unusual".
2. **Collect samples** that cover everything that occurs in production, including variation in lighting and position. For supervised models, label each one. Keep some samples aside for a final test.
3. **Choose features.** Good features differ clearly between classes and do not repeat each other. Examples: contour area and perimeter, circularity, mean color (`F_VN_ImageAverage`), texture values (`F_VN_HaralickFeatures`, `F_VN_Granulometry`), or counts such as the number of holes. A feature transformation (PCA, LDA) can reduce many features to a few informative ones.
4. **Scale the features.** Features with large numbers (an area of 25000 pixels) otherwise drown out small ones (a roundness of 0.9). Compute scales from the training batch with `F_VN_GetFeatureScales` and apply them with `F_VN_FeatureScaling`.
5. **Create and train** the model with `F_VN_Create*` and `F_VN_TrainSample*` or `F_VN_TrainBatch`.
6. **Test** with the samples you kept aside.
7. **Save** the model and the scales, and load both on startup.

At runtime, every sample must go through exactly the same feature extraction and scaling as during training. Save the scaling container with `FB_VN_WriteContainer` next to the model; a model used with unscaled or differently scaled features gives nonsense without any error.

### In code

The shape of a KNN classifier, from feature vector to prediction:

```iecst
VAR
    ipModel    : ITcVnMlModel;
    ipSample   : ITcVnContainer;
    ipScales   : ITcVnContainer;
    aFeatures  : ARRAY[0..2] OF LREAL;
    nClass     : DINT;
    fNovelty   : REAL;
END_VAR

// Feature vector for one object
aFeatures[0] := fArea;
aFeatures[1] := fCircularity;
aFeatures[2] := fMeanGray;
hr := F_VN_CreateContainerFromArray(ADR(aFeatures), ipSample, ContainerType_Vector_LREAL, 3, hr);
hr := F_VN_FeatureScaling(ipSample, ipScales, ipSample, hr);

// Training: one labeled sample at a time
hr := F_VN_TrainSampleClass(ipModel, ipSample, nTeachClass, hr);

// Prediction, with a novelty value for "unlike anything seen in training"
hr := F_VN_PredictSampleClassExp(ipModel, ipSample, nClass, fNovelty, hr);
```

The model itself is created once with `F_VN_CreateKnnModel` (or another `F_VN_Create*` function), and `ipScales` comes from `F_VN_GetFeatureScales` over the training batch. The official samples show the complete flow, including collecting training data from images and switching between model types:

| Sample | Task |
| --- | --- |
| [ML_Classification](../samples/Functions/MachineLearning/ML_Classification/MAIN.st) | Classification with all classifier types, novelty threshold for unknown objects |
| [ML_Regression](../samples/Functions/MachineLearning/ML_Regression/MAIN.st) | Predicting a value |
| [ML_Clustering](../samples/Functions/MachineLearning/ML_Clustering/MAIN.st) | Grouping without labels |
| [ML_NoveltyDetection](../samples/Functions/MachineLearning/ML_NoveltyDetection/MAIN.st) | Detecting unusual objects from good samples only |
| [ML_FeaturePreprocessing](../samples/Functions/MachineLearning/ML_FeaturePreprocessing/MAIN.st) | Scaling, PCA and LDA, with visualization |

### Saving and loading

`FB_VN_WriteMlModel` and `FB_VN_ReadMlModel` save and load models in the same default folder as ONNX models, `C:\Users\Public\TcVision\MlModels`. Only models created with the `F_VN_Create*` functions can be saved and loaded this way. Models trained elsewhere cannot be imported into the classic functions; that is what the neural network path is for.

Some model types can be trained further at runtime, which lets a machine adapt to slow changes such as a new batch of material. If you do that, save the model regularly and keep the previous version, so a bad retraining can be undone.

## Related pages

| Source | Content |
| --- | --- |
| [Neural network reference](../reference/functions/neural-network.md) | All execution, pre and post processing functions |
| [Machine learning reference](../reference/functions/machine-learning.md) | All classic machine learning functions |
| [File access reference](../reference/function-blocks/file-access.md) | `FB_VN_ReadNeuralNetwork`, `FB_VN_ReadMlModel`, `FB_VN_WriteMlModel` |
| [Neural Network Compatibility Check](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/17469981707.html) | The checker tool and its output |
| [FB_VN_ReadNeuralNetwork](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/17609397771.html) | Loading, the execution test, caching |
| [Machine Learning](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/13849963915.html) | Concepts of the classic machine learning functions |

Back to the [Vision overview](../README.md)
