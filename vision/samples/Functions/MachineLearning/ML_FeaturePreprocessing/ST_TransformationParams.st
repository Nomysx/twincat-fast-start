TYPE ST_TransformationParams :
STRUCT
	eTransformType			: E_TransformationType;
	nPcaComponentNum		: UDINT := 2;
	fPcaRetainedVariance	: LREAL := 0.95;
	nLdaComponentNum		: UDINT := 1;
END_STRUCT
END_TYPE
