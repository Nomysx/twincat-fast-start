TYPE ST_ScalingParams :
STRUCT
	eScalingType	: E_FeatureScalingType;
	aCustomScaling	: ARRAY [0..18] OF LREAL := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; // The default values with 0 result in no scaling, for custom scaling please enter valid values.
END_STRUCT
END_TYPE
