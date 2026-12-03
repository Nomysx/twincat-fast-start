// Channel order the model was trained with. Images loaded with OpenCV are BGR,
// almost everything else (PIL, torchvision, TensorFlow) is RGB.
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_OnnxColorOrder :
(
    RGB         := 0,
    BGR         := 1
) INT;
END_TYPE
