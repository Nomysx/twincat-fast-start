PROGRAM MAIN

VAR
	hr						:	HRESULT;
	ipImageIn				:	ITcVnImage;
	ipImageInDisp			:	ITcVnDisplayableImage;
	fbCameraControl			:	FB_VN_SimpleCameraControl;
	eCameraState			:	ETcVnCameraState;
	
	// Watchdog
	hrWD 					:	HRESULT;
	tWDStop					:	DINT := 85_000;	(* Stop time in us *)
	tRest 					:	DINT;
	nFunctionsMonitored		:	ULINT;
	nFractionProcessed 		:	UDINT;	
	tDuration 				:	DINT;
	
	// Bilateral Filter
	ipImageBilateral		:	ITcVnImage;
	ipImageBilateralDisp	:	ITcVnDisplayableImage;
	nBilateral_Diameter		:	DINT	:=	7;
	fBilateral_SigmaColor	:	LREAL	:=	100;
	fBilateral_SigmaSpace	:	LREAL	:=	100;
	
	// Gaussian Filter
	ipImageGaussian			:	ITcVnImage;
	ipImageGaussianDisp		:	ITcVnDisplayableImage;
	nFilterWidth			:	UDINT	:=	7;
	nFilterHeight			:	UDINT	:=	7;
	
	// Median Filter
	ipImageMedian			:	ITcVnImage;
	ipImageMedianDisp		:	ITcVnDisplayableImage;
	nMedian_FilterSize		:	UDINT	:=	7;
	
	// Custom Filter e.g. Mean
	ipImageCustom			:	ITcVnImage;
	ipImageCustomDisp		:	ITcVnDisplayableImage;
	stKernelMatrix			:	TcVnMatrix;
	// 7x7 Mean Filter Kernel with weights of 1/49 ~ 0.0204081632653
	aMatrixArray7x7			:	ARRAY [0..6, 0..6] OF REAL := [49(0.0204081632653)];
END_VAR

// ---- Implementation ----


//	Sample: Smoothing Filter
//	----------------------------------------

//	Steps to do:
//	 1. Add images to the FileSource1

// Get camera state
eCameraState := fbCameraControl.GetState();

// CameraControl is in error state, so try to reset the camera connection
IF eCameraState = TCVN_CS_ERROR THEN
	hr := fbCameraControl.Reset();

// Camera not yet streaming
ELSIF eCameraState < TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.StartAcquisition();

// Camera streaming
ELSIF eCameraState = TCVN_CS_ACQUIRING THEN
	hr := fbCameraControl.GetCurrentImage(ipImageIn);
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
						
		hrWD := F_VN_StartRelWatchdog(tWDStop, hr);

			// Execute the Bilateral Filter Function monitored by the Watchdog function
			// ------------------------------------------------------------------------			
			hr := F_VN_BilateralFilter(
						ipSrcImage      :=  ipImageIn,
						ipDestImage     :=  ipImageBilateral,
						nDiameter       :=  nBilateral_Diameter,
						fSigmaColor     :=  fBilateral_SigmaColor,
						fSigmaSpace     :=  fBilateral_SigmaSpace,
						hrPrev          :=  hr);

			hr := F_VN_TransformIntoDisplayableImage(ipImageBilateral, ipImageBilateralDisp, hr);
			
			// Execute the Gaussian Filter Function monitored by the Watchdog function
			// -----------------------------------------------------------------------
			hr := F_VN_GaussianFilter(
						ipSrcImage      :=  ipImageIn,
						ipDestImage     :=  ipImageGaussian,
						nFilterWidth	:=	nFilterWidth, 
						nFilterHeight	:=	nFilterHeight, 
						hrPrev          :=  hr);

			hr := F_VN_TransformIntoDisplayableImage(ipImageGaussian, ipImageGaussianDisp, hr);
			
			// Execute the Median Filter Function monitored by the Watchdog function
			// ---------------------------------------------------------------------
			hr := F_VN_MedianFilter(
						ipSrcImage      :=  ipImageIn,
						ipDestImage     :=  ipImageMedian,
						nFilterSize     :=  nMedian_FilterSize,
						hrPrev          :=  hr);
		
			hr := F_VN_TransformIntoDisplayableImage(ipImageMedian, ipImageMedianDisp, hr);
			
			// Prepare the Custom Matrix and Execute the Custom Filter Function monitored by the Watchdog function
			// ---------------------------------------------------------------------------------------------------
			hr := F_VN_InitMatrixStruct(
						pSrcBuffer 		:= ADR(aMatrixArray7x7),
						stDestMatrix 	:= stKernelMatrix,
						nRows 			:= 7,
						nCols 			:= 7,
						eElementType 	:= TCVN_ET_REAL,
						hrPrev 			:= hr);
						
			hr := F_VN_CustomFilter(
						ipSrcImage		:= ipImageIn,
						ipDestImage		:= ipImageCustom,
						eDestDepth		:= TCVN_ET_USINT,
						stKernel		:= stKernelMatrix,
						hrPrev			:= hr);
		
			hr := F_VN_TransformIntoDisplayableImage(ipImageCustom, ipImageCustomDisp, hr);
				
		hrWD := F_VN_StopWatchdog(hrWD, nFunctionsMonitored => nFunctionsMonitored, nFractionProcessed => nFractionProcessed, tRest => tRest);
		
		// Calculate the required time
		tDuration := tWDStop - tRest;
		
		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
	END_IF
END_IF
