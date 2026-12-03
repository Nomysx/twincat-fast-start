PROGRAM MAIN
VAR
	// Camera control
	hr				:	HRESULT;
	fbCamera		:	FB_VN_SimpleCameraControl;
	eState			:	ETcVnCameraState;
	
	// Image processing	
	ipImageIn		:	ITcVnImage;
	ipImageInDisp	:	ITcVnDisplayableImage;
	ipImageRes		:	ITcVnImage;
	ipImageResDisp	:	ITcVnDisplayableImage;
	stPixelFormat	:	TcVnPixelFormat;
	
	// DotCode reading
	fModuleWidth	:	REAL := 4.0;
	eOptions		:	ULINT := ETcVnDotCodeOptions.TCVN_DCO_DEFAULT;
	ipCodeDecoded	:	ITcVnContainer;
	ipCodeContour	:	ITcVnContainer;
	sCodeAsString	:	STRING(255);
	fCodeAngleDeg	:	REAL;
	
	// Watchdog
	hrWD			:	HRESULT;
	tStop			:	DINT := 20000;
	tRest			:	DINT;
	
	// Output
	sText			:	STRING;
	
	// Color
	aColorRed		:	TcVnVector4_LREAL := [255, 0, 0];
	aColorGreen		:	TcVnVector4_LREAL := [0, 255, 0];
	aColorBlack		:	TcVnVector4_LREAL := [0, 0, 0];
	aColorWhite		:	TcVnVector4_LREAL := [255, 255, 255];
END_VAR

// ---- Implementation ----

  	
//	Steps To Do:
//	------------
//	1. Add the sample images to the FileSource1
//	2. Activate the Configuration -> Start TwinCAT System and PLC to run -> watch the results in the ADS Image Watch

eState := fbCamera.GetState();

CASE eState OF

// Start acquisition if not yet streaming
TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbCamera.StartAcquisition();

// Process images while streaming
TCVN_CS_ACQUIRING:

	hr := fbCamera.GetCurrentImage(ipImageIn);

	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN

		// Convert input image to gray and create result image
		hr := F_VN_GetPixelFormat(ipImageIn, stPixelFormat, hr);
		IF stPixelFormat.nChannels = 3 AND stPixelFormat.ePixelEncoding = TCVN_PE_NONE THEN
			// Transfer interface pointer
			FW_SafeRelease(ADR(ipImageRes));
			ipImageRes := ipImageIn;
			ipImageIn := 0;
			hr := F_VN_ConvertColorSpace(ipImageRes, ipImageIn, TCVN_CST_RGB_TO_GRAY, hr);
		ELSIF stPixelFormat.nChannels = 1 THEN
			hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_Gray_TO_RGB, hr);
		ELSE
			// Alternatively, implement the required color space transformation yourself
			hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
		END_IF

		// Execute the DotCode reading function monitored by the Watchdog function
		hrWD := F_VN_StartRelWatchdog(tStop, S_OK);
			hr := F_VN_ReadDotCodeRoiExp(
						ipSrcImage		:= ipImageIn,
						ipDecodedData	:= ipCodeDecoded,
						fModuleWidth	:= fModuleWidth,
						ipContour		:= ipCodeContour,
						eOptions		:= eOptions,
						hrPrev			:= hr,
						fAngleDeg		=> fCodeAngleDeg);
		hrWD := F_VN_StopWatchdog(hrWD, tRest => tRest);

		// Check if the function was executed successfully
		IF hr = S_OK THEN
			// Export code into string
			hr := F_VN_ExportContainer_String(ipCodeDecoded, sCodeAsString, 255, hr);

			// Draw code contour into result image
			hr := F_VN_DrawContours(ipCodeContour, 0, ipImageRes, aColorRed, 2, hr);

			// Write code into result image
			hr := F_VN_PutLabelExp(sCodeAsString, ipImageRes, 0, 11, 1, 1, ETcVnFontType.TCVN_FT_HERSHEY_PLAIN, aColorGreen, aColorWhite, ETcVnLineType.TCVN_LT_8_CONNECTED, S_OK);
		ELSE
			// Write HRESULT into result image
			sText := CONCAT('Returncode ', DINT_TO_STRING(hr));
			hr := F_VN_PutLabelExp(sText, ipImageRes, 0, 11, 1, 1, ETcVnFontType.TCVN_FT_HERSHEY_PLAIN, aColorRed, aColorWhite, ETcVnLineType.TCVN_LT_8_CONNECTED, S_OK);
		END_IF

		// Write Code Reading proceeded time into Result Image
		sText := CONCAT(CONCAT('Time: ', DINT_TO_STRING(tStop - tRest)), ' us');
		hr := F_VN_PutLabelExp(sText, ipImageRes, 0, 26, 1, 1, ETcVnFontType.TCVN_FT_HERSHEY_PLAIN, aColorGreen, aColorWhite, ETcVnLineType.TCVN_LT_8_CONNECTED, S_OK);

		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, S_OK);

		// Disply Result Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, S_OK);
	END_IF

TCVN_CS_ERROR:
	hr := fbCamera.Reset();

END_CASE
