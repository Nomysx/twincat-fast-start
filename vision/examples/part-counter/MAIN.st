// Part counter
//
// Counts dark parts on a light background in every image from a camera or a
// File Source, draws the result and reports the count to the rest of the
// machine. A small but complete Vision program: acquisition state machine,
// HRESULT chaining, a watchdog around the expensive step, container
// iteration and display in ADS Image Watch.
//
// Before running:
//   - Add the Tc3_Vision library to the PLC project.
//   - On the PLC task: turn OFF "Floating point exceptions", turn ON "Watchdog stack".
//   - Build, then link MAIN.fbCamera.oidITcVnImageProvider to the Image Provider
//     of your camera or File Source on the Symbol Initialization tab.
PROGRAM MAIN
VAR
    // Acquisition
    fbCamera        : FB_VN_SimpleCameraControl;
    eCameraState    : ETcVnCameraState;
    hr              : HRESULT;                      // Result of the processing chain in this cycle
    hrLastError     : HRESULT;                      // Last failure, kept for diagnosis

    // Images
    ipImageIn       : ITcVnImage;
    ipImageGray     : ITcVnImage;
    ipImageBinary   : ITcVnImage;
    ipImageResult   : ITcVnImage;
    ipImageInDisp   : ITcVnDisplayableImage;        // Open these two in ADS Image Watch
    ipImageResDisp  : ITcVnDisplayableImage;
    stPixelFormat   : TcVnPixelFormat;

    // Analysis
    ipContours      : ITcVnContainer;
    ipIterator      : ITcVnForwardIterator;
    ipContour       : ITcVnContainer;
    fArea           : LREAL;

    // Watchdog
    hrWatchdog      : HRESULT;
    nProcessed      : UDINT;                        // Percent of the monitored work that completed
    tRemaining      : DINT;                         // Microseconds left when the watchdog stopped

    // Settings
    fThreshold      : LREAL := 100;                 // Gray level between part (dark) and background (light)
    fMinArea        : LREAL := 200;                 // Smaller blobs count as noise, in pixels
    tWatchdog       : DINT := 5000;                 // Time budget for the contour search, in microseconds
    aGreen          : TcVnVector4_LREAL := [0, 255, 0, 0];

    // Results for the rest of the machine
    nPartCount      : UDINT;
    nImageCount     : UDINT;
    bResultValid    : BOOL;                         // FALSE if the last image was not fully processed
    sText           : STRING(80);
END_VAR

// ---- Implementation ----

eCameraState := fbCamera.GetState();

CASE eCameraState OF
    TCVN_CS_ERROR:
        hr := fbCamera.Reset();

    TCVN_CS_ACQUIRING:
        hr := fbCamera.GetCurrentImage(ipImageIn);

        // S_OK with ipImageIn = 0 simply means no new image this cycle
        IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
            nImageCount := nImageCount + 1;

            // 1. Work on a single channel gray image
            hr := F_VN_GetPixelFormat(ipImageIn, stPixelFormat, hr);
            IF stPixelFormat.nChannels = 3 THEN
                hr := F_VN_ConvertColorSpace(ipImageIn, ipImageGray, TCVN_CST_RGB_TO_GRAY, hr);
            ELSE
                hr := F_VN_CopyImage(ipImageIn, ipImageGray, hr);
            END_IF

            // 2. Dark parts become white (255), the background black (0)
            hr := F_VN_Threshold(ipImageGray, ipImageBinary, fThreshold, 255, TCVN_TT_BINARY_INV, hr);

            // 3. Find outlines inside a watchdog, so a cluttered image cannot overrun the task
            hrWatchdog := F_VN_StartRelWatchdog(tWatchdog, hr);
                hr := F_VN_FindContours(ipImageBinary, ipContours, hr);
            hrWatchdog := F_VN_StopWatchdog(hrWatchdog, nFractionProcessed => nProcessed, tRest => tRemaining);

            // 4. Count the contours that are large enough to be a part
            nPartCount := 0;
            hr := F_VN_GetForwardIterator(ipContours, ipIterator, hr);
            WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO
                hr := F_VN_GetContainer(ipIterator, ipContour, hr);
                hr := F_VN_IncrementIterator(ipIterator, hr);
                hr := F_VN_ContourArea(ipContour, fArea, hr);
                IF SUCCEEDED(hr) AND fArea >= fMinArea THEN
                    nPartCount := nPartCount + 1;
                END_IF
            END_WHILE

            // 5. Result image: contours in green and the count as text
            hr := F_VN_ConvertColorSpace(ipImageGray, ipImageResult, TCVN_CST_GRAY_TO_RGB, hr);
            hr := F_VN_DrawContours(ipContours, -1, ipImageResult, aGreen, 2, hr);
            sText := CONCAT('Parts: ', UDINT_TO_STRING(nPartCount));
            hr := F_VN_PutText(sText, ipImageResult, 20, 40, TCVN_FT_HERSHEY_SIMPLEX, 1.2, aGreen, hr);

            bResultValid := SUCCEEDED(hr) AND nProcessed = 100;
            IF FAILED(hr) THEN
                hrLastError := hr;
            END_IF

            // 6. Hand the images over to ADS Image Watch. Transform moves the
            //    image instead of copying it, which is fine here because both
            //    source images are recreated in the next cycle.
            hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, S_OK);
            hr := F_VN_TransformIntoDisplayableImage(ipImageResult, ipImageResDisp, hr);
        END_IF

ELSE
    // Every other state is part of the start-up sequence. StartAcquisition
    // returns S_PENDING until the device is streaming.
    hr := fbCamera.StartAcquisition();
END_CASE
