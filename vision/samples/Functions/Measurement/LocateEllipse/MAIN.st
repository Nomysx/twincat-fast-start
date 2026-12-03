PROGRAM MAIN
VAR
	hr 				: HRESULT;
	hrFunc			: HRESULT;
	
	fbCamera		: FB_VN_SimpleCameraControl;
	eState			: ETcVnCameraState;
	
	ipImageIn		: ITcVnImage;
	ipImageInDisp	: ITcVnDisplayableImage;
	ipImageRes		: ITcVnImage;
	ipImageResDisp	: ITcVnDisplayableImage;
	
	// result
	stEllipse		: TcVnRotatedRectangle;
	ipContourPoints	: ITcVnContainer;
	
	// input parameters
	aCenter			: TcVnPoint2_REAL := [650, 400];
	fRadius			: REAL := 300;
	fMinRadius		: REAL := 100;
	fMinStrength	: REAL := 30;
	nSubPixIter		: UDINT := 10;
	nSearchLines	: UDINT := 40;
	eAlgorithm		: ETcVnEdgeDetectionAlgorithm := TCVN_EDA_INTERPOLATION;
	
	// Watchdog
	hrWD			: HRESULT;
	tStop			: DINT := 15000;
	tRest			: DINT;
	nFraction		: UDINT;
	
	// drawing
	aColorRed		: TcVnVector4_LREAL := [200, 0, 0];
	aColorGreen		: TcVnVector4_LREAL := [0, 175, 0];	
	sText			: STRING(255);
END_VAR

// ---- Implementation ----


//	SAMPLE - LOCATE ELLIPSE
//	============================
  	
//	Steps To Do:
//	-------------
//	1. Add the images to FileSource1
//	2. Start the PLC and take a look at the result images in ADS Image Watch 
//	3. Change parameters using 'Write values' and observe how this influences the result and computation time, e.g. (first only change one parameter at a time, then combine changes):
//			- fMinRadius/fRadius: defines the area where to search for edges (e.g. set fMinRadius to 180 => edge partially out of search window, but ellipse is still valid)
//			- fMinStrength		: too low (e.g. 10) will be distorted by shadow and noise, too high (e.g. 50) partially does not find the outer edge
//	 		- nSearchLines		: tradeoff between the required computation time and ellipse approximation accuracy
//			- nSubpixIter		: tradeoff between the required computation time and accuracy (good accuracy for about 10 with TCVN_EDA_INTERPOLATION and 100 with TCVN_EDA_APPROX_ERF)
//	 		- eAlgorithm 		: TCVN_EDA_INTERPOLATION is fastest, TCVN_EDA_APPROX_ERF tends to be more accurate but is slower, TCVN_EDA_APPROX_GAUSSIAN is not suited very well here
//	 		- tStop				: should always be smaller than the PLC task cycle time to prevent exceeds, can restrict the required computation time (function will return partial results)

eState := fbCamera.GetState();

CASE eState OF

TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbCamera.StartAcquisition();

TCVN_CS_ACQUIRING:
	hr := fbCamera.GetCurrentImage(ipImageIn);	
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
		
		hrWD := F_VN_StartRelWatchdog(tStop, hr);
		hrFunc := F_VN_LocateEllipseExp(
				ipSrcImage				:= ipImageIn, 
				stEllipse				:= stEllipse, 
				aCenter					:= aCenter, 
				fSearchRadius			:= fRadius, 
				eEdgeDirection			:= TCVN_ED_LIGHT_TO_DARK, 
				fMinStrength			:= fMinStrength, 
				nMaxThickness			:= 7, 
				bInvertSearchDirection	:= TRUE, 
				fMinSearchRadius		:= fMinRadius, 
				nSubpixelsIterations	:= nSubpixIter, 
				nSearchLines			:= nSearchLines, 
				fApproxPrecision		:= 0.0001, 
				eAlgorithm				:= eAlgorithm, 
				ipContourPoints			:= ipContourPoints, 
				hrPrev					:= hr);
				
		hrWD := F_VN_StopWatchdog(hrWD, nFractionProcessed=>nFraction, tRest=>tRest);
		
		// Draw result for visualization
		hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_GRAY_TO_RGB, hr);
		sText := CONCAT(CONCAT('Processed  ', UDINT_TO_STRING(nFraction)), '%');
		hr := F_VN_PutTextExp(sText, ipImageRes, 25, 50, TCVN_FT_HERSHEY_SIMPLEX, 1.3, aColorGreen, 2, TCVN_LT_8_CONNECTED, FALSE, hr);
		sText := CONCAT(CONCAT('Time       ', DINT_TO_STRING(tStop - tRest)), 'us');		
		hr := F_VN_PutTextExp(sText, ipImageRes, 25, 100, TCVN_FT_HERSHEY_SIMPLEX, 1.3, aColorGreen, 2, TCVN_LT_8_CONNECTED, FALSE,hr);
		
		hr := F_VN_DrawCircle(REAL_TO_UDINT(aCenter[0]), REAL_TO_UDINT(aCenter[1]), REAL_TO_UDINT(fMinRadius), ipImageRes, aColorRed, 2, hr);
		hr := F_VN_DrawCircle(REAL_TO_UDINT(aCenter[0]), REAL_TO_UDINT(aCenter[1]), REAL_TO_UDINT(fRadius), ipImageRes, aColorRed, 2, hr);
		hr := F_VN_DrawPoints(ipContourPoints, ipImageRes, TCVN_DS_X, aColorGreen, hr);
		hr := F_VN_DrawPoint(REAL_TO_UDINT(stEllipse.aCenter[0]), REAL_TO_UDINT(stEllipse.aCenter[1]), ipImageRes, TCVN_DS_PLUS, aColorGreen, hr);	
		hr := F_VN_DrawEllipse(stEllipse, ipImageRes, aColorGreen, 1, hr);
		
		// Display source and result image		
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, S_OK);
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, S_OK);
	END_IF
	
TCVN_CS_ERROR:
	hr := fbCamera.Reset();	

END_CASE
