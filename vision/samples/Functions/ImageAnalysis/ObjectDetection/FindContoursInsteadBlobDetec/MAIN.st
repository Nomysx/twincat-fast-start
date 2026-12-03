PROGRAM MAIN
VAR
	
	hr						:	HRESULT;
	
	fbCamera				:	FB_VN_SimpleCameraControl;
	eState					:	ETcVnCameraState;
	
	ipImageIn				:	ITcVnImage;
	ipImageInDisp			:	ITcVnDisplayableImage;
	
	ipImageWork				:	ITcVnImage;
	ipImageThresholdDisp	:	ITcVnDisplayableImage;
	
	ipImageRes				:	ITcVnImage;
	ipImageResDisp			:	ITcVnDisplayableImage;
	
	
	// Sample Specific Variables	
	ipContourList			:	ITcVnContainer;
	ipContourResultList		:	ITcVnContainer;
	ipContour				:	ITcVnContainer;
	ipIterator				:	ITcVnForwardIterator;
	aOffset					:	TcVnPoint;
	
	fThreshold				:	LREAL := 70;
	
	fArea					:	LREAL;
	fAreaMin				:	LREAL := 100;
	fAreaMax				:	LREAL := 100000;
	
	fCircularity			:	LREAL;
	fCircularityMin			:	LREAL := 0.8;
		
	// Image Infos
	stPixelFormat			:	TcVnPixelFormat;
	
	// COLORS
	aColorGreen				:	TcVnVector4_LREAL	:=	[0, 255, 0];
END_VAR

// ---- Implementation ----


// Steps To Do:
// -------------
// 1. Add the washer images to the FileSource1

eState := fbCamera.GetState();

CASE eState OF 

TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbCamera.StartAcquisition();
	
TCVN_CS_ACQUIRING:

	hr := fbCamera.GetCurrentImage(ipImageIn);
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN

		// Convert Images into the necessary color space
		hr := F_VN_GetPixelFormat(ipImageIn, stPixelFormat, hr); 
		IF stPixelFormat.nChannels = 3 THEN
			hr := F_VN_CopyImage(ipImageIn, ipImageRes, hr);
			hr := F_VN_ConvertColorSpace(ipImageRes, ipImageIn, TCVN_CST_RGB_TO_GRAY, hr);
		ELSE
			hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_Gray_TO_RGB, hr);
		END_IF
		
		// Image Segementation
		hr := F_VN_Threshold(ipImageIn, ipImageWork, fThreshold, 255, TCVN_TT_Binary, hr);
		
		// Find Contours
		hr := F_VN_FindContoursExp(
				ipSrcImage				:= ipImageWork, 
				ipContours				:= ipContourList, 
				eRetrievalMode			:= ETcvnContourRetrievalmode.TCVN_CRM_LIST, 
				eApproximationMethod	:= ETcvnContourApproximationMethod.TCVN_CAM_SIMPLE, 
				aOffset					:= aOffset, 
				hrPrev					:= hr);
				
		// Filter Contours
		hr := F_VN_GetForwardIterator(ipContourList, ipIterator, hr);		
		hr := F_VN_CreateContainer(ipContourResultList, ContainerType_Vector_Vector_TcVnPoint2_DINT, 0, hr);
		
		WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO
			
			hr := F_VN_GetContainer(ipIterator, ipContour, hr);
			hr := F_VN_IncrementIterator(ipIterator, hr);
			
			// Filter by Area
			hr := F_VN_ContourArea(ipContour, fArea, hr);
			
			IF fArea > fAreaMin AND fArea < fAreaMax THEN
				
				// Filter by Circularity
				hr := F_VN_ContourCircularity(ipContour, fCircularity, hr);
				
				IF fCircularity > fCircularityMin THEN
					
					// Add contour to the result contour container
					hr := F_VN_AppendToContainer_ITcVnContainer(ipContour, ipContourResultList, hr);
					
				END_IF				
			END_IF
		
		END_WHILE
		
		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		
		// Display Threshold Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageWork, ipImageThresholdDisp, hr);
		
		// Draw contours into the result image and display it
		hr := F_VN_DrawContours(ipContourResultList, -1, ipImageRes, aColorGreen, 3, hr);		
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
	
	END_IF

TCVN_CS_ERROR:
	hr := fbCamera.Reset();

END_CASE
