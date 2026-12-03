// Creates display image with source image and white text area for grade visualization
FUNCTION F_CreateGradeDisplayImage : HRESULT
VAR_INPUT
	ipSourceImage		:	ITcVnImage;		// Source image to be displayed
	nGradeCount			:	UDINT;			// Number of grade lines to display
	fFontScale			:	LREAL;			// Font scale factor for text sizing
	nMaxTextLength		:	UDINT;			// Maximum text length in characters
	ipResultImage		:	REFERENCE TO ITcVnImage; // Output image with combined layout
	hrPrev				:	HRESULT;		// Result of previous operation
END_VAR
VAR CONSTANT
	fLineHeightFactor	:	LREAL := 35.0; // Line height scaling factor
	fMarginFactor		:	LREAL := 20.0; // Margin/padding scaling factor
	fCharWidthFactor	:	LREAL := 18.0; // Character width estimation factor
	fImageSpacingFactor	:	LREAL := 30.0; // Spacing between text area and image
	fImageOffsetFactor	:	LREAL := 15.0; // Image offset from result image edge
END_VAR
VAR
	hr					:	HRESULT;
	stImageInfo			:	TcVnImageInfo;
	nLineHeight			:	UDINT;
	nStartX				:	UDINT;
	nStartY				:	UDINT;
	nSeparatorSpacing	:	UDINT;
	nCharWidth			:	UDINT;
	nTextWidth			:	UDINT;
	nRequiredTextHeight	:	UDINT;
	nTotalWidth			:	UDINT;
	nTotalHeight		:	UDINT;
	aColorWhite			:	TcVnArray4_LREAL := [255, 255, 255];
END_VAR

// ---- Implementation ----

// Check previous HRESULT
IF FAILED(hrPrev) THEN
	F_CreateGradeDisplayImage := hrPrev;
	RETURN;
END_IF

// Check if interface pointer are valid
IF ipSourceImage = 0 OR NOT __ISVALIDREF(ipResultImage) THEN
	F_CreateGradeDisplayImage := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Get source image dimensions
hr := F_VN_GetImageInfo(ipSourceImage, stImageInfo, hr);

// Calculate text layout parameters based on font scale
nLineHeight := LREAL_TO_UDINT(fFontScale * fLineHeightFactor);
nStartX := LREAL_TO_UDINT(fFontScale * fMarginFactor);
nStartY := LREAL_TO_UDINT(fFontScale * fMarginFactor * 2.0);
nSeparatorSpacing := LREAL_TO_UDINT(fFontScale * fMarginFactor);

// Calculate text area width
nCharWidth := LREAL_TO_UDINT(fFontScale * fCharWidthFactor);
nTextWidth := (nMaxTextLength * nCharWidth) + (2 * nStartX);

// Calculate required height for all grade lines (including separator and margins)
nRequiredTextHeight := nStartY + ((nGradeCount - 1) * nLineHeight) + nSeparatorSpacing + nLineHeight + nStartY;

// Calculate total image dimensions
nTotalWidth := stImageInfo.nWidth + nTextWidth + LREAL_TO_UDINT(fFontScale * fImageSpacingFactor);
nTotalHeight := MAX(stImageInfo.nHeight + LREAL_TO_UDINT(fFontScale * fImageSpacingFactor), nRequiredTextHeight);

// Create result image with white background
hr := F_VN_CreateImageAndSetPixels(ipResultImage, nTotalWidth, nTotalHeight, TCVN_ET_USINT, 3, aColorWhite, hr);

// Copy source image to right side of result image
hr := F_VN_CopyImageRegionToRegion(ipSourceImage, 0, 0, stImageInfo.nWidth, stImageInfo.nHeight, ipResultImage, nTextWidth + LREAL_TO_UDINT(fFontScale * fImageOffsetFactor), LREAL_TO_UDINT(fFontScale * fImageOffsetFactor), hr);

F_CreateGradeDisplayImage := hr;
