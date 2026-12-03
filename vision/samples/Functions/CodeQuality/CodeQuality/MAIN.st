PROGRAM MAIN
VAR
	// Visualization parameters
	bEnableDetailedResultImage		:	BOOL;
	nMarginGradesTreshold			:	USINT := 3;
	nScanLineIndex					:	USINT := 0;

	// Camera control
	hr								:	HRESULT;
	fbCameraControl					:	FB_VN_FileSourceControl;
	eCameraState					:	ETcVnCameraState;
	sFileName						:	STRING;

	// Images
	ipImageIn						:	ITcVnImage;
	ipImageInDisp					:	ITcVnDisplayableImage;
	ipImageCodeResult				:	ITcVnImage;
	ipImageCodeResultDisp			:	ITcVnDisplayableImage;
	ipImageGradeResult				:	ITcVnImage;
	ipImageGradeResultDisp			:	ITcVnDisplayableImage;
	ipImageCustomVisualization		:	ITcVnImage;
	ipImageCustomVisualizationDisp	:	ITcVnDisplayableImage;
	stPixelFormat					:	TcVnPixelFormat;

	// Code type
	eCodeType						:	(BARCODE, DATAMATRIX, QRCODE, UNKNOWN);

	// Barcode grading parameters
	eBarcodeType					:	ETcVnBarcodeType;
	eSearchDirection				:	ETcVnBarcodeSearchDirection;
	aBarcodeGradeLabels				:	ARRAY[0..10] OF STRING := [
														'Decode',
														'Symbol Contrast',
														'Minimum Reflectance',
														'Minimum Edge Contrast',
														'Modulation',
														'Defects',
														'Decodability',
														'Overall Grade'];
	// 2D code grading parameters
	fModuleWidth					:	REAL;
	aDMGradeLabels					:	ARRAY[0..10] OF STRING := [	
														'Decode', 
														'Symbol Contrast', 
														'Modulation', 
														'Reflectance Margin', 
														'Fixed Pattern Damage', 
														'Axial Nonuniformity', 
														'Grid Nonuniformity', 
														'Unused Error Correction', 
														'Overall Grade'];
	aQRGradeLabels					:	ARRAY[0..10] OF STRING := [
														'Decode',
														'Symbol Contrast',
														'Modulation',
														'Reflectance Margin',
														'Fixed Pattern Damage',
														'Axial Nonuniformity',
														'Grid Nonuniformity',
														'Unused Error Correction',
														'Format Info',
														'Version Info',
														'Overall Grade'];
	// Grading results
	hrGrade							:	HRESULT;
	ipDecodedData					:	ITcVnContainer;
	stCodeGrades1D					:	TcVnCodeGrades1D;
	stCodeGradesDM					:	TcVnCodeGradesDM;
	stCodeGradesQR					:	TcVnCodeGradesQR;
	fGradeOverallResult				:	REAL;
	ipResultVisualization			:	ITcVnImage;
	ipContour						:	ITcVnContainer;
	fRotationAngleDeg				:	REAL;
	ipScanLineInfo					:	ITcVnContainer;
	ipMarginGrades					:	ITcVnContainer;
	aGrades							:	ARRAY[0..10] OF REAL;
	nMaxNumberOGrades				:	UDINT; 
	nMaxTextLength					:	UDINT;
	nNumberOfBadModules				:	ULINT;

	// Visualization
	sCodeResult						:	STRING(255);
	sText							:	STRING(255);
	aColorGreen						:	TcVnArray4_LREAL := [0, 255, 0];
	aColorBlue						:	TcVnArray4_LREAL := [0, 165, 255];
	fIntensityProfileHeight			:	REAL := 511;

	// Watchdog
	hrWD							:	HRESULT;
	tStop							:	DINT := 50_000;
	tRest							:	DINT;
END_VAR

// ---- Implementation ----


// SAMPLE - Code Quality
// -------------------------------------------------------

// Steps To Do:
// ------------
// 1. Add the images to the FileSource1 control
// 2. Activate the configuration -> Start TwinCAT system and PLC to run
// 3. Watch the results in the ADS Image Watch
// 4. Set bEnableDetailedResultImage to display a detailed result image
// 5. Compare the different result and custom visualization images
// If ipResultVisualization, ipScanLineInfo or ipMarginGrades are not required, set to 0, which saves processing time of the function or the additional evaluation

// Get camera state
eCameraState := fbCameraControl.GetState();

// CameraControl is in error state
IF eCameraState = TCVN_CS_ERROR THEN
	hr := fbCameraControl.Reset();

// Camera not yet streaming
ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.StartAcquisition();

// Camera streaming
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN
	// Get current image and filename
	hr := fbCameraControl.GetCurrentImageAndFileName(ipImage := ipImageIn, sFileName := sFileName, nMaxLen := 80);

	// Check if new image was received
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN

		// Check if the input image matches the implementation of the sample code; a 1-channel gray value image is expected.
		// Alternatively implement the needed color space transformation yourself.
		hr := F_VN_GetPixelFormat(ipImageIn, stPixelFormat, hr);
		IF stPixelFormat.nChannels <> 1 OR stPixelFormat.ePixelEncoding <> TCVN_PE_NONE THEN
			hr := Tc2_System.E_HRESULTAdsErr.INCOMPATIBLE;
		END_IF

		// Get code type from filename
		IF INT_TO_BOOL(Find(sFileName, 'Code128')) THEN
			eCodeType := BARCODE;
			eBarcodeType := TCVN_BT_CODE128;
		ELSIF INT_TO_BOOL(Find(sFileName, 'EAN13')) THEN
			eCodeType := BARCODE;
			eBarcodeType := TCVN_BT_EAN13;
		ELSIF INT_TO_BOOL(Find(sFileName, 'DM')) THEN
			eCodeType := DATAMATRIX;
		ELSIF INT_TO_BOOL(Find(sFileName, 'QR')) THEN
			eCodeType := QRCODE;
		ELSE
			eCodeType := UNKNOWN;
		END_IF

		hrWD := F_VN_StartRelWatchdog(tStop, S_OK);

			// Grade code based on code type
			CASE eCodeType OF
				BARCODE:
					// Grade 1D barcode
					hrGrade := F_VN_GradeBarcodeExp(
									ipSrcImage				:= ipImageIn,
									ipDecodedData			:= ipDecodedData,
									stCodeGrades			:= stCodeGrades1D,
									eBarcodeType			:= eBarcodeType,
									eSearchDirection		:= eSearchDirection,
									ipResultVisualization	:= ipResultVisualization,
									ipScanLineInfo			:= ipScanLineInfo,
									ipContour				:= ipContour,
									hrPrev					:= hr,
									fAngleDeg				=> fRotationAngleDeg);

					// Get overall result grade
					fGradeOverallResult := stCodeGrades1D.fOverall;

				DATAMATRIX:
					// Set module with according to image resoulution
					IF INT_TO_BOOL(Find(sFileName, '1')) OR INT_TO_BOOL(Find(sFileName, '2')) THEN 
						fModuleWidth := 4;
					ELSE
						fModuleWidth := 9;
					END_IF

					// Grade 2D data matrix code
					hrGrade := F_VN_GradeDataMatrixCodeExp(
									ipSrcImage				:= ipImageIn,
									ipDecodedData			:= ipDecodedData,
									stCodeGrades			:= stCodeGradesDM,
									fModuleWidth			:= fModuleWidth,
									ipResultVisualization	:= ipResultVisualization,
									ipMarginGrades			:= ipMarginGrades,
									ipContour				:= ipContour,
									hrPrev					:= hr,
									fAngleDeg				=> fRotationAngleDeg);

					// Get overall result grade
					fGradeOverallResult := USINT_TO_REAL(stCodeGradesDM.nOverall);

				QRCODE:
					// Set module with according to image resoulution
					fModuleWidth := 4;

					// Grade 2D QR code
					hrGrade := F_VN_GradeQRCodeExp(
									ipSrcImage				:= ipImageIn,
									ipDecodedData			:= ipDecodedData,
									stCodeGrades			:= stCodeGradesQR,
									fModuleWidth			:= fModuleWidth,
									ipResultVisualization	:= ipResultVisualization,
									ipMarginGrades			:= ipMarginGrades,
									ipContour				:= ipContour,
									hrPrev					:= hr,
									fAngleDeg				=> fRotationAngleDeg);

					// Get overall result grade
					fGradeOverallResult := USINT_TO_REAL(stCodeGradesQR.nOverall);

			ELSE
				// Unknown code type, skip grading
				hrGrade := Tc2_System.E_HRESULTAdsErr.NOTFOUND;
			END_CASE

		hrWD := F_VN_StopWatchdog(hrWD, tRest => tRest);
		
		IF SUCCEEDED(hrGrade) THEN
			// Export decoded data to string
			hr := F_VN_ExportContainer_String(ipDecodedData, sCodeResult, 255, hr);

			// Create code result image with contour and rotation angle
			hr := F_VN_ConvertColorSpace(ipImageIn, ipImageCodeResult, TCVN_CST_GRAY_TO_RGB, hr);
			hr := F_VN_DrawContours(ipContour, 0, ipImageCodeResult, aColorGreen, 2, hr);

			sText := CONCAT('Rotation angle: ', REAL_TO_STRING(fRotationAngleDeg));
			hr := F_VN_PutTextExp(sText, ipImageCodeResult, 5, 10, TCVN_FT_HERSHEY_SIMPLEX, 0.4, aColorBlue, 1, TCVN_LT_8_CONNECTED, FALSE, hr);

			// Create grade result and custom visualization based on code type
			CASE eCodeType OF
				BARCODE:
					// Grade result image
					IF bEnableDetailedResultImage THEN
						// Get the code-specific information
						nMaxNumberOGrades := 8; 
						nMaxTextLength:= 21 + 3;
						// Fill array with grade values
						aGrades[0] := stCodeGrades1D.fDecode;
						aGrades[1] := stCodeGrades1D.fSymbolContrast;
						aGrades[2] := stCodeGrades1D.fMinReflectance;
						aGrades[3] := stCodeGrades1D.fMinEdgeContrast;
						aGrades[4] := stCodeGrades1D.fModulation;
						aGrades[5] := stCodeGrades1D.fDefects;
						aGrades[6] := stCodeGrades1D.fDecodability;
						aGrades[7] := stCodeGrades1D.fOverall;

						hr := F_VisualizeDetailedGradingResults(ipResultVisualization, aGrades, aBarcodeGradeLabels, nMaxNumberOGrades, nMaxTextLength, ipImageGradeResult, 0, hr);
					ELSE
						hr := F_VisualizeGradingResult(ipResultVisualization, fGradeOverallResult, ipImageGradeResult, hr);
					END_IF

					// Scan line intensity profile
					hr := F_VisualizeScanLineIntensityProfile(ipImageIn, ipScanLineInfo, nScanLineIndex, fRotationAngleDeg, fIntensityProfileHeight, ipImageCustomVisualization, hr);

				DATAMATRIX:
					// Grade result image
					IF bEnableDetailedResultImage THEN
						// Get the code-specific information
						nMaxNumberOGrades := 9; 
						nMaxTextLength:= 23 + 3;
						aGrades[0] := stCodeGradesDM.nDecode;
						aGrades[1] := stCodeGradesDM.nSymbolContrast;
						aGrades[2] := stCodeGradesDM.nModulation;
						aGrades[3] := stCodeGradesDM.nReflectanceMargin;
						aGrades[4] := stCodeGradesDM.nFixedPatternDamage;
						aGrades[5] := stCodeGradesDM.nAxialNonuniformity;
						aGrades[6] := stCodeGradesDM.nGridNonuniformity;
						aGrades[7] := stCodeGradesDM.nUnusedErrorCorrection;
						aGrades[8] := stCodeGradesDM.nOverall;					
						hr := F_CountBadModules(ipMarginGrades, 3, nNumberOfBadModules, hr);

						hr := F_VisualizeDetailedGradingResults(ipResultVisualization, aGrades, aDMGradeLabels, nMaxNumberOGrades, nMaxTextLength, ipImageGradeResult, nNumberOfBadModules, hr);						
					ELSE
						hr := F_VisualizeGradingResult(ipResultVisualization, fGradeOverallResult, ipImageGradeResult, hr);
					END_IF

					// Custom margin grades visualization
					hr := F_VisualizeMarginGrades(ipImageIn, ipMarginGrades, nMarginGradesTreshold, ipImageCustomVisualization, hr);

				QRCODE:
					// Grade result image
					IF bEnableDetailedResultImage THEN
						// Get the code-specific information
						nMaxNumberOGrades := 11; 
						nMaxTextLength:= 23 + 3;
						aGrades[0]  := stCodeGradesQR.nDecode;
						aGrades[1]  := stCodeGradesQR.nSymbolContrast;
						aGrades[2]  := stCodeGradesQR.nModulation;
						aGrades[3]  := stCodeGradesQR.nReflectanceMargin;
						aGrades[4]  := stCodeGradesQR.nFixedPatternDamage;
						aGrades[5]  := stCodeGradesQR.nAxialNonuniformity;
						aGrades[6]  := stCodeGradesQR.nGridNonuniformity;
						aGrades[7]  := stCodeGradesQR.nUnusedErrorCorrection;
						aGrades[8]  := stCodeGradesQR.nFormatInfo;
						aGrades[9]  := stCodeGradesQR.nVersionInfo;
						aGrades[10] := stCodeGradesQR.nOverall;
						hr := F_CountBadModules(ipMarginGrades, 3, nNumberOfBadModules, hr);

						hr := F_VisualizeDetailedGradingResults(ipResultVisualization, aGrades, aQRGradeLabels, nMaxNumberOGrades, nMaxTextLength, ipImageGradeResult, nNumberOfBadModules, hr);						
					ELSE
						hr := F_VisualizeGradingResult(ipResultVisualization, fGradeOverallResult, ipImageGradeResult, hr);
					END_IF

					// Custom margin grades visualization
					hr := F_VisualizeMarginGrades(ipImageIn, ipMarginGrades, nMarginGradesTreshold, ipImageCustomVisualization, hr);
			END_CASE
		END_IF

		// Convert images to displayable format
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, S_OK);
		hr := F_VN_TransformIntoDisplayableImage(ipImageCodeResult, ipImageCodeResultDisp, S_OK);
		hr := F_VN_TransformIntoDisplayableImage(ipImageGradeResult, ipImageGradeResultDisp, S_OK);
		hr := F_VN_TransformIntoDisplayableImage(ipImageCustomVisualization, ipImageCustomVisualizationDisp, hr);

		// Release interface pointers
		FW_SafeRelease(ADR(ipDecodedData));
		FW_SafeRelease(ADR(ipResultVisualization));
		FW_SafeRelease(ADR(ipContour));
		FW_SafeRelease(ADR(ipScanLineInfo));
		FW_SafeRelease(ADR(ipMarginGrades));
	END_IF
END_IF
