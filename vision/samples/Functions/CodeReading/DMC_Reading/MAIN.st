PROGRAM MAIN
VAR
	hr				:	HRESULT;
	
	fbCamera		:	FB_VN_SimpleCameraControl;
	eState			:	ETcVnCameraState;
	
	ipImageIn		:	ITcVnImage;
	ipImageInDisp	:	ITcVnDisplayableImage;
	
	ipImageRes		:	ITcVnImage;
	ipImageResDisp	:	ITcVnDisplayableImage;
	
	
	// Data Matrix Code
	ipCodeDecodedList	:	ITcVnContainer;
	ipCodeContourList	:	ITcVnContainer;
	sCodeAsString		: 	STRING(255);
		
	// Watchdog
    hrWD				:	HRESULT;
	tStop				:	DINT := 20000;
    tRest				:	DINT;
	
	// Output
	sText				:	STRING;
	
	// Color
	aColorRed			:	TcVnVector4_LREAL := [255, 0, 0];
	aColorBlack			:	TcVnVector4_LREAL := [0, 0, 0];
	aColorWhite			:	TcVnVector4_LREAL := [255, 255, 255];
END_VAR

// ---- Implementation ----

  	
//	Steps To Do:
//	------------
//	1. Add the sample images to the FileSource1

eState := fbCamera.GetState();

CASE eState OF
	
TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbCamera.StartAcquisition();
	
TCVN_CS_ACQUIRING:

	hr := fbCamera.GetCurrentImage(ipImageIn);

	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
		
		// Create Result Image
		hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_Gray_TO_RGB, hr);
	
		// Execute the DMC Code Reading Function monitored by the Watchdog function
		// --------------------------------------------------------------------------
		hrWD := F_VN_StartRelWatchdog(tStop, S_OK);
			hr := F_VN_ReadDataMatrixCodeExp(
				ipSrcImage		:=	ipImageIn,
				ipDecodedData	:=	ipCodeDecodedList,
				ipContours		:=	ipCodeContourList,
				nCodeNumber		:=	1,
				eSearchStrategy	:=	TCVN_CSS_ONLY_NOT_FLIPPED,
				hrPrev			:=	hr
			);
		hrWD := F_VN_StopWatchdog(hrWD, tRest => tRest);
		
		// Check if the function was executed successfully 
		IF hr = S_OK THEN
			// Export Code into String
			hr := F_VN_ExportSubContainer_String(ipCodeDecodedList, 0, sCodeAsString, 255, hr);		
			
			// Write Code into Result Image
			hr := F_VN_PutLabelExp(sCodeAsString, ipImageRes, 25, 50, 2, 2, ETcVnFontType.TCVN_FT_HERSHEY_PLAIN, aColorRed, aColorWhite, ETcVnLineType.TCVN_LT_8_CONNECTED, hr);
			
			// Draw Code Contour into Result Image
			hr := F_VN_DrawContours(ipCodeContourList, 0, ipImageRes, aColorRed, 3, hr);
		ELSE			
			// Write HRESULT into Result Image
			sText := CONCAT('Returncode ', DINT_TO_STRING(hr));
			hr := F_VN_PutLabelExp(sText, ipImageRes, 25, 50, 2, 2, ETcVnFontType.TCVN_FT_HERSHEY_PLAIN, aColorRed, aColorWhite, ETcVnLineType.TCVN_LT_8_CONNECTED, hr);
		END_IF
		
		// Write Code Reading proceeded time into Result Image
		sText := CONCAT(CONCAT('Time: ', DINT_TO_STRING(tStop - tRest)), 'us');
		hr := F_VN_PutLabelExp(sText, ipImageRes, 25, 80, 2, 2, ETcVnFontType.TCVN_FT_HERSHEY_PLAIN, aColorRed, aColorWhite, ETcVnLineType.TCVN_LT_8_CONNECTED, hr);

		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		
		// Disply Result Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
	END_IF

TCVN_CS_ERROR:
	hr := fbCamera.Reset();
	
END_CASE
