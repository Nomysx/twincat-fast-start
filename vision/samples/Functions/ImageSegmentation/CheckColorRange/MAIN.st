PROGRAM MAIN
VAR
	eColorSpace				: 	(RGB, HSV);	// Selected color space
                        	
	hr						:	HRESULT;
	                    	
	fbCamera				:	FB_VN_SimpleCameraControl;
	eState					:	ETcVnCameraState;
	                    	
	// Images           	
	ipImageIn				:	ITcVnImage;
	ipImageInDisp			:	ITcVnDisplayableImage;
	
	ipImageColorSpace		: 	ITcVnImage;
	ipImageColorSpaceDisp	:	ITcVnDisplayableImage;
	
	ipImageWorkCol			:	ITcVnImage;
	ipImageWorkColDisp		:	ARRAY [0..2] OF ITcVnDisplayableImage;
	                    	
	ipImageRes				:	ITcVnImage;
	ipImageResDisp			:	ITcVnDisplayableImage;
                        	
	// Colors           	
	iColor					:	INT;
	aColorTxt				:	ARRAY[0..2] OF STRING 				:= [	'RED',				'GREEN', 			'BLUE'			];
	aColor					:	ARRAY[0..2] OF TcVnVector4_LREAL	:= [	[150, 0, 0],		[0, 255, 0],		[0, 0, 255]		];
	refColorBoundsLow		: 	REFERENCE TO ARRAY[0..2] OF TcVnVector4_LREAL;
	refColorBoundsUp 		: 	REFERENCE TO ARRAY[0..2] OF TcVnVector4_LREAL;
	
	// Bounds values for RGB
	aColorBoundsLowRGB		:	ARRAY[0..2] OF TcVnVector4_LREAL	:= [	[150, 50, 20],		[35, 90, 60], 		[20, 40, 130]	];
	aColorBoundsUpRGB  		:	ARRAY[0..2] OF TcVnVector4_LREAL 	:= [	[255, 120, 100],	[100, 200, 140],	[60, 160, 255]	];
	
	// Bounds values for HSV
	aColorBoundsLowHSV		:	ARRAY[0..2] OF TcVnVector4_LREAL	:= [	[251, 180, 205],		[103, 150, 100], 	[130, 180, 130]	];
	aColorBoundsUpHSV		:	ARRAY[0..2] OF TcVnVector4_LREAL 	:= [	[6, 220, 255],		[113, 190, 190],	[149, 230, 210]	];
	
	// Contours
	ipContourList			:	ITcVnContainer;
	ipIterator				:	ITcVnForwardIterator;
	ipContour				:	ITcVnContainer;
	fArea					:	LREAL;
	aCenter					:	TcVnPoint2_LREAL;
END_VAR

// ---- Implementation ----

  	
//	Steps To Do:
//	-------------
//	1. Add the images to the FileSource1
//  2. Select the desired eColorSpace (RGB, HSV) for the color range segmentation
//	3. Change values of refColorBoundsLow(RGB/HSV) and refColorBoundsUp(RGB/HSV) to observe the different results

eState := fbCamera.GetState();

CASE eState OF

TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbCamera.StartAcquisition();

TCVN_CS_ACQUIRING:
	hr := fbCamera.GetCurrentImage(ipImageIn);	
	
	IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
		
		hr := F_VN_ConvertColorSpace(ipImageIn, ipImageRes, TCVN_CST_Bayer_RG_TO_RGB, hr);
		
		// Select the color space for segmentation
		CASE eColorSpace OF
			RGB:
				hr := F_VN_CopyImage(ipImageRes, ipImageColorSpace, hr);
				refColorBoundsLow REF= aColorBoundsLowRGB;
				refColorBoundsUp REF= aColorBoundsUpRGB;
				
			HSV:
				hr := F_VN_ConvertColorSpace(ipImageRes, ipImageColorSpace, TCVN_CST_RGB_TO_HSV_FULL, hr);
				refColorBoundsLow REF= aColorBoundsLowHSV;
				refColorBoundsUp REF= aColorBoundsUpHSV;
		END_CASE

		FOR iColor := 0 TO 2 DO
			
			// Apply a "Color-Threshold" on the image
			hr := F_VN_CheckColorRange(ipImageColorSpace, ipImageWorkCol, refColorBoundsLow[iColor],  refColorBoundsUp[iColor], hr);
			
			// Find all objects / contours in the black and white image
			hr := F_VN_FindContours(ipImageWorkCol, ipContourList, hr);	
			hr := F_VN_GetForwardIterator(ipContourList, ipIterator, hr);

			// Filter the objects by size and draw the contours 
			WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO

				hr := F_VN_GetContainer(ipIterator, ipContour, hr);
				hr := F_VN_IncrementIterator(ipIterator, hr);
				
				// Filter contours by size
				hr := F_VN_ContourArea(ipContour, fArea, hr);
		
				IF fArea > 5000 THEN					
					// Draw Results into an Image				
					hr := F_VN_DrawContours(ipContour, -1, ipImageRes, aColor[iColor], 3, hr);
					hr := F_VN_ContourCenterOfMass(ipContour, aCenter, hr);
					hr := F_VN_PutText(aColorTxt[iColor], ipImageRes, LREAL_TO_UDINT(aCenter[0])-30, LREAL_TO_UDINT(aCenter[1])+10, TCVN_FT_HERSHEY_PLAIN, 2, aColor[iColor], hr);
				END_IF
			END_WHILE
				
			// Display effect of the CheckColorRanage-Function 
			hr := F_VN_TransformIntoDisplayableImage(ipImageWorkCol, ipImageWorkColDisp[iColor], hr);
		END_FOR
		
		// Display Input Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		
		// Display the selected color space image
		hr := F_VN_TransformIntoDisplayableImage(ipImageColorSpace, ipImageColorSpaceDisp, hr);
		
		// Display Result Image
		hr := F_VN_TransformIntoDisplayableImage(ipImageRes, ipImageResDisp, hr);
	END_IF
	
TCVN_CS_ERROR:
	hr := fbCamera.Reset();	

END_CASE
