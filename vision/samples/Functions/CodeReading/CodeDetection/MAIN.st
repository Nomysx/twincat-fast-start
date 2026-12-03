PROGRAM MAIN
VAR
	// Code detection parameters
	eModelType				: 	ETcVnCodeDetectionModel := TCVN_CDM_DETECT_1_1;
	eCodeTypeSelection		: 	ETcVnCodeType := TCVN_CT_ANY;
	fWidthRatio				: 	REAL := 1.15;
	fHeightRatio			: 	REAL := 1.15;
	nMinWidthOffset			:	DINT := 10;
	nMinHeightOffset		:	DINT := 10;
	bDrawLabel				: 	BOOL := TRUE;

	// Initialization
	bInitialized			: 	BOOL := FALSE;
	eInitializedModelType	: 	ETcVnCodeDetectionModel;
	fbInit					: 	FB_VN_InitializeFunction;
	nInitReturnCode			: 	UDINT;

	// Camera control
	hr						: 	HRESULT;
	fbCameraControl			: 	FB_VN_SimpleCameraControl;
	eCameraState			: 	ETcVnCameraState;

	// Image processing
	ipImageIn				: 	ITcVnImage;
	ipImageInDisp			: 	ITcVnDisplayableImage;
	ipImageResult			: 	ITcVnImage;
	ipImageResultDisp		: 	ITcVnDisplayableImage;
	ipImageModelInput		: 	ITcVnImage;
	ipImageModelInputDisp	: 	ITcVnDisplayableImage;
	stImageInfo				:	TcVnImageInfo;

	// Code detection results
	eCodeTypeResult			: 	ETcVnCodeType;
	ipCodeTypeResult		: 	ITcVnContainer;
	stRectangle				: 	TcVnRectangle;
	ipCodeRegions			: 	ITcVnContainer;
	nDetectedCodes			: 	ULINT;
	i						: 	ULINT;

	// Drawing configuration
	aColor					: 	TcVnVector4_LREAL;
	aColorCyan				: 	TcVnVector4_LREAL := [0, 255, 255];		// For 1D Barcode
	aColorMagenta			: 	TcVnVector4_LREAL := [255, 0, 255];		// For 2D Code
	aColorLime				: 	TcVnVector4_LREAL := [0, 255, 0];		// For QR Code
	aColorOrange			: 	TcVnVector4_LREAL := [255, 165, 0];		// For DataMatrix
	aColorViolet			: 	TcVnVector4_LREAL := [180, 0, 255];		// For DotCode
	aColorRed				: 	TcVnVector4_LREAL := [255, 0, 0];
	aColorWhite				: 	TcVnVector4_LREAL := [255, 255, 255];
	aColorBlack				: 	TcVnVector4_LREAL := [0, 0, 0];
	sStatusText				: 	STRING(255);
	sCodeTypeLabel			: 	STRING(255);
	fFontScale				:	LREAL;

	// Execution time
	tStartDC				: 	T_DCTIME64;
	tStopDetectDC			: 	T_DCTIME64;
	fDetectionDuration_ms	: 	LREAL;
END_VAR

// ---- Implementation ----


// SAMPLE - Neural Network Code Detection
//	-------------------------------------------------------

// Steps To Do:
// ------------
// 1. Add the sample images to the FileSource1 Control
// 2. Activate the Configuration -> Start TwinCAT System and PLC to run -> watch the results in the ADS Image Watch
// 3. Change eModelType to test accuracy/speed trade-off
// 4. Compare ipImageModelInputDisp (resized model input) vs ipImageInDisp (original)
// 5. Change eCodeTypeSelection to search only for specific code types

// Check for model type change and deinitialize if changed
IF bInitialized AND (eModelType <> eInitializedModelType) THEN
	F_VN_DeinitializeFunction(eFunction := TCVN_IF_CODEDETECTION, nOptions := eInitializedModelType, hrPrev := S_OK);
	bInitialized := FALSE;
END_IF

// Load code detection model
IF NOT bInitialized THEN
	fbInit(eFunction := TCVN_IF_CODEDETECTION, nOptions := eModelType, bStart := TRUE);

	IF NOT fbInit.bBusy THEN
		fbInit(bStart := FALSE);
		IF NOT fbInit.bError THEN
			bInitialized := TRUE;
			eInitializedModelType := eModelType; // Store successfully initialized model
			nInitReturnCode := fbInit.nErrorId AND 16#FFF;
		ELSE
			nInitReturnCode := fbInit.nErrorId AND 16#FFF;
		END_IF
	END_IF
END_IF

eCameraState := fbCameraControl.GetState();

CASE eCameraState OF

	// Start acquisition if not yet streaming
	TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
		hr := fbCameraControl.StartAcquisition();

	// Process images while streaming
	TCVN_CS_ACQUIRING:
		hr := fbCameraControl.GetCurrentImage(ipImageIn);

		IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN

			// Convert input image to RGB if neccessary and prepare result image
			hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);
			IF stImageInfo.stPixelFormat.ePixelEncoding <> TCVN_PE_NONE THEN
				// Alternatively, implement the required color space transformation yourself
				hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
			ELSIF stImageInfo.stPixelFormat.nChannels = 1 THEN
				hr := F_VN_ConvertColorSpace(ipImageIn, ipImageIn, TCVN_CST_GRAY_TO_RGB, hr);
				hr := F_VN_CopyImage(ipImageIn, ipImageResult, hr);
			ELSIF stImageInfo.stPixelFormat.nChannels = 3 THEN
				hr := F_VN_CopyImage(ipImageIn, ipImageResult, hr);
			ELSE
				// Alternatively, implement the required color space transformation yourself
				hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
			END_IF
			
			// For debugging purposes, create a resized image according to the selected model
			CASE eModelType OF
				TCVN_CDM_DETECT_1_1, TCVN_CDM_DETECT_2_1, TCVN_CDM_DETECT_3_1:
					hr := F_VN_ResizeImage(ipImageIn, ipImageModelInput, 224, 224, TCVN_IT_BILINEAR, hr);
					
				TCVN_CDM_DETECT_1_2, TCVN_CDM_DETECT_2_2, TCVN_CDM_DETECT_3_2:
					hr := F_VN_ResizeImage(ipImageIn, ipImageModelInput, 352, 256, TCVN_IT_BILINEAR, hr);
				
				TCVN_CDM_DETECT_1_3, TCVN_CDM_DETECT_2_3, TCVN_CDM_DETECT_3_3:
					hr := F_VN_ResizeImage(ipImageIn, ipImageModelInput, 416, 352, TCVN_IT_BILINEAR, hr);
			END_CASE

			IF bInitialized THEN
				// Get DC starttime
				tStartDC := F_GetActualDcTime64();
					// Detect codes using a neural network
					hr := F_VN_DetectCodesNeuralNetwork(
									ipSrcImage		:= ipImageIn,
									ipCodeRegions	:= ipCodeRegions,
									ipCodeTypes		:= ipCodeTypeResult,
									eModelType		:= eModelType,
									nCodeType		:= eCodeTypeSelection,
									hrPrev			:= hr);
				// Execution Time
				tStopDetectDC := F_GetActualDcTime64();
				fDetectionDuration_ms := ULINT_TO_LREAL(tStopDetectDC - tStartDC) / 1000000.0;
				
				IF hr = S_OK THEN
					// Get number of detecded codes
					hr := F_VN_GetNumberOfElements(ipCodeRegions, nDetectedCodes, hr);
					
					IF nDetectedCodes > 0 THEN
						// Write the number of detected codes into result image
						sStatusText := CONCAT('Codes detected: ', ULINT_TO_STRING(nDetectedCodes));
						
						FOR i := 0 TO nDetectedCodes - 1 DO
							// Get detected code type and region from the results
							hr := F_VN_GetAt_ULINT(ipCodeTypeResult, eCodeTypeResult, i, hr);
							hr := F_VN_GetAt_TcVnRectangle_DINT(ipCodeRegions, stRectangle, i, hr);
							
							// Enlarge detection region to to meet the respective code requirements for the quiet zone
							hr := F_VN_ResizeRegion_TcVnRectangle_DINT(
											stSrcRect			:= stRectangle,
											stDestRect			:= stRectangle,
											fWidthRatio			:= fWidthRatio,
											fHeightRatio		:= fHeightRatio,
											nMinWidthOffset		:= nMinWidthOffset,
											nMinHeightOffset	:= nMinHeightOffset,
											ipImage				:= ipImageIn,
											hrPrev				:= hr);
							
							// Set rectangle color and label text based on detected code type
							CASE eCodeTypeResult OF
								TCVN_CT_1D:
									aColor := aColorCyan;
									sCodeTypeLabel := '1D-Code';
									
								TCVN_CT_2D:
									aColor := aColorMagenta;
									sCodeTypeLabel := '2D-Code';
									
								TCVN_CT_QR:
									aColor := aColorLime;
									sCodeTypeLabel := 'QR-Code';
									
								TCVN_CT_DATAMATRIX:
									aColor := aColorOrange;
									sCodeTypeLabel := 'DataMatrix';
								
								TCVN_CT_DOTCODE:
									aColor := aColorViolet;
									sCodeTypeLabel := 'DotCode';
							END_CASE
							
							// Draw detected code region
							hr := F_VN_DrawRectangle_TcVnRectangle_DINT(stRectangle, ipImageResult, aColor, 6, hr);
							
							IF bDrawLabel THEN
								// Draw label with code type at top-left corner of rectangle
								fFontScale := LIMIT(0.8, UDINT_TO_LREAL(stImageInfo.nWidth) * 0.001, 2);
								hr := F_VN_PutLabelExp(
											sText               := sCodeTypeLabel, 
											ipDestImage         := ipImageResult, 
											nX                  := TO_UDINT(stRectangle.nX), 
											nY                  := TO_UDINT(stRectangle.nY), 
											fFontScale          := fFontScale, 
											nThickness          := 3, 
											eFontType           := TCVN_FT_HERSHEY_SIMPLEX, 
											aFontColor          := aColorWhite, 
											aBackgroundColor    := aColor, 
											eLineType           := TCVN_LT_8_CONNECTED, 
											hrPrev              := hr);
							END_IF
						END_FOR
					ELSE
						// Write the information into result image
						sStatusText := 'No code detected';
					END_IF
				ELSE
					IF hr = S_FAlSE THEN
						// Write the information into result image
						sStatusText := 'No code detected';
					ELSE
						// Write the last 3 hex digits of HRESULT into result image
						sStatusText := CONCAT('HRESULT: 0x',  DWORD_TO_HEXSTR((TO_DWORD(hr) AND 16#FFF), 3, FALSE));
					END_IF
				END_IF
			ELSE
				// Write the information into result image
				sStatusText := 'Model not initialized';
            END_IF
			
			// Draw label on result image
			fFontScale := LIMIT(1, UDINT_TO_LREAL(stImageInfo.nWidth) * 0.003, 5);
			hr := F_VN_PutLabelExp(sStatusText, ipImageResult, 0, 53, fFontScale, LREAL_TO_UDINT(fFontScale * 1.6), TCVN_FT_HERSHEY_PLAIN, aColorBlack, aColorWhite, TCVN_LT_8_CONNECTED, S_OK);
			
			// Transform images for display
			hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, S_OK);
			hr := F_VN_TransformIntoDisplayableImage(ipImageModelInput, ipImageModelInputDisp, hr);
			hr := F_VN_TransformIntoDisplayableImage(ipImageResult, ipImageResultDisp, hr);

			// Release container resources
			FW_SafeRelease(ADR(ipCodeTypeResult));
			FW_SafeRelease(ADR(ipCodeRegions));
		END_IF

	TCVN_CS_ERROR:
		hr := fbCameraControl.Reset();
END_CASE
