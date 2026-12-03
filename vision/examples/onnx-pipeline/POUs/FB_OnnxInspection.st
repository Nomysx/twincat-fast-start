// The complete inspection: model loading, preprocessing, inference,
// postprocessing, statistics and notification of the result sinks.
//
// Call the function block once per cycle, then call Process() for every new
// image. Everything about the model is in stConfig, so another model is a
// configuration change, not a code change.
FUNCTION_BLOCK FB_OnnxInspection
VAR_INPUT
    bEnable                 : BOOL := TRUE;         // Rising edge loads the model
    bReloadModel            : BOOL;                 // Rising edge loads stConfig.sModelFile again
    ipCustomPostprocessor   : I_OnnxPostprocessor;  // Used when stConfig.eOutputType = CUSTOM
    stConfig                : REFERENCE TO ST_OnnxModelConfig;
END_VAR
VAR_OUTPUT
    eState                  : E_OnnxPipelineState;
    bModelReady             : BOOL;
    nModelErrorId           : UDINT;
    sLoadedModel            : STRING(255);
    sModelInputs            : STRING(255);
    sModelOutputs           : STRING(255);
    stLastResult            : ST_OnnxResult;
    stStatistics            : ST_OnnxStatistics;
END_VAR
VAR
    fbModel                 : FB_OnnxModel;
    fbPreprocessor          : FB_OnnxPreprocessor;
    fbClassification        : FB_ClassificationPost;
    fbBinaryScore           : FB_BinaryScorePost;
    aSinks                  : ARRAY[0..GVL_OnnxParam.cMaxSinks - 1] OF I_OnnxResultSink;
    nSinks                  : UDINT;
    ipOutput                : ITcVnImage;
    nImageId                : UDINT;
    rtEnable                : R_TRIG;
    rtReload                : R_TRIG;
    i                       : UDINT;
END_VAR

// ---- Implementation ----
IF NOT __ISVALIDREF(stConfig) THEN
    eState := E_OnnxPipelineState.MODEL_ERROR;     // stConfig was not assigned in the call
    bModelReady := FALSE;
    RETURN;
END_IF

// 1. Model
rtEnable(CLK := bEnable);
rtReload(CLK := bReloadModel);
fbModel(bLoad := rtEnable.Q OR rtReload.Q, stConfig := stConfig);

bModelReady := fbModel.bReady;
nModelErrorId := fbModel.nErrorId;
sLoadedModel := fbModel.sLoadedFile;
sModelInputs := fbModel.sInputNames;
sModelOutputs := fbModel.sOutputNames;

IF NOT bEnable THEN
    eState := E_OnnxPipelineState.DISABLED;
ELSIF fbModel.bBusy THEN
    eState := E_OnnxPipelineState.LOADING_MODEL;
ELSIF fbModel.bReady THEN
    eState := E_OnnxPipelineState.READY;
ELSIF fbModel.bError THEN
    eState := E_OnnxPipelineState.MODEL_ERROR;
ELSE
    eState := E_OnnxPipelineState.LOADING_MODEL;
END_IF

// 2. Give every sink its cycle
i := 0;
WHILE i < nSinks DO
    IF aSinks[i] <> 0 THEN
        aSinks[i].Cyclic();
    END_IF
    i := i + 1;
END_WHILE

// ---- Method Process ----
// Runs the whole chain on one image and returns the result. ipImage is not
// changed and not released.
METHOD Process : HRESULT
VAR_INPUT
    ipImage     : ITcVnImage;
END_VAR
VAR
    hr          : HRESULT;
    ipPost      : I_OnnxPostprocessor;
    stResult    : ST_OnnxResult;
    tStart      : T_DCTIME64;
    tStop       : T_DCTIME64;
    n           : UDINT;
END_VAR

nImageId := nImageId + 1;
stResult.nImageId := nImageId;
tStart := F_GetActualDcTime64();
stResult.tTimestamp := tStart;

IF NOT __ISVALIDREF(stConfig) OR ipImage = 0 THEN
    hr := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
    stResult.eVerdict := E_OnnxVerdict.ERROR;

ELSIF NOT bEnable OR NOT fbModel.bReady THEN
    hr := S_OK;
    stResult.eVerdict := E_OnnxVerdict.SKIPPED;     // No model, nothing to decide

ELSE
    // Choose the postprocessing
    CASE stConfig.eOutputType OF
        E_OnnxOutputType.CLASSIFICATION:    ipPost := fbClassification;
        E_OnnxOutputType.BINARY_SCORE:      ipPost := fbBinaryScore;
        E_OnnxOutputType.CUSTOM:            ipPost := ipCustomPostprocessor;
    END_CASE

    IF ipPost = 0 THEN
        hr := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
    ELSE
        // Image -> tensor -> model -> result
        hr := fbPreprocessor.Run(ipSrcImage := ipImage, hrPrev := S_OK, stConfig := stConfig);
        hr := F_VN_ExecuteNeuralNetwork(fbModel.Model(), fbPreprocessor.ipTensor, ipOutput, hr);
        IF SUCCEEDED(hr) THEN
            hr := ipPost.Evaluate(ipOutput := ipOutput, stConfig := stConfig, stResult := stResult);
        END_IF
    END_IF

    IF FAILED(hr) THEN
        stResult.eVerdict := E_OnnxVerdict.ERROR;
        stResult.nClass := -1;
        stResult.sClassName := '';
        stResult.fConfidence := 0;
    END_IF

    FW_SafeRelease(ADR(ipOutput));
END_IF

tStop := F_GetActualDcTime64();
stResult.fProcessingMs := ULINT_TO_LREAL(tStop - tStart) / 1000000.0;
stResult.hrResult := hr;
stLastResult := stResult;
UpdateStatistics();

// Tell everybody who is interested
n := 0;
WHILE n < nSinks DO
    IF aSinks[n] <> 0 THEN
        aSinks[n].OnResult(ipImage := ipImage, stResult := stLastResult);
    END_IF
    n := n + 1;
END_WHILE

Process := hr;

// ---- Method AddSink ----
// Registers a function block that implements I_OnnxResultSink. Call once at
// start-up for each sink. Returns FALSE when the list is full.
METHOD AddSink : BOOL
VAR_INPUT
    ipSink      : I_OnnxResultSink;
END_VAR

IF ipSink = 0 OR nSinks >= GVL_OnnxParam.cMaxSinks THEN
    AddSink := FALSE;
    RETURN;
END_IF
aSinks[nSinks] := ipSink;
nSinks := nSinks + 1;
AddSink := TRUE;

// ---- Method ResetStatistics ----
METHOD ResetStatistics
MEMSET(ADR(stStatistics), 0, SIZEOF(stStatistics));

// ---- Method UpdateStatistics ----
METHOD PRIVATE UpdateStatistics

stStatistics.nImages := stStatistics.nImages + 1;

CASE stLastResult.eVerdict OF
    E_OnnxVerdict.OK:       stStatistics.nOk := stStatistics.nOk + 1;
    E_OnnxVerdict.NOK:      stStatistics.nNok := stStatistics.nNok + 1;
    E_OnnxVerdict.NO_PART:  stStatistics.nNoPart := stStatistics.nNoPart + 1;
    E_OnnxVerdict.UNSURE:   stStatistics.nUnsure := stStatistics.nUnsure + 1;
    E_OnnxVerdict.ERROR:    stStatistics.nErrors := stStatistics.nErrors + 1;
    E_OnnxVerdict.SKIPPED:  stStatistics.nSkipped := stStatistics.nSkipped + 1;
END_CASE

IF stLastResult.nClass >= 0 AND stLastResult.nClass < UDINT_TO_DINT(GVL_OnnxParam.cMaxClasses) THEN
    stStatistics.aClassCount[stLastResult.nClass] := stStatistics.aClassCount[stLastResult.nClass] + 1;
END_IF

IF stLastResult.eVerdict <> E_OnnxVerdict.SKIPPED THEN
    stStatistics.nInferences := stStatistics.nInferences + 1;
    stStatistics.fLastMs := stLastResult.fProcessingMs;
    stStatistics.fMaxMs := MAX(stStatistics.fMaxMs, stLastResult.fProcessingMs);
    // Running average, no array needed
    stStatistics.fAverageMs := stStatistics.fAverageMs
        + (stLastResult.fProcessingMs - stStatistics.fAverageMs) / UDINT_TO_LREAL(stStatistics.nInferences);
END_IF

// ---- Method FB_exit ----
METHOD FB_exit : BOOL
VAR_INPUT
    bInCopyCode : BOOL;
END_VAR
IF NOT bInCopyCode THEN
    FW_SafeRelease(ADR(ipOutput));
END_IF
