TYPE ST_ExtractionParams :
STRUCT
	bUseImageFeatures	: BOOL := TRUE; 			// If true use image features, if false use contour features
	fContourThreshold	: LREAL := 65;				// Threshold for contour extraction if active 
	ipImageWorkDisp		: ITcVnDisplayableImage;	// Image channel for feature extraction 
	ipImageBinaryDisp	: ITcVnDisplayableImage;	// Binary Image of threshold function if active
END_STRUCT
END_TYPE
