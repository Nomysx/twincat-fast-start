// Postprocessing for image classifiers: one output with one value per class,
// for example [1, 3] for three classes. Picks the class with the highest
// probability and maps it to a verdict with stConfig.aClassVerdict.
// Results below stConfig.fMinConfidence become UNSURE instead of being forced
// into a class.
FUNCTION_BLOCK FB_ClassificationPost IMPLEMENTS I_OnnxPostprocessor
VAR
    aShape      : TcVnArray33_UDINT := [2, 1, 0];   // 2D, 1 row, as many columns as needed
END_VAR

// ---- Implementation ----
// Nothing to do cyclically.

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
    ipScores    : ITcVnImage;
    nWidth      : UDINT;
    aValue      : TcVnVector4_LREAL;
    i           : UDINT;
    nBest       : DINT := -1;
    fBest       : LREAL;
END_VAR

// [1, N] (or [N], or [1, N, 1, 1]) becomes one row of N values
hr := F_VN_ReshapeImage(ipOutput, ipScores, aShape, S_OK);

// Raw scores (logits) to probabilities that add up to 1.
// Leave out if the model already ends with a softmax layer.
IF stConfig.bApplySoftMax THEN
    hr := F_VN_SoftMax(ipScores, ipScores, TRUE, hr);
END_IF

// The number of outputs must match the configuration
hr := F_VN_GetImageWidth(ipScores, nWidth, hr);
IF SUCCEEDED(hr) AND (nWidth <> stConfig.nNumClasses OR nWidth = 0 OR nWidth > GVL_OnnxParam.cMaxClasses) THEN
    hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
END_IF

// Read all scores and find the best one
IF SUCCEEDED(hr) THEN
    FOR i := 0 TO nWidth - 1 DO
        hr := F_VN_GetPixel(ipScores, aValue, i, 0, hr);
        stResult.aScores[i] := LREAL_TO_REAL(aValue[0]);
        IF nBest < 0 OR aValue[0] > fBest THEN
            nBest := UDINT_TO_DINT(i);
            fBest := aValue[0];
        END_IF
    END_FOR
    stResult.nScores := nWidth;
END_IF

IF SUCCEEDED(hr) AND nBest >= 0 THEN
    stResult.nClass := nBest;
    stResult.sClassName := stConfig.aClassNames[nBest];
    stResult.fConfidence := fBest;

    IF fBest < stConfig.fMinConfidence THEN
        stResult.eVerdict := E_OnnxVerdict.UNSURE;
    ELSE
        stResult.eVerdict := stConfig.aClassVerdict[nBest];
        IF stResult.eVerdict = E_OnnxVerdict.NONE THEN
            stResult.eVerdict := E_OnnxVerdict.UNSURE;     // Class without a configured verdict
        END_IF
    END_IF
END_IF

FW_SafeRelease(ADR(ipScores));
Evaluate := hr;
