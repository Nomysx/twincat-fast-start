// Draws the result onto a color copy of the camera image, for ADS Image Watch
// and the HMI:
//   line 1: verdict, class and confidence, colored by verdict
//   line 2: image number and processing time
//   blue rectangle: the region of interest, when one is used
FUNCTION F_OnnxDrawResult : HRESULT
VAR_INPUT
    ipSrcImage      : ITcVnImage;                   // Camera image, not changed
    ipDestImage     : REFERENCE TO ITcVnImage;      // Receives the drawing
    hrPrev          : HRESULT;
END_VAR
VAR_IN_OUT CONSTANT
    stResult        : ST_OnnxResult;
    stConfig        : ST_OnnxModelConfig;
END_VAR
VAR
    hr              : HRESULT;
    stFormat        : TcVnPixelFormat;
    nWidth          : UDINT;
    fFontScale      : LREAL;
    nThickness      : DINT;
    nLineHeight     : UDINT;
    sLine1          : STRING(80);
    sLine2          : STRING(80);
    aColor          : TcVnVector4_LREAL;
    aBlue           : TcVnVector4_LREAL := [0, 120, 255, 0];
END_VAR

// ---- Implementation ----
hr := hrPrev;

// 1. Color copy, so colored text works on gray and Bayer images as well
hr := F_VN_GetPixelFormat(ipSrcImage, stFormat, hr);
IF SUCCEEDED(hr) THEN
    IF stFormat.ePixelEncoding <> TCVN_PE_NONE THEN
        hr := F_VN_ConvertColorSpace(ipSrcImage, ipDestImage, stConfig.eBayerTransform, hr);
    ELSIF stFormat.nChannels = 1 THEN
        hr := F_VN_ConvertColorSpace(ipSrcImage, ipDestImage, TCVN_CST_GRAY_TO_RGB, hr);
    ELSE
        hr := F_VN_CopyImage(ipSrcImage, ipDestImage, hr);
    END_IF
END_IF

// 2. Text size that stays readable from small to large images
hr := F_VN_GetImageWidth(ipDestImage, nWidth, hr);
fFontScale := MAX(0.5, UDINT_TO_LREAL(nWidth) / 640.0);
nThickness := MAX(1, LREAL_TO_DINT(fFontScale * 2.0));
nLineHeight := LREAL_TO_UDINT(32.0 * fFontScale);

// 3. Color by verdict (RGB)
CASE stResult.eVerdict OF
    E_OnnxVerdict.OK:       aColor[0] := 0;     aColor[1] := 200;   aColor[2] := 0;
    E_OnnxVerdict.NOK:      aColor[0] := 255;   aColor[1] := 0;     aColor[2] := 0;
    E_OnnxVerdict.UNSURE:   aColor[0] := 255;   aColor[1] := 165;   aColor[2] := 0;
ELSE
    aColor[0] := 160;   aColor[1] := 160;   aColor[2] := 160;
END_CASE

// 4. Text
sLine1 := F_OnnxVerdictText(stResult.eVerdict);
IF stResult.nClass >= 0 THEN
    sLine1 := CONCAT(sLine1, '  ');
    sLine1 := CONCAT(sLine1, stResult.sClassName);
    sLine1 := CONCAT(sLine1, '  ');
    sLine1 := CONCAT(sLine1, LREAL_TO_FMTSTR(stResult.fConfidence * 100.0, 1, FALSE));
    sLine1 := CONCAT(sLine1, ' %');
END_IF

sLine2 := CONCAT('Image ', UDINT_TO_STRING(stResult.nImageId));
sLine2 := CONCAT(sLine2, '  ');
sLine2 := CONCAT(sLine2, LREAL_TO_FMTSTR(stResult.fProcessingMs, 1, FALSE));
sLine2 := CONCAT(sLine2, ' ms');

hr := F_VN_PutTextExp(sLine1, ipDestImage, 10, nLineHeight, TCVN_FT_HERSHEY_SIMPLEX, fFontScale,
        aColor, nThickness, TCVN_LT_ANTIALIASED, FALSE, hr);
hr := F_VN_PutTextExp(sLine2, ipDestImage, 10, 2 * nLineHeight, TCVN_FT_HERSHEY_SIMPLEX, fFontScale * 0.7,
        aColor, MAX(1, nThickness - 1), TCVN_LT_ANTIALIASED, FALSE, hr);

// 5. Region of interest
IF stConfig.bUseRoi THEN
    hr := F_VN_DrawRectangle(stConfig.nRoiX, stConfig.nRoiY,
            stConfig.nRoiX + stConfig.nRoiWidth, stConfig.nRoiY + stConfig.nRoiHeight,
            ipDestImage, aBlue, nThickness, hr);
END_IF

F_OnnxDrawResult := hr;
