{attribute 'c++_compatible'}
FUNCTION_BLOCK FB_ConditionMoreThanFive IMPLEMENTS ITcVnCustomElementCondition_ITcVnContainer
VAR_INPUT
END_VAR
VAR_OUTPUT
END_VAR
VAR
END_VAR

// ---- Implementation ----


// ---- Method Condition ----
{attribute 'c++_compatible'}
{attribute 'minimal_input_size' := '4'}
{attribute 'pack_mode' := '4'}
(* Evaluates the condition for the container. *)
METHOD Condition : BOOL
VAR_INPUT
	ipElement			:	ITcVnContainer;
END_VAR
VAR
	nNumberOfElements	:	ULINT;
	hr					:	HRESULT;
END_VAR

// ---- Implementation ----

hr := F_VN_GetNumberOfElements(ipElement, nNumberOfElements, hr);
IF FAILED(hr) OR nNumberOfElements <= 5 THEN
	Condition := FALSE;
ELSE
	Condition := TRUE;
END_IF
