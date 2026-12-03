PROGRAM MAIN
VAR
	hr             		:   HRESULT;
    fbCamera       		:   FB_VN_SimpleCameraControl;
    eState         		:   ETcVnCameraState;
    ipImageIn      		:   ITcVnImage;
    ipImageInDisp  		:   ITcVnDisplayableImage;
	nNewImageCounter 	:	UINT;
END_VAR

// ---- Implementation ----


//	Sample: First Steps
//	----------------------------------------

//	Steps to do:
// 1. Add the sample images to the FileSource1 Control
// 2. Activate the Configuration -> Start TwinCAT System to run -> Login PLC -> Start PLC
// 3. Open TwinCAT > Windows > ADS Image Watch and select the ipImageInDisp to take a look at the images 

eState := fbCamera.GetState();

IF eState = TCVN_CS_ERROR THEN
    hr := fbCamera.Reset();

ELSIF eState < TCVN_CS_ACQUIRING THEN
    hr := fbCamera.StartAcquisition();

ELSIF eState = TCVN_CS_ACQUIRING THEN
    hr := fbCamera.GetCurrentImage(ipImageIn);
	
	// Check if new Image was received
    IF SUCCEEDED(hr) AND ipImageIn <> 0 THEN
        nNewImageCounter := nNewImageCounter + 1;
		
        // Place to call vision algorithms
        hr := F_VN_TransformIntoDisplayableImage(ipImageIn, ipImageInDisp, hr);
    END_IF
END_IF
