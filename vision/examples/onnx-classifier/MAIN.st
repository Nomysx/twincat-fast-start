// ONNX image classifier
//
// Loads an image classification model exported to ONNX, runs it on every
// image from a camera or File Source, and reports the class, the confidence
// and the inference time to the rest of the machine. Results below a minimum
// confidence are reported as "unsure" instead of being forced into a class.
//
// The preprocessing matches a typical PyTorch classifier: RGB input resized
// to 224 x 224, values scaled to 0..1, normalized with the ImageNet mean and
// standard deviation, NCHW layout. Change the settings below to match your
// own training code exactly. See guide 11, step 6.
//
// Before running:
//   - Libraries: Tc3_Vision, Tc2_EtherCAT (F_GetActualDcTime64) and
//     Tc2_Utilities (LREAL_TO_FMTSTR).
//   - Licenses: TC3 Vision Base and TC3 Neural Network Realtime Inference.
//   - Check the model with OnnxCompatibilityCheck.exe, then copy it to
//     C:\Users\Public\TcVision\MlModels on the target (or set sModelFile to
//     an absolute path). Use a new file name for every model version.
//   - On the PLC task and on any Vision job tasks: turn OFF
//     "Floating point exceptions".
//   - Build, then link MAIN.fbCamera.oidITcVnImageProvider to the Image
//     Provider of your camera or File Source on the Symbol Initialization tab.
//   - Set bLoadModel to TRUE online to load a new model without a restart.
PROGRAM MAIN
VAR CONSTANT
    cInputWidth     : UDINT := 224;                 // Model input size, from the compatibility check
    cInputHeight    : UDINT := 224;
    cInputChannels  : UDINT := 3;
    cNumClasses     : UDINT := 3;                   // Number of values in the model output
END_VAR
VAR
    // Model
    sModelFile      : STRING(255) := 'classifier_v1.onnx';
    fbReadModel     : FB_VN_ReadNeuralNetwork;
    ipModel         : ITcVnNeuralNetwork;
    aTestShape      : TcVnArray33_UDINT := [4, 1, 3, 224, 224];   // Dimensions, then N, C, H, W
    bLoadModel      : BOOL := TRUE;                 // Rising edge loads sModelFile
    bModelReady     : BOOL;
    nModelError     : UDINT;                        // nErrorId AND 16#FFF of the last load
    sInputNames     : STRING(255);                  // Read back from the model, for checking
    sOutputNames    : STRING(255);

    // Preprocessing, must match training
    aMean           : TcVnVector4_LREAL := [0.485, 0.456, 0.406, 0];
    aStd            : TcVnVector4_LREAL := [0.229, 0.224, 0.225, 1];
    fScale          : LREAL := 1.0 / 255.0;         // USINT 0..255 to REAL 0..1
    ePadding        : ETcVnPaddingMode := TCVN_PM_CROP_CENTER;
    eInterpolation  : ETcVnInterpolationType := TCVN_IT_BILINEAR;
    bModelWantsBgr  : BOOL := FALSE;                // TRUE if the training images were loaded with OpenCV
    aPadColor       : TcVnVector4_LREAL := [0, 0, 0, 0];

    // Acquisition
    fbCamera        : FB_VN_SimpleCameraControl;
    eCameraState    : ETcVnCameraState;
    hr              : HRESULT;
    hrLastError     : HRESULT;

    // Images and tensors
    ipImageIn       : ITcVnImage;
    ipImageColor    : ITcVnImage;
    ipTensor        : ITcVnImage;
    ipOutput        : ITcVnImage;
    ipImageInDisp   : ITcVnDisplayableImage;        // Open this one in ADS Image Watch
    stPixelFormat   : TcVnPixelFormat;

    // Results
    aClassNames     : ARRAY[0..cNumClasses - 1] OF STRING(40) := ['Good', 'Defect', 'Empty'];
    fMinConfidence  : LREAL := 0.8;
    aMaxValue       : TcVnVector4_LREAL;
    aMaxPos         : TcVnPoint2_DINT;
    nClass          : DINT := -1;                   // -1 while no valid result exists
    fConfidence     : LREAL;
    bResultValid    : BOOL;                         // The chain ran without error for the last image
    bUnsure         : BOOL;                         // Valid, but below fMinConfidence
    nImageCount     : UDINT;
    sText           : STRING(80);
    aWhite          : TcVnVector4_LREAL := [255, 255, 255, 0];
    aBlack          : TcVnVector4_LREAL := [0, 0, 0, 0];

    // Timing
    tStart          : T_DCTIME64;
    tStop           : T_DCTIME64;
    fInferenceMs    : LREAL;                        // Preprocessing, inference and postprocessing
    fMaxInferenceMs : LREAL;                        // Worst case since start, size the task cycle by this
END_VAR

// ---- Implementation ----

// 1. Load the model. FB_VN_ReadNeuralNetwork works over several cycles.
IF bLoadModel THEN
    IF NOT fbReadModel.bBusy THEN
        bModelReady := FALSE;
        FW_SafeRelease(ADR(ipModel));
    END_IF

    fbReadModel(
        sFilePath           := sModelFile,
        ipDestNeuralNetwork := ipModel,
        aInputShape         := aTestShape,          // Test run before the model is handed over
        bRead               := TRUE,
        nTimeout            := T#10S);

    IF NOT fbReadModel.bBusy THEN
        bModelReady := NOT fbReadModel.bError AND ipModel <> 0;
        nModelError := fbReadModel.nErrorId AND 16#FFF;
        fbReadModel(sFilePath := '', bRead := FALSE);
        bLoadModel := FALSE;

        IF bModelReady THEN
            hr := F_VN_GetNeuralNetworkLayerNamesExp_String(ipModel, sInputNames, 255, TCVN_LNT_INPUTS, S_OK);
            hr := F_VN_GetNeuralNetworkLayerNamesExp_String(ipModel, sOutputNames, 255, TCVN_LNT_OUTPUTS, hr);
        END_IF
    END_IF
END_IF

// 2. Acquisition
eCameraState := fbCamera.GetState();

CASE eCameraState OF
    TCVN_CS_ERROR:
        hr := fbCamera.Reset();

    TCVN_CS_ACQUIRING:
        hr := fbCamera.GetCurrentImage(ipImageIn);

        IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
            nImageCount := nImageCount + 1;

            IF bModelReady THEN
                tStart := F_GetActualDcTime64();

                // 3. Bring the image to three channels in the color order of the model.
                //    Bayer and other encoded formats must be converted here as well.
                hr := F_VN_GetPixelFormat(ipImageIn, stPixelFormat, hr);
                IF stPixelFormat.ePixelEncoding <> TCVN_PE_NONE THEN
                    hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;   // Add the Bayer conversion of your camera here
                ELSIF stPixelFormat.nChannels = 1 THEN
                    hr := F_VN_ConvertColorSpace(ipImageIn, ipImageColor, TCVN_CST_GRAY_TO_RGB, hr);
                ELSIF bModelWantsBgr THEN
                    hr := F_VN_ConvertColorSpace(ipImageIn, ipImageColor, TCVN_CST_RGB_TO_BGR, hr);
                ELSE
                    hr := F_VN_CopyImage(ipImageIn, ipImageColor, hr);
                END_IF

                // 4. Preprocessing into the input tensor
                hr := F_VN_ResizeImageExp(ipImageColor, ipTensor, cInputWidth, cInputHeight,
                        eInterpolation, ePadding, aPadColor, hr);
                hr := F_VN_ConvertElementTypeExp(ipTensor, ipTensor, TCVN_ET_REAL, fScale, 0, hr);
                hr := F_VN_SubtractVectorFromImage(ipTensor, aMean, ipTensor, hr);
                hr := F_VN_DivideImageByVector(ipTensor, aStd, ipTensor, hr);
                hr := F_VN_ConvertDataLayout(ipTensor, ipTensor, TCVN_DL_DEFAULT, TCVN_DL_4D_NCHW, hr);

                // 5. Inference
                hr := F_VN_ExecuteNeuralNetwork(ipModel, ipTensor, ipOutput, hr);

                // 6. Scores to probabilities, then the best class.
                //    Leave out the softmax if the model already ends with one.
                hr := F_VN_SoftMax(ipOutput, ipOutput, TRUE, hr);
                hr := F_VN_MaxPixelValue(ipOutput, aMaxValue, aMaxPos, hr);

                tStop := F_GetActualDcTime64();
                fInferenceMs := ULINT_TO_LREAL(tStop - tStart) / 1000000.0;
                fMaxInferenceMs := MAX(fMaxInferenceMs, fInferenceMs);

                // 7. Results
                bResultValid := SUCCEEDED(hr) AND aMaxPos[0] >= 0 AND aMaxPos[0] < UDINT_TO_DINT(cNumClasses);
                IF bResultValid THEN
                    fConfidence := aMaxValue[0];
                    bUnsure := fConfidence < fMinConfidence;
                    nClass := aMaxPos[0];
                    IF bUnsure THEN
                        sText := CONCAT('Unsure: ', LREAL_TO_FMTSTR(fConfidence, 2, FALSE));
                    ELSE
                        sText := CONCAT(CONCAT(aClassNames[nClass], ' '), LREAL_TO_FMTSTR(fConfidence, 2, FALSE));
                    END_IF
                ELSE
                    nClass := -1;
                    fConfidence := 0;
                    bUnsure := FALSE;
                    hrLastError := hr;
                    sText := 'Inference failed';
                END_IF

                hr := F_VN_PutLabelExp(sText, ipImageIn, 10, 30, 1.5, 2, TCVN_FT_HERSHEY_SIMPLEX,
                        aBlack, aWhite, TCVN_LT_ANTIALIASED, S_OK);

                // Per-image tensors are recreated in the next cycle
                FW_SafeRelease(ADR(ipTensor));
                FW_SafeRelease(ADR(ipOutput));
            END_IF

            hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, S_OK);
        END_IF

ELSE
    // Start-up sequence. StartAcquisition returns S_PENDING until the device is streaming.
    hr := fbCamera.StartAcquisition();
END_CASE
