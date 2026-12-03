PROGRAM MAIN
VAR
	hr						:	HRESULT;
	
	fbCamera				:	FB_VN_SimpleCameraControl;
	eState					:	ETcVnCameraState;
	
	// Images
	ipImageIn				:	ITcVnImage;
	ipImageInDisp			:	ITcVnDisplayableImage;
	ipImageRes				:	ITcVnImage;
	ipImageResDisp			:	ITcVnDisplayableImage;
	
	// Code
	ipCodeDecodedList		:	ITcVnContainer; 
	ipCodeContourList		:	ITcVnContainer;
	sCodeAsString			: 	STRING(255);

	// Watchdog
	hrWD					:	HRESULT;
	tStop					:	DINT := 50000;
	tRest					:	DINT;
	
	// Color
	aColorGreen				:	TcVnVector4_LREAL := [0, 255, 0];
	
	// Return code
	nReturnCode				:	DWORD;
	sReturnCode				:	STRING;
	sResultText				:	STRING;
END_VAR

// ---- Implementation ----


// Steps To Do:
// ------------
// 1. Add the sample images from '_Images' to the FileSource1
// 2. Change Watchdog tStop time to get not found or watchdog timeout result 

eState := fbCamera.GetState();

CASE eState OF
	
TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbCamera.StartAcquisition();
	
TCVN_CS_ACQUIRING:

	hr := fbCamera.GetCurrentImage(ipImageIn);

	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
	
		// Create Result Image
		hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_GRAY_TO_RGB, hr);
	
		// Execute the Barcode Reading Function with EAN13 selected monitored by the Watchdog-Function 
		hrWD := F_VN_StartRelWatchdog(tStop, S_OK);
			hr := F_VN_ReadBarcode(
					ipSrcImage			:=	ipImageIn, 
					ipDecodedData		:=	ipCodeDecodedList, 
					eBarcodeType		:=	ETcVnBarcodeType.TCVN_BT_EAN13, 
					hrPrev				:=	hr
			);
		hrWD := F_VN_StopWatchdog(hrWD, tRest => tRest);
		
		// Handle return-code
		IF hr = S_OK THEN
			// Prepare code result in string
			hr := F_VN_ExportSubContainer_String(ipCodeDecodedList, 0, sCodeAsString, 255, hr);
			sResultText := CONCAT('Code: ', sCodeAsString);
		ELSE
			// Check for succeeded return codes or add specific error handling 
			CASE hr OF
				S_FALSE:
					sResultText := 'No code found...';

				S_WATCHDOG_TIMEOUT:
					sResultText := 'Cancelled by watchdog...';
			ELSE
				// Extract error-code from HRESULT & react accordingly
				nReturnCode := DINT_TO_DWORD(hr) AND 16#FFF;
				sReturnCode := DWORD_TO_HEXSTR(nReturnCode, 3, FALSE);
				sResultText := CONCAT('Returncode ', sReturnCode);
			END_CASE
		END_IF
		// Write Result into Result Image
		hr := F_VN_PutTextExp(sResultText, ipImageRes, 50, 100, ETcVnFontType.TCVN_FT_HERSHEY_PLAIN, 4, aColorGreen, 3, TCVN_LT_4_CONNECTED, FALSE, S_OK);
				
		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		
		// Draw result image
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
	END_IF

TCVN_CS_ERROR:
	hr := fbCamera.Reset();
	
END_CASE
