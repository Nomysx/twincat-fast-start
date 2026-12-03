// Loads an ONNX model from disk into the real-time.
// A rising edge on bLoad (re)loads stConfig.sModelFile. Loading takes several
// cycles and runs in the background of the Vision Service. While loading,
// bReady is FALSE and the old model is already released.
FUNCTION_BLOCK FB_OnnxModel
VAR_INPUT
    bLoad           : BOOL;                     // Rising edge starts loading
END_VAR
VAR_IN_OUT CONSTANT
    stConfig        : ST_OnnxModelConfig;
END_VAR
VAR_OUTPUT
    bReady          : BOOL;                     // A model is loaded and can be executed
    bBusy           : BOOL;
    bError          : BOOL;
    nErrorId        : UDINT;                    // nErrorId AND 16#FFF, see guide 11 for the meaning
    sInputNames     : STRING(255);              // Read back from the loaded model
    sOutputNames    : STRING(255);
    sLoadedFile     : STRING(255);
END_VAR
VAR
    fbRead          : FB_VN_ReadNeuralNetwork;
    ipNet           : ITcVnNeuralNetwork;
    rtLoad          : R_TRIG;
    aShape          : TcVnArray33_UDINT;        // Test shape: number of dimensions, then the sizes
    sFile           : STRING(255);
    nStep           : INT;
    hr              : HRESULT;
END_VAR

// ---- Implementation ----
rtLoad(CLK := bLoad);

CASE nStep OF
    0:  // Idle
        IF rtLoad.Q THEN
            bReady := FALSE;
            bError := FALSE;
            nErrorId := 0;
            sInputNames := '';
            sOutputNames := '';
            sLoadedFile := '';
            FW_SafeRelease(ADR(ipNet));

            sFile := stConfig.sModelFile;

            // With a test shape the Vision Service runs the model once while
            // loading. A wrong input size then fails here (INCOMPATIBLE,
            // 16#70E) instead of later in the real-time. A first element of 0
            // skips the test.
            MEMSET(ADR(aShape), 0, SIZEOF(aShape));
            IF stConfig.bTestOnLoad THEN
                IF stConfig.eInputLayout = TCVN_DL_4D_NCHW THEN
                    aShape[0] := 4;
                    aShape[1] := 1;
                    aShape[2] := stConfig.nInputChannels;
                    aShape[3] := stConfig.nInputHeight;
                    aShape[4] := stConfig.nInputWidth;
                ELSIF stConfig.eInputLayout = TCVN_DL_4D_NHWC THEN
                    aShape[0] := 4;
                    aShape[1] := 1;
                    aShape[2] := stConfig.nInputHeight;
                    aShape[3] := stConfig.nInputWidth;
                    aShape[4] := stConfig.nInputChannels;
                END_IF
            END_IF

            fbRead(sFilePath := sFile, ipDestNeuralNetwork := ipNet, aInputShape := aShape, bRead := FALSE);
            bBusy := TRUE;
            nStep := 1;
        END_IF

    1:  // Loading
        fbRead(
            sFilePath           := sFile,
            ipDestNeuralNetwork := ipNet,
            aInputShape         := aShape,
            bRead               := TRUE,
            nTimeout            := stConfig.tLoadTimeout);

        IF NOT fbRead.bBusy THEN
            bBusy := FALSE;
            bError := fbRead.bError OR ipNet = 0;
            nErrorId := fbRead.nErrorId AND 16#FFF;
            bReady := NOT bError;
            fbRead(sFilePath := '', bRead := FALSE);

            IF bReady THEN
                sLoadedFile := sFile;
                hr := F_VN_GetNeuralNetworkLayerNamesExp_String(ipNet, sInputNames, 255, TCVN_LNT_INPUTS, S_OK);
                hr := F_VN_GetNeuralNetworkLayerNamesExp_String(ipNet, sOutputNames, 255, TCVN_LNT_OUTPUTS, hr);
            ELSE
                FW_SafeRelease(ADR(ipNet));
            END_IF
            nStep := 0;
        END_IF
END_CASE

// ---- Method Model ----
// The loaded model, 0 if none. The pointer stays owned by this function
// block: use it, but do not release it.
METHOD Model : ITcVnNeuralNetwork
Model := ipNet;

// ---- Method FB_exit ----
METHOD FB_exit : BOOL
VAR_INPUT
    bInCopyCode : BOOL;
END_VAR
IF NOT bInCopyCode THEN
    FW_SafeRelease(ADR(ipNet));
END_IF
