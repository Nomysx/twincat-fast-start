// Draws a rotated rectangle with orientation arrow and optional match value
FUNCTION F_DrawMatchResult : HRESULT
VAR_INPUT
	stRectangle			:	TcVnRotatedRectangle;	// Rotated rectangle to visualize
	ipDestImage			:	ITcVnImage;				// Destination image for drawing
	bShowRotationValue	:	BOOL;					// Enable rotation value display
	bShowMatchValue		:	BOOL;					// Enable match value display
	fMatchValue			:	LREAL;					// Match value (0.0 to 1.0)
	nThickness			:	DINT;					// Line thickness in pixels
	fFontScale			:	LREAL;					// Font scale
	aColorRectangle		:	TcVnVector4_LREAL;		// Drawing color for the rectangle
	aColorArrow			:	TcVnVector4_LREAL;		// Drawing color for the arrow
	hrPrev				:	HRESULT;				// Result of previous operations
END_VAR
VAR
	aCorners			:	TcVnArray4_Point2_REAL;
	aBottomCenter		:	TcVnPoint2_REAL;
	aTopCenter			:	TcVnPoint2_REAL;
	aTopLeft			:	TcVnPoint2_REAL;
	i					:	INT;
	fSum				:	REAL;
	fMinSum				:	REAL := 1E8;
	aColorBlack			:	TcVnVector4_LREAL := [0, 0, 0];
	aColorWhite			:	TcVnVector4_LREAL := [255, 255, 255];
	sDisplayText		:	STRING(255);
	nTextX				:	UDINT;
	nTextY				:	UDINT;
	hr					:	HRESULT;
END_VAR

// ---- Implementation ----

// Check previous HRESULT
IF FAILED(hrPrev) THEN
	F_DrawMatchResult := hrPrev;
	RETURN;
END_IF

// Check if image interface pointer is valid
IF ipDestImage = 0 THEN
	F_DrawMatchResult := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Draw match region
hr := F_VN_DrawRotatedRectangle(stRectangle, ipDestImage, aColorRectangle, nThickness, hr);

// Get the 4 rectangle corner points and calculate start and end point for the arrow direction
hr := F_VN_RotatedRectangleCorners(stRectangle, aCorners, hr);

aBottomCenter[0] := (aCorners[0][0] + aCorners[3][0]) / 2.0;
aBottomCenter[1] := (aCorners[0][1] + aCorners[3][1]) / 2.0;

aTopCenter[0] := (aCorners[1][0] + aCorners[2][0]) / 2.0;
aTopCenter[1] := (aCorners[1][1] + aCorners[2][1]) / 2.0;

// Draw orientation arrow from bottom to top center
hr := F_VN_DrawArrowExp(REAL_TO_UDINT(aBottomCenter[0]), REAL_TO_UDINT(aBottomCenter[1]), REAL_TO_UDINT(aTopCenter[0]), REAL_TO_UDINT(aTopCenter[1]), ipDestImage, aColorArrow, nThickness, FALSE, TCVN_LT_8_CONNECTED, 0, 0.25, hr);

IF SUCCEEDED(hr) THEN
	// Find top left corner
	FOR i := 0 TO 3 DO
		fSum := aCorners[i][0] + aCorners[i][1];
		IF fSum < fMinSum THEN
			fMinSum := fSum;
			aTopLeft := aCorners[i];
		END_IF
	END_FOR

	// Set text position
	nTextX := REAL_TO_UDINT(aTopLeft[0]);
	nTextY := REAL_TO_UDINT(aTopLeft[1]) - DINT_TO_UDINT(nThickness);

	IF bShowRotationValue THEN
		// Draw angle result value
		sDisplayText := CONCAT('A: ',LREAL_TO_FMTSTR(REAL_TO_LREAL(stRectangle.fAngle), 1, TRUE));
		hr := F_VN_PutLabelExp(sDisplayText, ipDestImage, nTextX, nTextY, fFontScale, MAX(2, DINT_TO_UDINT(nThickness) / 2), TCVN_FT_HERSHEY_PLAIN, aColorBlack, aColorWhite, TCVN_LT_8_CONNECTED, hr);
		// Add offset for next label
		nTextY := nTextY - LREAL_TO_UDINT(14.0 * fFontScale);
	END_IF

	IF bShowMatchValue THEN
		// Draw macht result value
		sDisplayText := CONCAT('M: ',LREAL_TO_FMTSTR(fMatchValue, 3, TRUE));
		hr := F_VN_PutLabelExp(sDisplayText, ipDestImage, nTextX, nTextY, fFontScale, MAX(2, DINT_TO_UDINT(nThickness) / 2), TCVN_FT_HERSHEY_PLAIN, aColorBlack, aColorWhite, TCVN_LT_8_CONNECTED, hr);
	END_IF
END_IF

F_DrawMatchResult := hr;
