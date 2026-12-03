// Visualizes poor-quality modules by marking positions below grade threshold on image
FUNCTION F_VisualizeMarginGrades : HRESULT
VAR_INPUT
	ipImageIn			:	ITcVnImage;		// Source image containing the code
	ipMarginGrades		:	ITcVnContainer;	// Container with margin grades (TcVnVector3_REAL: x, y, grade)
	nGradeThreshold		:	USINT;			// Grade threshold for filtering (modules < threshold are marked)
	ipImageOut 			:	REFERENCE TO ITcVnImage; // Output visualization image with marked modules
	hrPrev				:	HRESULT;		// Result of previous operation
END_VAR
VAR
	hr					:	HRESULT;
	stImageInfo			:	TcVnImageInfo;
	nNumberOfElements	:	ULINT;
	ipIterator			:	ITcVnForwardIterator;
	ipAccess			:	ITcVnAccess_TcVnVector3_REAL;
	aElement			:	TcVnVector3_REAL;
	nNumberOfBadModules	:	ULINT;
	aColorBlue			:	TcVnArray4_LREAL := [255, 0, 0];
	aColor				:	TcVnArray4_LREAL;
	sText				:	STRING(255);
END_VAR

// ---- Implementation ----

// Check previous HRESULT
IF FAILED(hrPrev) THEN
	F_VisualizeMarginGrades := hrPrev;
	RETURN;
END_IF

// Check if interface pointer are valid
IF ipImageIn = 0 OR ipMarginGrades = 0 OR NOT __ISVALIDREF(ipImageOut) THEN
	F_VisualizeMarginGrades := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Get image information
hr := F_VN_GetImageInfo(ipImageIn, stImageInfo, hr);

// Convert to RGB if needed for color visualization
IF stImageInfo.stPixelFormat.nChannels = 1 THEN
	hr := F_VN_ConvertColorSpace(ipImageIn, ipImageOut, TCVN_CST_GRAY_TO_RGB, hr);
ELSIF stImageInfo.stPixelFormat.nChannels = 3 THEN
	hr := F_VN_CopyImage(ipImageIn, ipImageOut, hr);
END_IF

// Get number of margin grade elements
hr := F_VN_GetNumberOfElements(ipMarginGrades, nNumberOfElements, hr);

IF nNumberOfElements > 0 THEN
	// Get iterator for container traversal
	hr := F_VN_GetForwardIterator(ipMarginGrades, ipIterator, hr);

	IF SUCCEEDED(hr) AND ipIterator <> 0 THEN
		// Get access interface for TcVnVector3_REAL elements
		hr := ipIterator.TcQueryInterface(IID_ITcVnAccess_TcVnVector3_REAL, ADR(ipAccess));

		IF SUCCEEDED(hr) AND ipAccess <> 0 THEN
			// Iterate through all margin grade elements
			WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO
				// Get current element [x-position, y-position, grade]
				hr := ipAccess.Get(aElement);

				// Check if grade is below threshold
				IF aElement[2] < nGradeThreshold THEN
					// Get color based on grade value
					aColor := F_GetGradeColor(aElement[2]);

					// Draw marker at module position
					hr := F_VN_DrawPoint(REAL_TO_UDINT(aElement[0]),REAL_TO_UDINT(aElement[1]), ipImageOut, TCVN_DS_PLUS, aColor, hr);

					// Increment counter for bad modules
					nNumberOfBadModules := nNumberOfBadModules + 1;
				END_IF

				// Move to next element
				hr := ipIterator.Increment();
			END_WHILE

			FW_SafeRelease(ADR(ipAccess));
		END_IF

		FW_SafeRelease(ADR(ipIterator));
	END_IF

	// Write summary text on image
	sText := CONCAT(CONCAT(CONCAT('Modules < ', USINT_TO_STRING(nGradeThreshold)), ': '), ULINT_TO_STRING(nNumberOfBadModules));
	hr := F_VN_PutTextExp(sText, ipImageOut, 5, 10, TCVN_FT_HERSHEY_SIMPLEX, 0.4, aColorBlue, 1, TCVN_LT_8_CONNECTED, FALSE, hr);
END_IF

F_VisualizeMarginGrades := hr;
