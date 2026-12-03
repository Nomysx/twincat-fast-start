PROGRAM MAIN
VAR CONSTANT
	cNumberOfSubContainers	:	INT := 5;	//	Number of sub-containers to add
END_VAR
VAR
	aContainerStructure		:	ARRAY [0..(cNumberOfSubContainers-1)] OF INT := [2, 7, 3, 5, 12];
	ipHelper				:	ITcVnContainer;
	ipContainerBase			:	ITcVnContainer;
	ipContainerFiltered		:	ITcVnContainer;
	fbCondition				:	FB_ConditionMoreThanFive;
	nSelectedContainers		:	ULINT;
	hr						:	HRESULT;
	i						:	INT;
END_VAR

// ---- Implementation ----


//	Sample: Copy elements conditionally
//	----------------------------------------


// Fill ipContainerBase with specified elements
hr := F_VN_CreateContainer(ipContainerBase, ContainerType_Vector_Vector_REAL, 0, hr);
hr := F_VN_ReserveContainerMemory(ipContainerBase, TO_ULINT(cNumberOfSubContainers), hr);
FOR i:=0 TO (cNumberOfSubContainers-1) DO
	hr := F_VN_CreateContainer(ipHelper, ContainerType_Vector_REAL, TO_ULINT(aContainerStructure[i]), hr);
	hr := F_VN_AppendToContainer_ITcVnContainer(ipHelper, ipContainerBase, hr);
END_FOR

// Copy only elements into ipContainerFiltered, that fulfill the condition (here: more than five sub elements)
hr := F_VN_CopyContainerElementsConditional_ITcVnContainer(
	ipSrcContainer		:=	ipContainerBase,
	ipDestContainer		:=	ipContainerFiltered,
	ipConditionFB		:=	fbCondition,
	hr);

// Count containers that validate the condition (here: number of container with more than five sub elements)
hr := F_VN_GetNumberOfElements(ipContainerFiltered, nSelectedContainers, hr);
