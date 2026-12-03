PROGRAM MAIN
VAR
	// Template matching parameters
	bUseRotationSteps			:	BOOL					:= TRUE;
	bShowMatchValue				:	BOOL					:= TRUE;
	bShowRotationValue			:	BOOL					:= TRUE;
	fMatchThreshold				:	REAL					:= 0.94;
	nProjections				:	UDINT					:= 15;
	nRotations					:	UDINT					:= 32;
	fScaleFactor				:	REAL					:= 0.225;
	eInterpolationType			:	ETcVnInterpolationType	:= TCVN_IT_BILINEAR;

	// Template matching with angle range specific parameters.
	nAngles						:	UDINT					:= 16;
	fStartAngle					:	LREAL					:= -90;
	fStopAngle					:	LREAL					:= 90;

	// Load template
	bTemplateLoaded				:	BOOL := FALSE;
	sFolderPath					:	STRING(255) := 'C:\Git\TF7xxx_Samples\Images\Functions\ImageAnalysis\ObjectDetection\TF7xxx_FindTemplateWalsh\';
	sTemplateFileName			:	STRING(255) := 'Template01.png';
	sFilePath					:	STRING(255);
	fbReadTemplate				:	FB_VN_ReadImage := (nTimeout:= T#1S);
	nTemplateReturnCode			:	UDINT;	

	// Template images
	ipImageTemplate				:	ITcVnImage;
	ipImageTemplateDisp			:	ITcVnDisplayableImage;
	ipImageTemplateScaled		:	ITcVnImage;
	ipImageTemplateScaledDisp	:	ITcVnDisplayableImage;
	stTemplateInfo		  		:	TcVnImageInfo;

	// Camera control
	hr							:	HRESULT;
	fbCameraControl				:	FB_VN_SimpleCameraControl;
	eCameraState				:	ETcVnCameraState;

	// Image processing	
	ipImageIn					:	ITcVnImage;
	ipImageInDisp				:	ITcVnDisplayableImage;
	ipImageInScaled				:	ITcVnImage;
	ipImageInScaledDisp			:	ITcVnDisplayableImage;
	ipImageResult				:	ITcVnImage;
	ipImageResultDisp			:	ITcVnDisplayableImage;
	stImageInfo					:	TcVnImageInfo;

	// Template matching results
	hrMatch						:	HRESULT;
	stMatchingRoi				:	TcVnRectangle_UDINT := (nX := 150, nY := 150, nWidth := 740, nHeight := 650);
	ipMatches					:	ITcVnContainer;
	ipMatchValues				:	ITcVnContainer;
	stMatchRectangle			:	TcVnRotatedRectangle;
	fMatchValue					:	REAL;
	nNumberOfMatches			:	ULINT;
	nMatchIdx					:	ULINT;

	// Color and Drawing
	sStatusText					:	STRING;
	aColorGreen					:	TcVnVector4_LREAL := [0, 255, 0];
	aColorBlue					:	TcVnVector4_LREAL := [0, 0, 255];
	aColorWhite					:	TcVnVector4_LREAL := [255, 255, 255];
	aColorBlack					:	TcVnVector4_LREAL := [0, 0, 0];
	aColorOrange				:	TcVnVector4_LREAL := [255, 140, 0];

	// Execution time
	tStartDC					:	T_DCTIME64;
	tStopDetectDC				:	T_DCTIME64;
	fExecutionTime_ms			:	LREAL;
END_VAR

// ---- Implementation ----


// Sample: Walsh Match Template
// ----------------------------------------

// Steps to do:
// 1. Set sFolderPath to the location of the template images
// 2. Add the sample images to FileSource1
// 3. Activate the configuration -> Start TwinCAT system and PLC to run -> watch the results in the ADS Image Watch
// 4. Set bShowMatchValue or bShowRotationValue to FALSE to disable the value labels for each match on the result image
// 5. View the scaled images (ipImageTemplateScaledDisp, ipImageInScaled) to check the downsampled images used for matching
// 6. Set bUseRotationSteps to FALSE to use the angle range function with a limited angle range for matching (e.g., ±90°)
// 7. To change the template, update sTemplateFileName and set bTemplateLoaded to FALSE and adjust the matching parameters if neccessary

// Load template image from file
IF NOT bTemplateLoaded THEN

	IF NOT fbReadTemplate.bRead THEN
		// Set file path and image on first call of the read function block
		sFilePath := CONCAT(sFolderPath, sTemplateFileName);
		FW_SafeRelease(ADR(ipImageTemplate));
		fbReadTemplate(sFilePath := sFilePath, ipDestImage := ipImageTemplate, bRead := TRUE);
	ELSE
		fbReadTemplate(sFilePath := '');
	END_IF

	IF NOT fbReadTemplate.bBusy THEN
		fbReadTemplate(sFilePath := '', bRead := FALSE);

		IF NOT fbReadTemplate.bError THEN
			bTemplateLoaded := TRUE;
			// Convert template image to gray and display image
			hr := F_VN_GetImageInfo(ipImageTemplate, stTemplateInfo, S_OK);
			IF stTemplateInfo.stPixelFormat.nChannels = 3 AND stTemplateInfo.stPixelFormat.ePixelEncoding = TCVN_PE_NONE THEN
				hr := F_VN_ConvertColorSpace(ipImageTemplate, ipImageTemplate, TCVN_CST_RGB_TO_GRAY, S_OK);
				hr := F_VN_CopyIntoDisplayableImage(ipImageTemplate, ipImageTemplateDisp, S_OK);
			ELSIF stTemplateInfo.stPixelFormat.nChannels = 1 THEN
 				hr := F_VN_CopyIntoDisplayableImage(ipImageTemplate, ipImageTemplateDisp, S_OK);
			ELSE
				// Alternatively, implement the required color space transformation yourself
				hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
			END_IF
		END_IF
		nTemplateReturnCode := fbReadTemplate.nErrorId AND 16#FFF;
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

		IF SUCCEEDED(hr) AND ipImageIn <> 0 AND ipImageTemplate <> 0 THEN

			// Convert input image to gray and create result image
			hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);
			IF stImageInfo.stPixelFormat.nChannels = 3 AND stImageInfo.stPixelFormat.ePixelEncoding = TCVN_PE_NONE THEN
				// Transfer interface pointer
				FW_SafeRelease(ADR(ipImageResult));
				ipImageResult := ipImageIn;
				ipImageIn := 0;
				hr := F_VN_ConvertColorSpace(ipImageResult, ipImageIn, TCVN_CST_RGB_TO_GRAY, hr);
			ELSIF stImageInfo.stPixelFormat.nChannels = 1 THEN
				hr := F_VN_ConvertColorSpace(ipImageIn, ipImageResult, TCVN_CST_GRAY_TO_RGB, hr);
			ELSE
				// Alternatively, implement the required color space transformation yourself
				hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
			END_IF

			// Set Roi to reduce the calculation time and draw region to result image
			hr := F_VN_SetRoi_TcVnRectangle_UDINT(stMatchingRoi, ipImageIn, hr);
			hr := F_VN_DrawRectangle_TcVnRectangle_UDINT(stMatchingRoi, ipImageResult, aColorBlue, 2, hr);

			// For debugging purposes, create resized images for visualization of fScaleFactor
			hr := F_VN_ResizeImage(
						ipSrcImage 			:= ipImageIn,
						ipDestImage 		:= ipImageInScaled,
						nWidth 				:= TO_UDINT(fScaleFactor * TO_REAL(stImageInfo.nWidth)),
						nHeight 			:= TO_UDINT(fScaleFactor * TO_REAL(stImageInfo.nHeight)),
						eInterpolationType 	:= eInterpolationType,
						hrPrev 				:= hr);

			hr := F_VN_ResizeImage(
						ipSrcImage 			:= ipImageTemplate,
						ipDestImage 		:= ipImageTemplateScaled,
						nWidth 				:= TO_UDINT(fScaleFactor * TO_REAL(stTemplateInfo.nWidth)),
						nHeight 			:= TO_UDINT(fScaleFactor * TO_REAL(stTemplateInfo.nHeight)),
						eInterpolationType 	:= eInterpolationType,
						hrPrev 				:= hr);

			// Get DC start time
			tStartDC := F_GetActualDcTime64();

			IF bUseRotationSteps THEN
				// Use when object rotation is not specified to cover up to 360° range

				// Valid values for the number of rotations: 1 (0°), 2 (0° and 180°), 4 (0°, 90°, 180°, and 270°), 8 (0°, 45°, ..., 315°), 16 (0°, 22.5°, ..., 337.5°) and 32 (0°, 11.25°, ..., 348.75°)
				// Set value to the next lower valid rotation step
				CASE nRotations OF
					0..1:   nRotations := 1;
					2..3:   nRotations := 2;
					4..7:   nRotations := 4;
					8..15:  nRotations := 8;
					16..31: nRotations := 16;
				ELSE
					nRotations := 32;
				END_CASE

				hrMatch := F_VN_FindTemplateWalshExp(
								ipSrcImage			:= ipImageIn,
								ipTemplateImage 	:= ipImageTemplate,
								ipMatches			:= ipMatches,
								fMatchThreshold 	:= fMatchThreshold,
								nProjections		:= nProjections,
								eOptions			:= TCVN_FTWO_FUSE_MATCHES OR TCVN_FTWO_ROTATED_RECTANGLE,
								nRotations			:= nRotations,
								fScaleFactor		:= fScaleFactor,
								eInterpolationType	:= eInterpolationType,
								ipMatchValues		:= ipMatchValues,
								hrPrev				:= hr);
			ELSE
				// Use when rotation range can be limited (e.g. ±45°)
				hrMatch := F_VN_FindTemplateWalshExp_AngleRange(
								ipSrcImage			:= ipImageIn,
								ipTemplateImage		:= ipImageTemplate,
								ipMatches			:= ipMatches,
								fMatchThreshold		:= fMatchThreshold,
								nProjections		:= nProjections,
								fStartAngle			:= fStartAngle,
								fStopAngle			:= fStopAngle,
								nAngles				:= nAngles,
								eOptions			:= TCVN_FTWO_FUSE_MATCHES OR TCVN_FTWO_ROTATED_RECTANGLE,
								fScaleFactor		:= fScaleFactor,
								eInterpolationType	:= eInterpolationType,
								ipMatchValues		:= ipMatchValues,
								hrPrev				:= hr);

				// Write information about angle range limitiation on the result image
				sStatusText := CONCAT(CONCAT(CONCAT(CONCAT('Angle range (', LREAL_TO_FMTSTR(fStartAngle, 1, TRUE)), ','), LREAL_TO_FMTSTR(fStopAngle, 1, TRUE)), ') limited!');
				hr := F_VN_PutLabelExp(sStatusText, ipImageResult, 330, 23, 2.2, 2, TCVN_FT_HERSHEY_PLAIN, aColorOrange, aColorWhite, TCVN_LT_8_CONNECTED, S_OK);
			END_IF

			// Get DC stop time
			tStopDetectDC := F_GetActualDcTime64();
			fExecutionTime_ms := ULINT_TO_LREAL(tStopDetectDC - tStartDC) / 1000000.0;

			IF hrMatch = S_OK THEN
				hr := F_VN_GetNumberOfElements(ipMatches, nNumberOfMatches, hr);

				IF nNumberOfMatches > 0 THEN
					// Write the number of matches into result image
					sStatusText := CONCAT('Matches: ', ULINT_TO_STRING(nNumberOfMatches));

					FOR nMatchIdx := 0 TO nNumberOfMatches - 1 DO
						// Get match region
						hr := F_VN_GetAt_TcVnRotatedRectangle(ipMatches, stMatchRectangle, nMatchIdx, hr);
						// Add ROI offeset
						stMatchRectangle.aCenter[0] := stMatchRectangle.aCenter[0] + UDINT_TO_REAL(stMatchingRoi.nX);
						stMatchRectangle.aCenter[1] := stMatchRectangle.aCenter[1] + UDINT_TO_REAL(stMatchingRoi.nY);

						// Get match value
						hr := F_VN_GetAt_REAL(ipMatchValues, fMatchValue, nMatchIdx, hr);

						// Draw matches on result image
						hr := F_DrawMatchResult(stMatchRectangle, ipImageResult, bShowRotationValue, bShowMatchValue, fMatchValue, 3, 1.2, aColorGreen, aColorOrange, hr);
					END_FOR
				ELSE
					sStatusText := 'No matches';
				END_IF
			ELSIF hrMatch = Tc2_System.E_HRESULTAdsErr.NOTFOUND THEN
				sStatusText := 'No matches';
			ELSE
				// Last 3 hex digits of HRESULT
				sStatusText := CONCAT('HRESULT: 0x',  DWORD_TO_HEXSTR((TO_DWORD(hrMatch) AND 16#FFF), 3, FALSE));
			END_IF

			// Draw status text
			hr := F_VN_PutLabelExp(sStatusText, ipImageResult, 0, 32, 3, 3, TCVN_FT_HERSHEY_PLAIN, aColorBlack, aColorWhite, TCVN_LT_8_CONNECTED, S_OK);

			// Display images
			hr := F_VN_ResetRoi(ipImageIn, S_OK);
			hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, S_OK);
			hr := F_VN_TransformIntoDisplayableImage(ipImageResult, ipImageResultDisp, S_OK);
			hr := F_VN_TransformIntoDisplayableImage(ipImageInScaled, ipImageInScaledDisp, hr);
			hr := F_VN_TransformIntoDisplayableImage(ipImageTemplateScaled, ipImageTemplateScaledDisp, hr);

			// Release container resources
			FW_SafeRelease(ADR(ipMatches));
			FW_SafeRelease(ADR(ipMatchValues));
		END_IF

	TCVN_CS_ERROR:
		hr := fbCameraControl.Reset();
END_CASE
