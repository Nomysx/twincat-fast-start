// Saves images to disk, chosen by verdict. Use it to collect UNSURE and NOK
// images from the running machine, label them, and retrain the model with
// exactly the images it struggles with.
//
// File names: <sFolder><sPrefix>_<VERDICT>_<image id>_c<class>.png
// With sFolder empty, the files go to the default image folder of the
// Vision Service (C:\Users\Public\TcVision\Images). Another folder must exist
// already and end with a backslash, for example 'C:\OnnxLog\'.
//
// Writing a file takes several cycles. While one image is being written, new
// images are not saved and counted in nDropped. Saving every image of a fast
// camera fills the disk quickly, so save OK images only when you need them.
FUNCTION_BLOCK FB_ImageLoggerSink IMPLEMENTS I_OnnxResultSink
VAR_INPUT
    bSaveOk         : BOOL := FALSE;
    bSaveNok        : BOOL := TRUE;
    bSaveUnsure     : BOOL := TRUE;
    bSaveNoPart     : BOOL := FALSE;
    bSaveError      : BOOL := TRUE;
    sFolder         : STRING(80) := '';
    sPrefix         : STRING(20) := 'onnx';
    tTimeout        : TIME := T#5S;
END_VAR
VAR_OUTPUT
    nSaved          : UDINT;
    nDropped        : UDINT;
    bError          : BOOL;             // The last write failed
    nErrorId        : UDINT;
    sLastFile       : STRING(255);
END_VAR
VAR
    fbWrite         : FB_VN_WriteImage;
    ipPending       : ITcVnImage;
    sFile           : STRING(255);
    nStep           : INT;
END_VAR

// ---- Implementation ----
// Nothing here. FB_OnnxInspection calls OnResult and Cyclic.

// ---- Method OnResult ----
METHOD OnResult : HRESULT
VAR_INPUT
    ipImage     : ITcVnImage;
END_VAR
VAR_IN_OUT CONSTANT
    stResult    : ST_OnnxResult;
END_VAR
VAR
    bSave       : BOOL;
    hr          : HRESULT;
END_VAR

CASE stResult.eVerdict OF
    E_OnnxVerdict.OK:       bSave := bSaveOk;
    E_OnnxVerdict.NOK:      bSave := bSaveNok;
    E_OnnxVerdict.UNSURE:   bSave := bSaveUnsure;
    E_OnnxVerdict.NO_PART:  bSave := bSaveNoPart;
    E_OnnxVerdict.ERROR:    bSave := bSaveError;
ELSE
    bSave := FALSE;
END_CASE

IF NOT bSave OR ipImage = 0 THEN
    OnResult := S_OK;
    RETURN;
END_IF

IF nStep <> 0 THEN
    nDropped := nDropped + 1;           // Still writing the previous image
    OnResult := S_OK;
    RETURN;
END_IF

// The camera image is only valid during this call, so keep a copy
hr := F_VN_CopyImage(ipImage, ipPending, S_OK);
IF SUCCEEDED(hr) THEN
    sFile := CONCAT(sFolder, sPrefix);
    sFile := CONCAT(sFile, '_');
    sFile := CONCAT(sFile, F_OnnxVerdictText(stResult.eVerdict));
    sFile := CONCAT(sFile, '_');
    sFile := CONCAT(sFile, UDINT_TO_STRING(stResult.nImageId));
    sFile := CONCAT(sFile, '_c');
    sFile := CONCAT(sFile, DINT_TO_STRING(stResult.nClass));
    sFile := CONCAT(sFile, '.png');
    nStep := 1;
ELSE
    nDropped := nDropped + 1;
END_IF
OnResult := hr;

// ---- Method Cyclic ----
METHOD Cyclic : HRESULT

CASE nStep OF
    1:  // Start writing. The function block takes over the image on the rising edge.
        fbWrite(ipImage := ipPending, sFilePath := sFile, bWrite := TRUE, nTimeout := tTimeout);
        nStep := 2;

    2:  // Wait until done
        fbWrite(sFilePath := '', bWrite := FALSE);
        IF NOT fbWrite.bBusy THEN
            bError := fbWrite.bError;
            IF fbWrite.bError THEN
                nErrorId := fbWrite.nErrorId AND 16#FFF;
            ELSE
                nErrorId := 0;
                nSaved := nSaved + 1;
                sLastFile := sFile;
            END_IF
            FW_SafeRelease(ADR(ipPending));
            nStep := 0;
        END_IF
END_CASE
Cyclic := S_OK;

// ---- Method FB_exit ----
METHOD FB_exit : BOOL
VAR_INPUT
    bInCopyCode : BOOL;
END_VAR
IF NOT bInCopyCode THEN
    FW_SafeRelease(ADR(ipPending));
END_IF
