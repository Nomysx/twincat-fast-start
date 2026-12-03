// Visualizes detailed code quality grades with color-coded text overlay
FUNCTION F_VisualizeDetailedGradingResults : HRESULT
VAR_INPUT
	ipImageIn			:	ITcVnImage; 			// Source image to be displayed (MONO or RGB)
	aGrades				:	ARRAY[0..10] OF REAL;	// Quality grades
	aGradeLabels		:	ARRAY[0..10] OF STRING;	// Quality grade labels
	nMaxNumberOfGrades	:	UDINT;					// Maximum number of quality grades
	nMaxTextLength		:	UDINT;					// Maximum number of label string length
	ipImageOut			:	REFERENCE TO ITcVnImage;// Output image with visualization
	nNumberOfBadModules	:	ULINT;					// Display the number of bad modules if needed
	hrPrev				:	HRESULT;				// Result of previous operation
END_VAR
VAR
	hr					:	HRESULT;
	ipImageRGB			:	ITcVnImage;
	stImageInfo			:	TcVnImageInfo;
	fFontScale			:	LREAL;
	nLineHeight			:	UDINT;
	nStartX				:	UDINT;
	nStartY				:	UDINT;
	nCurrentY			:	UDINT;
	nSeparatorSpacing	:	UDINT;
	nTextWidth			:	UDINT;
	nGradeIndex			:	UDINT;
	aColor				:	TcVnArray4_LREAL;
	sGradeText			:	STRING(255);
	aColorBlack			:	TcVnArray4_LREAL := [0, 0, 0];
END_VAR

// ---- Implementation ----

// Check previous HRESULT
IF FAILED(hrPrev) THEN
	F_VisualizeDetailedGradingResults := hrPrev;
	RETURN;
END_IF

// Check if interface pointer are valid
IF ipImageIn = 0 OR NOT __ISVALIDREF(ipImageOut) THEN
	F_VisualizeDetailedGradingResults := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Get image information
hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);

// Convert to RGB if needed
IF stImageInfo.stPixelFormat.nChannels = 1 THEN
	hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRGB, TCVN_CST_GRAY_TO_RGB, hr);
ELSIF stImageInfo.stPixelFormat.nChannels = 3 THEN
	ipImageRGB := ipImageIn;
	ipImageIn.TcAddRef();
END_IF

// Calculate optimal font scale
fFontScale := LIMIT(0.4, UDINT_TO_LREAL(stImageInfo.nHeight) * 0.002, 1.5);

// Create display image with overlay area
hr := F_CreateGradeDisplayImage(ipImageRGB, nMaxNumberOfGrades, fFontScale, nMaxTextLength, ipImageOut, hr);

// Calculate display positions
nLineHeight := LREAL_TO_UDINT(fFontScale * 35.0);
nStartX := LREAL_TO_UDINT(fFontScale * 20.0);
nStartY := LREAL_TO_UDINT(fFontScale * 40.0);
nSeparatorSpacing := LREAL_TO_UDINT(fFontScale * 20.0);
nTextWidth := (nMaxTextLength * LREAL_TO_UDINT(fFontScale * 18.0)) + (2 * nStartX);

// Display individual grade values
nCurrentY := nStartY;
FOR nGradeIndex := 0 TO nMaxNumberOfGrades - 2 DO
	aColor := F_GetGradeColor(aGrades[nGradeIndex]);
	sGradeText := CONCAT(CONCAT(aGradeLabels[nGradeIndex], ': '), REAL_TO_STRING(aGrades[nGradeIndex]));
	hr := F_VN_PutTextExp(sGradeText, ipImageOut, nStartX, nCurrentY, TCVN_FT_HERSHEY_SIMPLEX, fFontScale, aColor, 1, TCVN_LT_8_CONNECTED, FALSE, hr);
	nCurrentY := nCurrentY + nLineHeight;
END_FOR

// Add separator before overall grade
nCurrentY := nCurrentY + nSeparatorSpacing;
hr := F_VN_DrawLineExp(nStartX, nCurrentY - nLineHeight, nTextWidth - nStartX, nCurrentY - nLineHeight, ipImageOut, aColorBlack, 1, TCVN_LT_8_CONNECTED, 0, hr);
nCurrentY := nCurrentY + (nSeparatorSpacing / 2);

// Display overall grade with emphasis
aColor := F_GetGradeColor(aGrades[nMaxNumberOfGrades - 1]);
sGradeText := CONCAT(CONCAT(aGradeLabels[nMaxNumberOfGrades - 1], ': '), REAL_TO_STRING(aGrades[nMaxNumberOfGrades - 1]));
hr := F_VN_PutTextExp(sGradeText, ipImageOut, nStartX, nCurrentY, TCVN_FT_HERSHEY_DUPLEX, fFontScale, aColor, 1, TCVN_LT_8_CONNECTED, FALSE, hr);

// Display bad modules if available
IF nNumberOfBadModules > 0 THEN
	nCurrentY := nCurrentY + nLineHeight + nSeparatorSpacing;
	sGradeText := CONCAT('Modules (< Grade 3): ', ULINT_TO_STRING(nNumberOfBadModules));
	hr := F_VN_PutTextExp(sGradeText, ipImageOut, nStartX, nCurrentY, TCVN_FT_HERSHEY_DUPLEX, fFontScale, aColorBlack, 1, TCVN_LT_8_CONNECTED, FALSE, hr);
END_IF

FW_SafeRelease(ADR(ipImageRGB));
F_VisualizeDetailedGradingResults := hr;
