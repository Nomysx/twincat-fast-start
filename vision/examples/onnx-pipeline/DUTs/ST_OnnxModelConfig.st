// Everything that describes one model and how images are prepared for it.
// The defaults fit Beckhoff's LemonModel.onnx sample, so the example runs
// before you have a model of your own. For your model, take the input values
// from OnnxCompatibilityCheck.exe or tools/vision/onnx_inspect.py, and the
// preprocessing values from your training code.
TYPE ST_OnnxModelConfig :
STRUCT
    // ---- Model file ----
    sModelFile      : STRING(255) := 'LemonModel.onnx';    // Relative to C:\Users\Public\TcVision\MlModels, or an absolute path
    tLoadTimeout    : TIME := T#20S;
    bTestOnLoad     : BOOL := TRUE;                         // Test run with the input shape below while loading

    // ---- Model input ----
    nInputWidth     : UDINT := 224;
    nInputHeight    : UDINT := 224;
    nInputChannels  : UDINT := 3;                           // 1 for gray models, 3 for color models
    eInputLayout    : ETcVnDataLayout := TCVN_DL_4D_NCHW;   // NCHW: PyTorch and most ONNX models, NHWC: TensorFlow / Keras

    // ---- Preprocessing, must match the training code exactly ----
    eBayerTransform : ETcVnColorSpaceTransform := TCVN_CST_BAYER_RG_TO_RGB;  // Only used for Bayer color cameras
    eColorOrder     : E_OnnxColorOrder := E_OnnxColorOrder.RGB;
    bUseRoi         : BOOL := FALSE;                        // Classify only a region of the camera image
    nRoiX           : UDINT := 0;
    nRoiY           : UDINT := 0;
    nRoiWidth       : UDINT := 640;
    nRoiHeight      : UDINT := 480;
    ePadding        : ETcVnPaddingMode := TCVN_PM_CROP_CENTER;   // NONE stretches, CROP_CENTER crops, LETTERBOX pads
    eInterpolation  : ETcVnInterpolationType := TCVN_IT_BILINEAR;
    fScale          : LREAL := 0.00392156862745098;         // 1/255: pixel values 0..255 become 0..1. Use 1.0 for 0..255 models.
    aMean           : TcVnVector4_LREAL := [0.485, 0.456, 0.406, 0.0];  // Subtracted per channel after scaling
    aStd            : TcVnVector4_LREAL := [0.229, 0.224, 0.225, 1.0];  // Divided per channel after that. Use 1.0 for no division.

    // ---- Postprocessing ----
    eOutputType     : E_OnnxOutputType := E_OnnxOutputType.CLASSIFICATION;
    bApplySoftMax   : BOOL := TRUE;                         // FALSE if the model already ends with a softmax layer
    nNumClasses     : UDINT := 3;                           // Must equal the number of model outputs
    aClassNames     : ARRAY[0..GVL_OnnxParam.cMaxClasses - 1] OF STRING(31) :=
                        ['Bad quality', 'Empty background', 'Good quality'];
    aClassVerdict   : ARRAY[0..GVL_OnnxParam.cMaxClasses - 1] OF E_OnnxVerdict :=
                        [E_OnnxVerdict.NOK, E_OnnxVerdict.NO_PART, E_OnnxVerdict.OK];
    fMinConfidence  : LREAL := 0.8;                         // Below this the verdict is UNSURE

    // For eOutputType = BINARY_SCORE. aClassNames[0] names the OK side, aClassNames[1] the NOK side.
    bApplySigmoid   : BOOL := TRUE;                         // FALSE if the model output is already 0..1
    fScoreThreshold : LREAL := 0.5;                         // Scores above this are NOK
    fUnsureBand     : LREAL := 0.1;                         // Scores within +/- this of the threshold are UNSURE
END_STRUCT
END_TYPE
