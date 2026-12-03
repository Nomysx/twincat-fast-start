// Postprocessing for models with a single output value, for example a
// defect probability or an anomaly score.
//   score >= threshold + band  -> NOK
//   score <  threshold - band  -> OK
//   in between                 -> UNSURE
// aClassNames[0] names the OK side, aClassNames[1] the NOK side.
FUNCTION_BLOCK FB_BinaryScorePost IMPLEMENTS I_OnnxPostprocessor
VAR
    aShape      : TcVnArray33_UDINT := [2, 1, 0];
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
    ipScore     : ITcVnImage;
    nWidth      : UDINT;
    aValue      : TcVnVector4_LREAL;
    fScore      : LREAL;
END_VAR

hr := F_VN_ReshapeImage(ipOutput, ipScore, aShape, S_OK);

// Raw value (logit) to 0..1. Leave out if the model already ends with a sigmoid.
IF stConfig.bApplySigmoid THEN
    hr := F_VN_Sigmoid(ipScore, ipScore, hr);
END_IF

hr := F_VN_GetImageWidth(ipScore, nWidth, hr);
IF SUCCEEDED(hr) AND nWidth <> 1 THEN
    hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;      // Not a single value model
END_IF

hr := F_VN_GetPixel(ipScore, aValue, 0, 0, hr);

IF SUCCEEDED(hr) THEN
    fScore := aValue[0];
    stResult.nScores := 1;
    stResult.aScores[0] := LREAL_TO_REAL(fScore);
    stResult.fConfidence := fScore;

    IF fScore >= stConfig.fScoreThreshold THEN
        stResult.nClass := 1;
    ELSE
        stResult.nClass := 0;
    END_IF
    stResult.sClassName := stConfig.aClassNames[stResult.nClass];

    IF fScore >= stConfig.fScoreThreshold + stConfig.fUnsureBand THEN
        stResult.eVerdict := E_OnnxVerdict.NOK;
    ELSIF fScore < stConfig.fScoreThreshold - stConfig.fUnsureBand THEN
        stResult.eVerdict := E_OnnxVerdict.OK;
    ELSE
        stResult.eVerdict := E_OnnxVerdict.UNSURE;
    END_IF
END_IF

FW_SafeRelease(ADR(ipScore));
Evaluate := hr;
