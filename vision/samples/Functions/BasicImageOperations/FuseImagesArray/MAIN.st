PROGRAM MAIN
VAR
	hr					:	HRESULT;

	aImages				:	ARRAY[0..9] OF ITcVnImage;
	ipImageFused		:	ITcVnImage;
	ipImageFusedDisp	:	ITcVnDisplayableImage;

	nImages				:	UDINT := 5;
	nHeight				:	UDINT := 10;
	i					:	UDINT;
	aColor				:	ARRAY[0..9] OF TcVnVector4_LREAL := [[255,0,0], [200,50,0], [150,100,0], [100,150,0], [50,200,0], [0,250,0], [0,200,50], [0,150,100], [0,100,150], [0,50,200]];		
END_VAR

// ---- Implementation ----


//	Sample: Fuse Images Array
//	----------------------------------------

FOR i := 0 TO nImages-1 DO
	hr := F_VN_CreateImageAndSetPixels(aImages[i], 100, nHeight, ETcVnElementType.TCVN_ET_USINT, 3, aColor[i], hr);
END_FOR

hr := F_VN_FuseImagesArray(aImages, nImages, ipImageFused, 0, nImages * nHeight, hr);
hr := F_VN_TransformIntoDisplayableImage(ipImageFused, ipImageFusedDisp, hr);
