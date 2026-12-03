PROGRAM MAIN
VAR
	hr					:	HRESULT;					//	Return value
	{warning 'Please add or adapt the filenames, when using custom images!'}
	sFileName			:	ARRAY [0..1] OF STRING := ['Image1.bmp', 'Image2.bmp'];	//	File name of image to load
	fbFileSource		:	FB_VN_FileSourceControl;	//	File source object
	eState				:	ETcVnCameraState;			//	File source state
	ipImageIn			:	ITcVnImage;					//	Image
	ipImageInDisp		:	ITcVnDisplayableImage;		//	Displayable image
	bTrigger			:	BOOL := TRUE;				//	Trigger state
	bLoop				:	BOOL := TRUE;				//	Loop over all added Images
	nImageIndex			:	UINT := 0;					//	Index of Image that should be laoded
END_VAR

// ---- Implementation ----


//	Sample: Trigger Image By Name
//	----------------------------------------

//	Steps to do:
//	 1. Add Images to the FileSource1
//	 2. Add or Adapt sFileName ('Image1.bmp') to the filenames of the images added to FileSource1
//	 3. Start the PLC and take a look at the displayed images in ADS Image Watch 
//	 4. Set bLoop to false to disable looping over all added images and then select a nImageIndex namually to load a secific image

eState := fbFileSource.GetState();

CASE eState OF
	
TCVN_CS_INITIAL, TCVN_CS_INITIALIZING, TCVN_CS_INITIALIZED, TCVN_CS_OPENING, TCVN_CS_OPENED, TCVN_CS_STARTACQUISITION:
	hr := fbFileSource.StartAcquisition();
	
TCVN_CS_TRIGGERING:
	hr := fbFileSource.TriggerImage();
	
TCVN_CS_ACQUIRING:

	IF bTrigger THEN
		hr := fbFileSource.TriggerImageByName(sFileName[nImageIndex]);
		IF SUCCEEDED(hr) THEN
			bTrigger := FALSE;
			
			IF bLoop THEN
				nImageIndex := nImageIndex + 1;
				IF nImageIndex >= 2 THEN
					nImageIndex := 0;
				END_IF
			END_IF
			
		END_IF
	ELSE
		hr := fbFileSource.GetCurrentImage(ipImageIn);
		IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
			bTrigger := TRUE;
			hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
		END_IF
	END_IF

TCVN_CS_ERROR:
	hr := fbFileSource.Reset();

END_CASE
