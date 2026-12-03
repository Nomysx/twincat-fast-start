// ONNX inspection pipeline
//
//   camera or File Source -> FB_CameraSource -> FB_OnnxInspection -> results
//                                                   |-> FB_RejectSink       (reject pulse)
//                                                   |-> FB_ImageLoggerSink  (images for retraining)
//                                                   |-> GVL_OnnxIo          (machine outputs)
//                                                   |-> GVL_OnnxHmi         (HMI, OPC UA, ADS)
//
// The whole program is configured through GVL_OnnxHmi.stHmi. The defaults
// run Beckhoff's LemonModel.onnx sample. The README in this folder explains
// every step from installing TwinCAT to using your own model.
//
// Libraries: Tc3_Vision, Tc2_EtherCAT (F_GetActualDcTime64),
//            Tc2_Utilities (LREAL_TO_FMTSTR)
PROGRAM MAIN
VAR
    fbSource        : FB_CameraSource;          // Link fbSource.fbCamera.oidITcVnImageProvider
    fbInspection    : FB_OnnxInspection;
    fbReject        : FB_RejectSink;
    fbImageLogger   : FB_ImageLoggerSink;
    ipOverlay       : ITcVnImage;
    bInitDone       : BOOL;
    rtTrigger       : R_TRIG;
    hr              : HRESULT;
END_VAR

// ---- Implementation ----

// 1. Once at start: register who gets the results
IF NOT bInitDone THEN
    fbInspection.AddSink(fbReject);
    fbInspection.AddSink(fbImageLogger);
    bInitDone := TRUE;
END_IF

// 2. Settings from the HMI to the sinks
fbReject.bRejectUnsure := GVL_OnnxHmi.stHmi.bRejectUnsure;
fbImageLogger.bSaveOk := GVL_OnnxHmi.stHmi.bSaveOkImages;
fbImageLogger.bSaveNok := GVL_OnnxHmi.stHmi.bSaveNokImages;
fbImageLogger.bSaveUnsure := GVL_OnnxHmi.stHmi.bSaveUnsureImages;

// 3. Image source. A trigger comes from the HMI or from the machine input.
fbSource(
    bEnable         := GVL_OnnxHmi.stHmi.bEnable,
    bTriggerMode    := GVL_OnnxHmi.stHmi.bTriggerMode,
    bTrigger        := GVL_OnnxHmi.stHmi.bTrigger OR GVL_OnnxIo.bTriggerIn);

// 4. Model handling and the cycle of all sinks
fbInspection(
    bEnable         := GVL_OnnxHmi.stHmi.bEnable,
    bReloadModel    := GVL_OnnxHmi.stHmi.bReloadModel,
    stConfig        := GVL_OnnxHmi.stHmi.stConfig);

// 5. A new trigger clears the previous result on the outputs
rtTrigger(CLK := GVL_OnnxHmi.stHmi.bTrigger OR GVL_OnnxIo.bTriggerIn);
IF rtTrigger.Q AND GVL_OnnxHmi.stHmi.bTriggerMode THEN
    GVL_OnnxIo.bOkOut := FALSE;
    GVL_OnnxIo.bNokOut := FALSE;
    GVL_OnnxIo.bUnsureOut := FALSE;
    GVL_OnnxIo.bNoPartOut := FALSE;
    GVL_OnnxIo.bErrorOut := FALSE;
END_IF
GVL_OnnxIo.bBusyOut := fbSource.bWaitingForImage;

// 6. Every new image: inspect, draw, publish
IF fbSource.bNewImage THEN
    hr := fbInspection.Process(fbSource.Image());

    hr := F_OnnxDrawResult(
            ipSrcImage  := fbSource.Image(),
            ipDestImage := ipOverlay,
            hrPrev      := S_OK,
            stResult    := fbInspection.stLastResult,
            stConfig    := GVL_OnnxHmi.stHmi.stConfig);
    hr := F_VN_TransformIntoDisplayableImage(ipOverlay, GVL_OnnxHmi.ipResultImage, hr);

    GVL_OnnxIo.bOkOut := fbInspection.stLastResult.eVerdict = E_OnnxVerdict.OK;
    GVL_OnnxIo.bNokOut := fbInspection.stLastResult.eVerdict = E_OnnxVerdict.NOK;
    GVL_OnnxIo.bUnsureOut := fbInspection.stLastResult.eVerdict = E_OnnxVerdict.UNSURE;
    GVL_OnnxIo.bNoPartOut := fbInspection.stLastResult.eVerdict = E_OnnxVerdict.NO_PART;
    GVL_OnnxIo.bErrorOut := fbInspection.stLastResult.eVerdict = E_OnnxVerdict.ERROR;
    GVL_OnnxIo.nClassOut := DINT_TO_INT(fbInspection.stLastResult.nClass);
    GVL_OnnxIo.nImageIdOut := fbInspection.stLastResult.nImageId;
END_IF

GVL_OnnxIo.bReadyOut := fbInspection.bModelReady AND fbSource.eCameraState = TCVN_CS_ACQUIRING;
GVL_OnnxIo.bRejectOut := fbReject.bReject;

// 7. Status for the HMI
GVL_OnnxHmi.stHmi.eState := fbInspection.eState;
GVL_OnnxHmi.stHmi.eCameraState := fbSource.eCameraState;
GVL_OnnxHmi.stHmi.bReady := GVL_OnnxIo.bReadyOut;
GVL_OnnxHmi.stHmi.bModelReady := fbInspection.bModelReady;
GVL_OnnxHmi.stHmi.nModelErrorId := fbInspection.nModelErrorId;
GVL_OnnxHmi.stHmi.sLoadedModel := fbInspection.sLoadedModel;
GVL_OnnxHmi.stHmi.sModelInputs := fbInspection.sModelInputs;
GVL_OnnxHmi.stHmi.sModelOutputs := fbInspection.sModelOutputs;
GVL_OnnxHmi.stHmi.bTriggerTimeout := fbSource.bTriggerTimeout;
GVL_OnnxHmi.stHmi.nSavedImages := fbImageLogger.nSaved;
GVL_OnnxHmi.stHmi.stResult := fbInspection.stLastResult;
GVL_OnnxHmi.stHmi.stStatistics := fbInspection.stStatistics;

// 8. Commands from the HMI
IF GVL_OnnxHmi.stHmi.bResetStatistics THEN
    fbInspection.ResetStatistics();
END_IF

// One-shot commands: the PLC resets them, so a button only has to write TRUE
GVL_OnnxHmi.stHmi.bTrigger := FALSE;
GVL_OnnxHmi.stHmi.bReloadModel := FALSE;
GVL_OnnxHmi.stHmi.bResetStatistics := FALSE;
