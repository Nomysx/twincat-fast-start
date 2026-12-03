// Creates intensity profile plot of selected scan line with grade threshold visualization
FUNCTION F_VisualizeScanLineIntensityProfile : HRESULT
VAR_INPUT
	ipImageIn				:	ITcVnImage;		// Source image containing the code
	ipScanLineInfo			:	ITcVnContainer;	// Container with scan line info
	nScanLineIndex			:	ULINT;			// Index of scan line to visualize
	fRotationAngleDeg		:	REAL;			// Code rotation angle in degrees (0, 90, 180, 270)
	fIntensityProfileHeight	:	REAL;			// Height of intensity profile plot in pixels
	ipImageOut				:	REFERENCE TO ITcVnImage; // Output intensity profile visualization
	hrPrev					:	HRESULT;		// Result of previous operation
END_VAR
VAR CONSTANT
	nMaxScanLines			:	UDINT := 10;	// Maximum number of scan lines supported
END_VAR
VAR
	hr						:	HRESULT;
	stImageInfo				:	TcVnImageInfo;
	nNumberOfElements		:	ULINT;
	aScanLineInfo			:	ARRAY[0..nMaxScanLines-1] OF TcVnVector3_REAL;
	aStartPoint				:	TcVnPoint2_REAL;
	aEndPoint				:	TcVnPoint2_REAL;
	aThresholdLine			:	TcVnVector4_DINT;
	aColorWhite				:	TcVnArray4_LREAL := [255, 255, 255];
	fScanLineGrade			:	LREAL; // Grade value of selected scan line
	sText					:	STRING(255);
END_VAR

// ---- Implementation ----

// Check previous HRESULT
IF FAILED(hrPrev) THEN
	F_VisualizeScanLineIntensityProfile := hrPrev;
	RETURN;
END_IF

// Check if interface pointer are valid
IF ipImageIn = 0 OR ipScanLineInfo = 0 OR NOT __ISVALIDREF(ipImageOut) THEN
	F_VisualizeScanLineIntensityProfile := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Get number of scan line elements
hr := F_VN_GetNumberOfElements(ipScanLineInfo, nNumberOfElements, hr);

// Validate element count is within defined range
IF nNumberOfElements > 0 AND nNumberOfElements <= nMaxScanLines THEN
	// Export container data to array for indexed access
	hr := F_VN_ExportContainer(ipScanLineInfo, ADR(aScanLineInfo), SIZEOF(aScanLineInfo), hr);

	// Limit scan line index to array bounds
	nScanLineIndex := LIMIT(0, nScanLineIndex, nMaxScanLines-1);

	// Get image dimensions
	hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);

	// Calculate start and end points based on code orientation
	IF fRotationAngleDeg = 0 OR fRotationAngleDeg = 180 THEN
		// Horizontal scan line (scan along row)
		aStartPoint[0] := 0;
		aStartPoint[1] := aScanLineInfo[nScanLineIndex][0];
		aEndPoint[0] := UDINT_TO_REAL(stImageInfo.nWidth - 1);
		aEndPoint[1] := aScanLineInfo[nScanLineIndex][0];
		// Threshold line x-coordinate (scaled by factor 2 for plot)
		aThresholdLine[2] := (UDINT_TO_DINT(stImageInfo.nWidth) - 1) * 2;
	ELSE
		// Vertical scan line (scan along column)
		aStartPoint[0] := aScanLineInfo[nScanLineIndex][0];
		aStartPoint[1] := 0;
		aEndPoint[0] := aScanLineInfo[nScanLineIndex][0];
		aEndPoint[1] := UDINT_TO_REAL(stImageInfo.nHeight - 1);
		// Threshold line x-coordinate (scaled by factor 2 for plot)
		aThresholdLine[2] := (UDINT_TO_DINT(stImageInfo.nHeight) - 1) * 2;
	END_IF

	// Calculate threshold line coordinates, Y-coordinate inverted (bottom-origin) and scaled by 2 
	aThresholdLine[0] := 0;
	aThresholdLine[1] := REAL_TO_DINT(fIntensityProfileHeight - 1 - (aScanLineInfo[nScanLineIndex][2] * 2));
	aThresholdLine[3] := aThresholdLine[1];

	// Create intensity profile plot and draw the threshold line
	hr := F_VN_PlotIntensityProfile(ipImageIn, ipImageOut, aStartPoint, aEndPoint, hr);
	hr := F_VN_DrawLine_TcVnVector4_DINT(aThresholdLine, ipImageOut, aColorWhite, 2, hr);

	// Display grade text on image
	fScanLineGrade := aScanLineInfo[nScanLineIndex][1];
	sText := CONCAT('Grade: ', LREAL_TO_FMTSTR(fScanLineGrade, 1, TRUE));
	hr := F_VN_PutTextExp(sText, ipImageOut, 5, 30, TCVN_FT_HERSHEY_SIMPLEX, 1.0, aColorWhite, 2, TCVN_LT_8_CONNECTED, FALSE, hr);
END_IF

F_VisualizeScanLineIntensityProfile := hr;
