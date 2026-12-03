PROGRAM MAIN
VAR
	bInitialized 		: 	BOOL := FALSE;
	bDeinitialize		:	BOOL;
	bCheck				:	BOOL;
	fbInit 				: 	FB_VN_InitializeFunction;	
	nReturnCode			:   UDINT;
	
	hr					:	HRESULT;
	hrCheck				:	HRESULT;
	hrDeinitialize		:	HRESULT;
	hrOCR				:	HRESULT;
	fbCameraControl		:	FB_VN_FileSourceControl;
	eCameraState		:	ETcVnCameraState;
	sFileName 			: 	STRING;
	ImageCounter		:	UINT;

	stPixelFormat		:	TcVnPixelFormat;
	stRoi				:	TcVnRectangle_UDINT;
	fThreshold			:	LREAL;
	bInvertImage		:	BOOL := TRUE;
	
	ipOriginalImage		:	ITcVnImage; 
	ipBinaryImage		:	ITcVnImage; 
	ipThreshBorder		:	ITcVnImage;
	ipStructElem		: 	ITcvnImage;
	ipOriginImageDisp	:	ITcVnDisplayableImage;
	ipBinImageDisp		:	ITcVnDisplayableImage;
	ipThreshBorderDisp	:	ITcVnDisplayableImage;
	
	aRedColor			: 	TcVnVector4_LREAL := [255,0,0];
	aGreenColor			: 	TcVnVector4_LREAL := [0,255,0];
	aBlueColor			: 	TcVnVector4_LREAL := [0,0,255];
	aWhiteColor			: 	TcVnVector4_LREAL := [255,255,255];
	
	// OCR
	bUseExpFunction		:	BOOL := FALSE;
	ipOCRResult 		:	ITcVnContainer; (* Returns the detected characters (ContainerType_Vector_String_SINT) *)
	sText 				: 	STRING(255);
	nStringLenght		:	INT;

	// OCR Exp
	sPattern			:	STRING;			(* String template containing the format in which characters are presented *)
	eOcrOptions			:	UDINT;			(* Specifies which options must be applied to the function (ETcVnOcrOptions) *)
	ipBoundingBoxes		:	ITcVnContainer;	(* Returns the corresponding bounding boxes of the detected characters (ContainerType_Vector_TcVnRectangle_DINT, optional, set to 0 if not required) *)
	ipConfidences		:	ITcVnContainer;	(* Returns the corresponding classification confidences of the detected characters (ContainerType_Vector_REAL, optional, set to 0 if not required) *)
	fMinConfidence		:	REAL;			(* Returns the minimum value of the confidences *)
	
	nNumberOfElements	: 	ULINT;
	nIterator			: 	ULINT;
	aConfidences		:	ARRAY [0..11] OF REAL;
	stRectangle			:	TcVnRectangle_DINT;
END_VAR

// ---- Implementation ----


// SAMPLE - OCR (Optical Character Recognition)
//	-------------------------------------------------------

// Steps To Do:
// ------------
// 1. Add the sample images to the FileSource1 Control
// 2. Activate the Configuration -> Start TwinCAT System and PLC to run -> watch the results in the ADS Image Watch
// 3. Switch between OCR standard and expert function with bUseExpFunction

// Load OCR Model
IF NOT bInitialized THEN
	fbInit(eFunction := TCVN_IF_OCR, nOptions := ETcVnOcrModelType.TCVN_OMT_NUMBERS_SC_UCLETTERS OR ETcVnOcrModelType.TCVN_OMT_NUMBERS_SC OR ETcVnOcrModelType.TCVN_OMT_UCLETTERS, bStart := TRUE);
	
	IF NOT fbInit.bBusy THEN
		fbInit(bStart := FALSE);
		IF NOT fbInit.bError THEN
			bInitialized := TRUE;
			nReturnCode := fbInit.nErrorId AND 16#FFF;
		ELSE
			nReturnCode := fbInit.nErrorId AND 16#FFF;
		END_IF
	END_IF
END_IF

// Check if Model is initialized
IF bCheck THEN
	bCheck := FALSE;
	hrCheck := F_VN_CheckFunctionInitialization(eFunction := TCVN_IF_OCR, nOptions := ETcVnOcrModelType.TCVN_OMT_NUMBERS_SC, hrPrev := S_OK);
END_IF

// Unload OCR Model
IF bDeinitialize THEN
	bDeinitialize := FALSE;
	hrDeinitialize := F_VN_DeinitializeFunction(eFunction:= TCVN_IF_OCR, nOptions:= ETcVnOcrModelType.TCVN_OMT_NUMBERS_SC, hrPrev:= S_OK);
	bInitialized := FALSE;
END_IF

// Get Camera State
eCameraState := fbCameraControl.GetState();
	
// CameraControl is in error state, so try to reset the camera connection
IF eCameraState = TCVN_CS_ERROR THEN
	hr := fbCameraControl.Reset();

// Camera not yet streaming
ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.StartAcquisition();

// Camera streaming
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN	
	
	hr := fbCameraControl.GetCurrentImageAndFileName(ipImage := ipOriginalImage, sFileName := sFileName, 80);
	
	IF bInitialized AND SUCCEEDED(hr) AND ipOriginalImage <> 0 THEN
		
		ImageCounter := ImageCounter + 1;
		
		// Check pixel format and prepare work image
		hr := F_VN_GetPixelFormat(ipOriginalImage, stPixelFormat, hr);			
		IF stPixelFormat.nChannels = 3 AND stPixelFormat.ePixelEncoding = TCVN_PE_NONE THEN
			hr := F_VN_ConvertColorSpace(ipOriginalImage, ipBinaryImage, TCVN_CST_RGB_TO_GRAY, hr);			
		ELSE
			hr := F_VN_CopyImage(ipOriginalImage, ipBinaryImage, hr);
		END_IF
		
		// Helper funtion to get ROI and threshold value according to sample image
		F_GetROI(sFileName, stRoi, fThreshold, bInvertImage, sPattern);
			 
		// Set ROI and draw rectangle
		hr := F_VN_SetRoi_TcVnRectangle_UDINT(stRoi, ipBinaryImage, hr);
		hr := F_VN_DrawRectangle_TcVnRectangle_UDINT(stRoi, ipOriginalImage, aRedColor, 2, hr);
		
		// Filter Image 
		// Add or replace pre-processing functions if needed
		hr := F_VN_CreateStructuringElement(ipStructElem, ETcVnStructuringElementShape.TCVN_SES_RECTANGLE, 3,3, hr);
		hr := F_VN_MorphologicalOperator(ipBinaryImage, ipBinaryImage, ETcvnMorphologicalOperator.TCVN_MO_OPENING, ipStructElem, hr);	
		
		// Invert image depending on bright or dark text color 
		IF bInvertImage THEN
			hr := F_VN_Threshold(ipBinaryImage, ipBinaryImage, fThreshold, 255, TCVN_TT_BINARY_INV, hr);
		ELSE
			hr := F_VN_Threshold(ipBinaryImage, ipBinaryImage, fThreshold, 255, TCVN_TT_BINARY, hr);
		END_IF
		
		// Remove border objects
		hr := F_VN_BrightBorderObjects(ipBinaryImage, ipThreshBorder, hr);
		hr := F_VN_SubtractImages(ipBinaryImage, ipThreshBorder, ipBinaryImage, hr);
	
		// Read characters
		IF NOT bUseExpFunction THEN
			hrOCR := F_VN_OCR(
					ipSrcImage		:= ipBinaryImage,
					eModel			:= ETcVnOcrModelType.TCVN_OMT_NUMBERS_SC_UCLETTERS,
					ipCharacters	:= ipOCRResult,
					hrPrev			:= hr);
		ELSE
			hrOCR := F_VN_OCRExp(
					ipSrcImage		:= ipBinaryImage,
					eModel			:= ETcVnOcrModelType.TCVN_OMT_NUMBERS_SC or ETcVnOcrModelType.TCVN_OMT_UCLETTERS,
					ipCharacters	:= ipOCRResult, 
					sPattern		:= sPattern,
					eOcrOptions		:= eOcrOptions,
					ipBoundingBoxes	:= ipBoundingBoxes, 
					ipConfidences	:= ipConfidences,
					hrPrev			:= hr,
					fMinConfidence	=> fMinConfidence);
		END_IF
				
		// Check if characters were found
		hr := F_VN_GetNumberOfElements(ipOCRResult, nNumberOfElements, hrOCR);
		IF SUCCEEDED(hr) AND nNumberOfElements > 0 THEN
			// Export character to string
			hr := F_VN_ExportSubContainer_String(ipOCRResult, 0, sText, 255, hr);
			nStringLenght := LEN(sText);
			
			// Write text result to filtered and original image
			hr := F_VN_PutText(sText, ipBinaryImage, 12, 12, TCVN_FT_HERSHEY_PLAIN, 1, aWhiteColor, hr);
			hr := F_VN_PutText(sText, ipOriginalImage, stRoi.nX + 5, stRoi.nY + 25, TCVN_FT_HERSHEY_DUPLEX, 1, aGreenColor, hr);
			
			IF bUseExpFunction THEN 
				// Get number of Confidence elements and export them if array is large enough 
				MEMSET(ADR(aConfidences), 0, SIZEOF(aConfidences));
				hr := F_VN_GetNumberOfElements(ipConfidences, nNumberOfElements, hr);
				
				// Check if number of elements fits to array size
				IF nNumberOfElements > 0 AND nNumberOfElements <= 12 THEN
					hr := F_VN_ExportContainer(ipConfidences, ADR(aConfidences), SIZEOF(aConfidences), hr);
				END_IF
				
				// Get bounding box rectangle and draw it to filtered and original image
				hr := F_VN_GetNumberOfElements(ipBoundingBoxes, nNumberOfElements, hr);
				IF nNumberOfElements > 0 THEN
					FOR nIterator := 0 TO nNumberOfElements -1 DO
						hr := F_VN_GetAt_TcVnRectangle_DINT(ipBoundingBoxes, stRectangle, nIterator, hr);
						hr := F_VN_DrawRectangle_TcVnRectangle_DINT(stRectangle, ipBinaryImage, aWhiteColor, 1, hr);
						// Add ROI Offset
						stRectangle.nX := stRectangle.nX + UDINT_TO_DINT(stRoi.nX);
						stRectangle.nY := stRectangle.nY + UDINT_TO_DINT(stRoi.nY);
						hr := F_VN_DrawRectangle_TcVnRectangle_DINT(stRectangle, ipOriginalImage, aBlueColor, 1, hr);
					END_FOR
				END_IF
			END_IF
		END_IF
		
		// Display images
		hr := F_VN_TransformIntoDisplayableImage(ipOriginalImage, ipOriginImageDisp, S_OK);
		hr := F_VN_TransformIntoDisplayableImage(ipBinaryImage, ipBinImageDisp, S_OK);
		hr := F_VN_TransformIntoDisplayableImage(ipThreshBorder, ipThreshBorderDisp, S_OK);
		
		// Release Pointer
		hr := FW_SafeRelease(ADR(ipOCRResult));
		hr := FW_SafeRelease(ADR(ipBoundingBoxes));
		hr := FW_SafeRelease(ADR(ipConfidences));
	END_IF
END_IF
