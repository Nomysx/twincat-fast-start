// Creates visualization image with code grade result displayed as colored text
FUNCTION F_VisualizeGradingResult : HRESULT
VAR_INPUT
	ipImageIn		:	ITcVnImage; 				// Source image containing the code
	fGradeOverall	:	REAL; 						// Code quality grade value (0.0-4.0)
	ipImageOut		:	REFERENCE TO ITcVnImage;	// Output image with grade visualization
	hrPrev			:	HRESULT;		 			// Result of previous operation
END_VAR
VAR
	hr				:	HRESULT;
	stImageInfo		:	TcVnImageInfo;
	nBorderLeft		:	UDINT := 30;
	nBorderRight	:	UDINT := 30;
	nBorderTop		:	UDINT := 70;
	nBorderBottom	:	UDINT := 10;
	fFontScale		:	LREAL;
	aColorWhite		:	TcVnArray4_LREAL := [255, 255, 255];
	aTextColor		:	TcVnArray4_LREAL;
	sGradeText		:	STRING(255);
END_VAR

// ---- Implementation ----

// Check previous HRESULT
IF FAILED(hrPrev) THEN
	F_VisualizeGradingResult := hrPrev;
	RETURN;
END_IF

// Check if interface pointer are valid
IF ipImageIn = 0 OR NOT __ISVALIDREF(ipImageOut) THEN
	F_VisualizeGradingResult := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Get image information and create output image with border for grade text 
hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);
hr := F_VN_CreateImageAndSetPixels(ipImageOut, stImageInfo.nWidth + nBorderLeft + nBorderRight, stImageInfo.nHeight + nBorderTop + nBorderBottom, TCVN_ET_USINT, 3, aColorWhite, hr);

// Copy source image to center of output image
hr := F_VN_CopyImageRegionToRegion(ipImageIn, 0, 0, stImageInfo.nWidth, stImageInfo.nHeight, ipImageOut, nBorderLeft, nBorderTop, hr);

// Get color based on grade value
aTextColor := F_GetGradeColor(fGradeOverall);

// Display grade result on image
fFontScale := LIMIT(0.6, UDINT_TO_LREAL(stImageInfo.nWidth) * 0.0032, 2.2);
sGradeText := CONCAT('Code Grade: ', LREAL_TO_FMTSTR(fGradeOverall, 1, TRUE));
hr := F_VN_PutTextExp(sGradeText, ipImageOut, 20, 58, TCVN_FT_HERSHEY_SIMPLEX, fFontScale, aTextColor, 2, TCVN_LT_8_CONNECTED, FALSE, hr);

F_VisualizeGradingResult := hr;
