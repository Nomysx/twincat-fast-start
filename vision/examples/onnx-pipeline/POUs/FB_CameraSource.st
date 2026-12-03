// Delivers images from a camera or a File Source.
//
//   bTriggerMode = FALSE: every image the device delivers is passed on
//                         (device in streaming / continuous mode).
//   bTriggerMode = TRUE:  a rising edge on bTrigger takes one image
//                         (device must be in trigger mode with software
//                         trigger, see guide 05).
//
// After a build, link fbCamera.oidITcVnImageProvider of this instance to
// the Image Provider of the device on the Symbol Initialization tab of the
// PLC instance, for example MAIN.fbSource.fbCamera.oidITcVnImageProvider.
FUNCTION_BLOCK FB_CameraSource
VAR_INPUT
    bEnable         : BOOL := TRUE;
    bTriggerMode    : BOOL := FALSE;
    bTrigger        : BOOL;             // Rising edge takes an image in trigger mode
    tTriggerTimeout : TIME := T#2S;     // No image after this time: bTriggerTimeout
END_VAR
VAR_OUTPUT
    bNewImage       : BOOL;             // TRUE for one cycle when Image() holds a new image
    bWaitingForImage: BOOL;             // Triggered, image not there yet
    bTriggerTimeout : BOOL;             // The last trigger did not deliver an image
    eCameraState    : ETcVnCameraState;
    nImageCount     : UDINT;
    hrLast          : HRESULT;          // Result of the last camera call
END_VAR
VAR
    fbCamera        : FB_VN_SimpleCameraControl;
    ipImage         : ITcVnImage;
    rtTrigger       : R_TRIG;
    tonTimeout      : TON;
END_VAR

// ---- Implementation ----
bNewImage := FALSE;
rtTrigger(CLK := bTrigger);
eCameraState := fbCamera.GetState();

IF NOT bEnable THEN
    bWaitingForImage := FALSE;
    IF eCameraState = TCVN_CS_ACQUIRING THEN
        hrLast := fbCamera.StopAcquisition();
    END_IF

ELSE
    CASE eCameraState OF
        TCVN_CS_ERROR:
            bWaitingForImage := FALSE;
            hrLast := fbCamera.Reset();

        TCVN_CS_ACQUIRING:
            IF bTriggerMode THEN
                IF rtTrigger.Q THEN
                    hrLast := fbCamera.TriggerImage();
                    IF SUCCEEDED(hrLast) THEN
                        bWaitingForImage := TRUE;
                        bTriggerTimeout := FALSE;
                    END_IF
                END_IF
                IF bWaitingForImage THEN
                    hrLast := fbCamera.GetCurrentImage(ipImage);
                    IF SUCCEEDED(hrLast) AND ipImage <> 0 THEN
                        bWaitingForImage := FALSE;
                        bNewImage := TRUE;
                    END_IF
                END_IF
            ELSE
                bWaitingForImage := FALSE;
                hrLast := fbCamera.GetCurrentImage(ipImage);
                bNewImage := SUCCEEDED(hrLast) AND ipImage <> 0;
            END_IF

    ELSE
        // Start-up sequence. StartAcquisition returns S_PENDING until the device is streaming.
        hrLast := fbCamera.StartAcquisition();
    END_CASE
END_IF

// A lost trigger must not stall the machine
tonTimeout(IN := bWaitingForImage, PT := tTriggerTimeout);
IF tonTimeout.Q THEN
    bWaitingForImage := FALSE;
    bTriggerTimeout := TRUE;
END_IF

IF bNewImage THEN
    nImageCount := nImageCount + 1;
END_IF

// ---- Method Image ----
// The image of this cycle, valid when bNewImage is TRUE. The pointer stays
// owned by this function block: use it, but do not release it.
METHOD Image : ITcVnImage
Image := ipImage;

// ---- Method FB_exit ----
METHOD FB_exit : BOOL
VAR_INPUT
    bInCopyCode : BOOL;
END_VAR
IF NOT bInCopyCode THEN
    FW_SafeRelease(ADR(ipImage));
END_IF
