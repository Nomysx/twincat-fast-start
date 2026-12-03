(* Visualize one selected feature from a sample vector in a bar chart *)
FUNCTION F_VisualizeFeatures : HRESULT
VAR_INPUT
	ipSamplesTraining	: ITcVnContainer;
	nFeatureID			: UDINT;
	ipLabels			: ITcVnContainer;
	nDestImageWidth		: UDINT := 900;
	nDestImageHeight	: UDINT := 600;
	ipDestImageDisp		: REFERENCE TO ITcVnDisplayableImage;
	hrPrev				: HRESULT;
END_VAR
VAR
	hr					: HRESULT;
	ipChartImage		: ITcVnImage;
	ipIterator			: ITcVnForwardIterator;
	ipSample			: ITcVnContainer;
	ipFeatureVector		: ITcVnContainer;
	nNumberOfSamples	: ULINT;
	nNumberOfFeatures	: ULINT;
	fValue				: LREAL;
	fMax				: LREAL;
	fMin				: LREAL;
	fScale				: LREAL;
	nOffsetX			: UDINT := 20;
	nOffsetY			: UDINT;
	fGapRatio			: LREAL := 0.25;
	nBarGapWidth		: UDINT;
	nBarWidth			: UDINT;
	i					: ULINT;
	nBarHeight			: UDINT;
	nLabelID			: DINT;
	stRectangle			: TcVnRectangle_UDINT;
	nValuePositionY		: UDINT;
	nIndexPositionY		: UDINT;
	stext				: STRING;
	
	aColorBlack			: TcVnVector4_LREAL := [0, 0, 0];
	aColorWhite			: TcVnVector4_LREAL := [255, 255, 255];
	// Colors to visualize the feature data if ipClassLabels are available. 
	// Note: Add more colors if you have more classes. 
	aColorPalette		: ARRAY [0..7]  OF TcVnVector4_LREAL :=[[255, 100, 100, 255],	// Class Label 1
																[100, 255, 100, 255],	// Class Label 2
																[100, 100, 255, 255],	// Class Label 3
																[255, 255, 100, 255],	// Class Label 4
																[100, 255, 255, 255],	// Class Label 5
																[ 10, 125, 255, 255],	// Class Label 6
																[125, 125, 125, 255],	// Class Label 7
																[255, 255, 255, 255]];	// Class Label 8

END_VAR

// ---- Implementation ----

IF FAILED(hrPrev) THEN
	F_VisualizeFeatures := hrPrev;
	RETURN;
END_IF

IF ipSamplesTraining = 0 THEN
	F_VisualizeFeatures := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF

// Get the number of samples
hr := F_VN_GetNumberOfElements(ipSamplesTraining, nNumberOfSamples, hr);
IF nNumberOfSamples = 0 THEN
	F_VisualizeFeatures := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
	RETURN;
END_IF
	
// Extract the feature vector (Vector_LREAL) from ipSamplesTraining (Vector_Vector_LREAL)
hr := F_VN_GetForwardIterator(ipSamplesTraining, ipIterator, hr);
hr := F_VN_CreateContainer(ipFeatureVector, ContainerType_Vector_LREAL, 0, hr);

WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO
	hr := F_VN_GetContainerExp(ipIterator, ipSample, 1, hr);
	
	hr := F_VN_GetNumberOfElements(ipSample, nNumberOfFeatures, hr);
	IF nNumberOfFeatures = 0 OR nFeatureID > nNumberOfFeatures -1 THEN
		F_VisualizeFeatures := Tc2_System.E_HRESULTAdsErr.INVALIDPARM;
		RETURN;
	END_IF
	
	// Get the requested feature and add it to the result vector  
	hr := F_VN_GetAt_LREAL(ipSample, fValue, nFeatureID, hr);
	hr := F_VN_AppendToContainer_LREAL(fValue, ipFeatureVector, hr);
END_WHILE

FW_SafeRelease(ADR(ipSample));
FW_SafeRelease(ADR(ipIterator));

// Determine the scaling for the visualization since only positive values can be displayed in the result image
hr := F_VN_MaxElementElementwise_LREAL(ipFeatureVector, fMax, hr);
hr := F_VN_MinElementElementwise_LREAL(ipFeatureVector, fMin, hr);

IF fMax < ABS(fMin) THEN
	fMax := ABS(fMin);
END_IF

// Calulate scales
fScale := (nDestImageHeight - 2 * nOffsetX) / (2 * fMax);
nBarGapWidth := TO_UDINT((nDestImageWidth - 2 * nOffsetX) / nNumberOfSamples);
nBarWidth := TO_UDINT((1 - fGapRatio) * nBarGapWidth);
nOffsetY := nDestImageHeight / 2;

// Create result image chart
hr := F_VN_CreateImageAndSetPixels(ipChartImage, nDestImageWidth, nDestImageHeight, TCVN_ET_USINT, 3, aColorWhite, hr);

FOR i := 0 TO nNumberOfSamples - 1 DO
	hr := F_VN_GetAt_LREAL(ipFeatureVector, fValue, i, hr);
	nBarHeight := LREAL_TO_UDINT(ABS(fValue * fScale));
	
	// Show the features with different colors according to the label, if labels are available
	IF ipLabels <> 0 THEN
		hr := F_VN_GetAt_DINT(ipLabels, nLabelID, i, hr);
		// Check that the class number is not larger than the aColorPalette entries
		IF nLabelID > 7 THEN
			F_VisualizeFeatures := Tc2_System.E_HRESULTAdsErr.INVALIDSIZE;
			RETURN;
		END_IF
	ELSE	
		nLabelID := 0;
	END_IF
	
	// Calulate the values of the bar
	stRectangle.nX := nOffsetX + ULINT_TO_UDINT(i) * (nBarWidth + LREAL_TO_UDINT(fGapRatio * nBarGapWidth));
	stRectangle.nY := nOffsetY  - nBarHeight;
	stRectangle.nWidth := nBarWidth;
	stRectangle.nHeight := nBarHeight;
	
	// Calculate different Y positions for negative values 
	IF(fValue < 0) THEN
		stRectangle.nY := nOffsetY;
		nValuePositionY := nOffsetY + nBarHeight + 10;
		nIndexPositionY := stRectangle.nY - 4;
	ELSE
		nValuePositionY := stRectangle.nY - 4;
		nIndexPositionY := nOffsetY + 10;
	END_IF
	
	// Draw the bar
	hr := F_VN_DrawRectangle_TcVnRectangle_UDINT(stRectangle, ipChartImage, aColorPalette[nLabelID], -1, hr);
	
	// Draw the value label
	IF ABS(fValue) < 0.1 THEN
		stext := LREAL_TO_FMTSTR(fValue, 3, FALSE);
	ELSIF ABS(fValue) < 10.0 THEN
		stext := LREAL_TO_FMTSTR(fValue, 2, FALSE);
	ELSE
		stext := LREAL_TO_FMTSTR(fValue, 1, FALSE);
	END_IF	
	hr := F_VN_PutLabelExp(stext, ipChartImage, stRectangle.nX, nValuePositionY, 0.3, 1, TCVN_FT_HERSHEY_SIMPLEX, aColorBlack, aColorWhite, TCVN_LT_8_CONNECTED, hr);
	
	// Draw the feature indexes label
	stext := ULINT_TO_STRING(i);
	hr := F_VN_PutLabelExp(stext, ipChartImage, stRectangle.nX, nIndexPositionY, 0.3, 1, TCVN_FT_HERSHEY_SIMPLEX, aColorBlack, aColorWhite, TCVN_LT_8_CONNECTED, hr);
	
END_FOR

// Draw the X-Axis line
hr := F_VN_DrawLine(nOffsetX, nOffsetY, nDestImageWidth - nOffsetX, nOffsetY, ipChartImage, aColorBlack, 1, hr);

// Draw a border around the chart
hr := F_VN_DrawRectangle(0, 0, nDestImageWidth - 1, nDestImageHeight - 1, ipChartImage, aColorBlack, 1, hr);

// Display result bar chart
hr := F_VN_TransformIntoDisplayableImage(ipChartImage, ipDestImageDisp, S_OK);

FW_SafeRelease(ADR(ipFeatureVector));
F_VisualizeFeatures := hr;
