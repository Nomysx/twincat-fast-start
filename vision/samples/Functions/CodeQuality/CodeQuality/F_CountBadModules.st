// Counts modules with grade values below specified threshold in margin grades container
FUNCTION F_CountBadModules : HRESULT
VAR_INPUT
	ipMarginGrades		:	ITcVnContainer;		// Container with margin grades (TcVnVector3_REAL: x, y, grade)
	nGradeThreshold		:	USINT;				// Grade threshold (modules < threshold are counted as bad)
	nBadModuleCount		:	REFERENCE TO ULINT;	// Output: count of bad modules
	hrPrev				:	HRESULT;			// Result of previous operation
END_VAR
VAR
	hr					:	HRESULT;
	nNumberOfElements	:	ULINT;
	ipIterator			:	ITcVnForwardIterator;
	ipAccess			:	ITcVnAccess_TcVnVector3_REAL;
	aElement			:	TcVnVector3_REAL;
END_VAR

// ---- Implementation ----

// Check previous HRESULT
IF FAILED(hrPrev) THEN
	F_CountBadModules := hrPrev;
	RETURN;
END_IF

// Check if interface pointer are valid
IF ipMarginGrades = 0 OR NOT __ISVALIDREF(nBadModuleCount) THEN
	F_CountBadModules := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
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
			// Initialize count
			nBadModuleCount := 0;
			// Iterate through all margin grade elements
			WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO
				// Get current element [x-position, y-position, grade]
				hr := ipAccess.Get(aElement);

				// Check if grade is below threshold
				IF SUCCEEDED(hr) AND aElement[2] < nGradeThreshold THEN
					nBadModuleCount := nBadModuleCount + 1;
				END_IF

				// Move to next element
				hr := ipIterator.Increment();
			END_WHILE

			FW_SafeRelease(ADR(ipAccess));
		END_IF

		FW_SafeRelease(ADR(ipIterator));
	END_IF
END_IF

F_CountBadModules := hr;
