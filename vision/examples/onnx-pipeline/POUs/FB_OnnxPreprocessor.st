// Turns a camera image into the input tensor of the model:
//   decode Bayer -> channels and color order -> region of interest ->
//   resize -> REAL and scale -> subtract mean -> divide by std -> data layout
// Every step is controlled by ST_OnnxModelConfig and must match the
// preprocessing of the training code exactly.
FUNCTION_BLOCK FB_OnnxPreprocessor
VAR_OUTPUT
    ipTensor        : ITcVnImage;               // Result of the last Run, input for F_VN_ExecuteNeuralNetwork
END_VAR
VAR
    ipDecoded       : ITcVnImage;
    ipColor         : ITcVnImage;
    stFormat        : TcVnPixelFormat;
    aPadColor       : TcVnVector4_LREAL := [0, 0, 0, 0];  // Border color for TCVN_PM_LETTERBOX
    aMean           : TcVnVector4_LREAL;
    aStd            : TcVnVector4_LREAL;
END_VAR

// ---- Implementation ----
// Nothing to do cyclically. Call Run for each image.

// ---- Method Run ----
METHOD Run : HRESULT
VAR_INPUT
    ipSrcImage      : ITcVnImage;
    hrPrev          : HRESULT;
END_VAR
VAR_IN_OUT CONSTANT
    stConfig        : ST_OnnxModelConfig;
END_VAR
VAR
    hr              : HRESULT;
    ipIn            : ITcVnImage;               // Borrowed, never released here
    nChannels       : BYTE;
END_VAR

FW_SafeRelease(ADR(ipTensor));
hr := hrPrev;

IF FAILED(hr) THEN
    Run := hr;
    RETURN;
END_IF

// 1. Decode Bayer images from color cameras into RGB
hr := F_VN_GetPixelFormat(ipSrcImage, stFormat, hr);
IF SUCCEEDED(hr) THEN
    CASE stFormat.ePixelEncoding OF
        TCVN_PE_NONE:
            ipIn := ipSrcImage;
            nChannels := stFormat.nChannels;

        TCVN_PE_BAYER_GR, TCVN_PE_BAYER_RG, TCVN_PE_BAYER_GB, TCVN_PE_BAYER_BG:
            hr := F_VN_ConvertColorSpace(ipSrcImage, ipDecoded, stConfig.eBayerTransform, hr);
            ipIn := ipDecoded;
            nChannels := 3;

    ELSE
        // YUV and YCbCr: set the camera to an RGB or Bayer pixel format,
        // or add the matching F_VN_ConvertColorSpace transform here.
        hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
    END_CASE
END_IF

// 2. Channels and color order of the model
hr := ConvertChannels(ipIn := ipIn, nChannelsIn := nChannels, hrPrev := hr, stConfig := stConfig);

// 3. Region of interest. The following functions only see this region.
IF stConfig.bUseRoi THEN
    hr := F_VN_SetRoi(stConfig.nRoiX, stConfig.nRoiY, stConfig.nRoiWidth, stConfig.nRoiHeight, ipColor, hr);
END_IF

// 4. Size, element type, normalization and data layout
aMean := stConfig.aMean;
aStd := stConfig.aStd;
hr := F_VN_ResizeImageExp(ipColor, ipTensor, stConfig.nInputWidth, stConfig.nInputHeight,
        stConfig.eInterpolation, stConfig.ePadding, aPadColor, hr);
hr := F_VN_ConvertElementTypeExp(ipTensor, ipTensor, TCVN_ET_REAL, stConfig.fScale, 0, hr);
hr := F_VN_SubtractVectorFromImage(ipTensor, aMean, ipTensor, hr);
hr := F_VN_DivideImageByVector(ipTensor, aStd, ipTensor, hr);
hr := F_VN_ConvertDataLayout(ipTensor, ipTensor, TCVN_DL_DEFAULT, stConfig.eInputLayout, hr);

IF ipColor <> 0 THEN
    F_VN_ResetRoi(ipColor, S_OK);
END_IF

IF FAILED(hr) THEN
    FW_SafeRelease(ADR(ipTensor));
END_IF
Run := hr;

// ---- Method ConvertChannels ----
// Writes ipColor with the number of channels and the color order the model
// expects. Always makes a copy, so the region of interest set afterwards does
// not touch the camera image.
METHOD PRIVATE ConvertChannels : HRESULT
VAR_INPUT
    ipIn            : ITcVnImage;
    nChannelsIn     : BYTE;
    hrPrev          : HRESULT;
END_VAR
VAR_IN_OUT CONSTANT
    stConfig        : ST_OnnxModelConfig;
END_VAR
VAR
    hr              : HRESULT;
END_VAR

hr := hrPrev;
IF FAILED(hr) THEN
    ConvertChannels := hr;
    RETURN;
END_IF

IF stConfig.nInputChannels = 1 THEN
    IF nChannelsIn = 1 THEN
        hr := F_VN_CopyImage(ipIn, ipColor, hr);
    ELSIF nChannelsIn = 3 THEN
        hr := F_VN_ConvertColorSpace(ipIn, ipColor, TCVN_CST_RGB_TO_GRAY, hr);
    ELSE
        hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
    END_IF

ELSIF stConfig.nInputChannels = 3 THEN
    IF nChannelsIn = 1 THEN
        hr := F_VN_ConvertColorSpace(ipIn, ipColor, TCVN_CST_GRAY_TO_RGB, hr);  // Gray has no color order
    ELSIF nChannelsIn = 3 AND stConfig.eColorOrder = E_OnnxColorOrder.BGR THEN
        hr := F_VN_ConvertColorSpace(ipIn, ipColor, TCVN_CST_RGB_TO_BGR, hr);
    ELSIF nChannelsIn = 3 THEN
        hr := F_VN_CopyImage(ipIn, ipColor, hr);
    ELSE
        hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
    END_IF

ELSE
    hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
END_IF

ConvertChannels := hr;

// ---- Method FB_exit ----
METHOD FB_exit : BOOL
VAR_INPUT
    bInCopyCode : BOOL;
END_VAR
IF NOT bInCopyCode THEN
    FW_SafeRelease(ADR(ipTensor));
    FW_SafeRelease(ADR(ipDecoded));
    FW_SafeRelease(ADR(ipColor));
END_IF
