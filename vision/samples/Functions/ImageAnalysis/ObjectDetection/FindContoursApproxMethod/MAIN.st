PROGRAM MAIN
VAR
	hr						:	HRESULT;

	fbCamera				:	FB_VN_SimpleCameraControl;
	eState					:	ETcVnCameraState;
	
	ipImageIn				: 	ITcVnImage;
	ipImageInDisp			: 	ITcVnDisplayableImage;
	
	ipImageRes				: 	ITcVnImage;
	ipImageResDisp			:	ITcVnDisplayableImage;
	
	// Sample Specific Variables
	ipContourList			:	ITcVnContainer;
	ipContour				:	ITcVnContainer;
	ipIterator				:	ITcVnForwardIterator;
	eRetrievalMode			:	ETcVnContourRetrievalMode := TCVN_CRM_LIST;
	eApproximationMethod	:	ETcVnContourApproximationMethod := TCVN_CAM_SIMPLE;
	aOffset					:	TcVnPoint;
		
	// Colors	
	aColorRed				:	TcVnVector4_LREAL := [255, 0, 0];
END_VAR

// ---- Implementation ----

  	
//	Steps To Do
//	-------------
//	1. Add the two images to the file source control
//	2. In Run Mode: 
// 			Change the Contour Approximation Method (eApproximationMethod) 
//			with write value and find out the differents between methods

eState := fbCamera.GetState();

CASE eState OF
	
TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbCamera.StartAcquisition();
	
TCVN_CS_ACQUIRING:
	
	hr := fbCamera.GetCurrentImage(ipImageIn);
	
	IF SUCCEEDED(hr) AND_THEN ipImageIn <> 0 AND eRetrievalMode <> TCVN_CRM_FLOODFILL THEN
		
		// Create Result Image
		hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_Gray_TO_RGB, hr);
		
		// Find Contours and their Hierarchy
		// -----------------------------------
		hr := F_VN_FindContoursExp(
				ipSrcImage				:=	ipImageIn, 
				ipContours				:=	ipContourList, 
				eRetrievalMode			:=	eRetrievalMode, 
				eApproximationMethod	:=	eApproximationMethod, 
				aOffset					:=	aOffset, 
				hrPrev					:=	hr
		);
		
		// Draw the points of the contour				
		hr := F_VN_GetForwardIterator(ipContourList, ipIterator, hr);		
		WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO
			hr := F_VN_GetContainer(ipIterator, ipContour, hr);
			hr := F_VN_IncrementIterator(ipIterator, hr);
			hr := F_VN_DrawPoints(ipContour, ipImageRes, ETcVnDrawShape.TCVN_DS_CIRCLE, aColorRed, hr);				
		END_WHILE
							
		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);		
								
		// Display Results			
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
		
	END_IF
	
TCVN_CS_ERROR:
	hr := fbCamera.Reset();

END_CASE
