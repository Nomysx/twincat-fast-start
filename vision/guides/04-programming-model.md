# 04 Programming model

Vision code looks like ordinary Structured Text, but images and containers are dynamic objects managed through interface pointers. Four ideas cover almost everything: the HRESULT chain, interface pointers, containers and watchdogs.

## HRESULT and the hrPrev chain

Every `F_VN_` function returns an `HRESULT` and takes the previous `HRESULT` as its last parameter, `hrPrev`. If `hrPrev` already signals an error, the function does nothing and passes the error on. That lets you write a processing sequence as a straight list:

```iecst
hr := F_VN_ConvertColorSpace(ipImageIn, ipGray, TCVN_CST_RGB_TO_GRAY, hr);
hr := F_VN_Threshold(ipGray, ipBinary, 100, 255, TCVN_TT_BINARY, hr);
hr := F_VN_FindContours(ipBinary, ipContours, hr);

IF FAILED(hr) THEN
    // One check covers the whole chain. hr holds the first error.
END_IF
```

Reset `hr` to `S_OK` at the start of each new chain, otherwise an old error blocks everything that follows. Passing `S_OK` directly as `hrPrev` starts a fresh chain for one call.

Positive values are success, negative values are errors. When a function returns an error, all of its outputs are invalid and must not be used.

Success codes you will see:

| Code | Name | Meaning |
| --- | --- | --- |
| 16#000 | S_OK | Done |
| 16#001 | S_FALSE | Ran correctly, but found no complete result (for example no code in the image) |
| 16#203 | S_PENDING | An asynchronous call started and has no result yet. `StartAcquisition()` returns this until the device is ready. |
| 16#256 | S_WATCHDOGTIMEOUT | Stopped by a watchdog. Results may be partial. |

For errors, the last digits of the HRESULT are an ADS return code. The common ones:

| ADS code | Name | Meaning |
| --- | --- | --- |
| 16#70A (1802) | NOMEMORY | Out of router memory |
| 16#70B (1803) | INVALIDPARM | A parameter value is not allowed |
| 16#70C (1804) | NOTFOUND | File, image or object not found |
| 16#70E (1806) | INCOMPATIBLE | Images or containers do not match (size, type, channels) |
| 16#712 (1810) | INVALIDSTATE | A function block method was called in the wrong state |
| 16#719 (1817) | TIMEOUT | Timed out |
| 16#734 (1844) | OUTOFRANGE | A value is outside the valid range |
 The full list is on the [HRESULT](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/2334733579.html) and [ADS Return Codes](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/374277003.html) pages.

## Interface pointers

`ITcVnImage`, `ITcVnContainer`, `ITcVnDisplayableImage` and the iterator types are interface pointers: references to an object in router memory, not the data itself. Each object has a reference counter, and memory is freed when the count reaches zero.

As long as you only pass these variables into `F_VN_` functions, the library manages the counting for you. Output parameters are released and reallocated as needed, so calling the same function every cycle with the same output variable does not leak. Problems start when you handle the pointers yourself.

The rules, in short:

**Never call a method on a pointer that might be 0.** `F_VN_` functions check for 0 internally, interface methods cannot. Prefer the function version where one exists (`F_VN_GetImageInfo` rather than `ipImage.GetImageInfo`). When you do call a method, guard it and use `AND_THEN` so the call is skipped when the check fails:

```iecst
IF ipIterator <> 0 AND_THEN ipIterator.CheckIfEnd() <> S_OK THEN
    ...
END_IF
```

**Release with `FW_SafeRelease`.** It checks for 0, decrements the counter and sets the variable to 0 in one call:

```iecst
hr := FW_SafeRelease(ADR(ipImageWork));
```

**Copying a pointer is not copying the image.** `ipB := ipA` makes both variables point to the same image. If you really want a second reference, release the target first and increment the counter:

```iecst
FW_SafeRelease(ADR(ipDest));
IF ipSrc <> 0 THEN
    ipDest := ipSrc;
    ipSrc.TcAddRef();
END_IF
```

For an independent copy of the pixel data, use `F_VN_CopyImage` instead.

**Pointers in your own POUs:**

| Declared in | What to do |
| --- | --- |
| `VAR_INPUT` of a function or method | Nothing |
| `VAR_INPUT` of a function block or program | Set it to 0 at the end of the call. The caller may free the object before the next call. |
| `VAR` of a function or method | Release with `FW_SafeRelease` before returning, or the memory leaks |
| `VAR` of a function block or program | Release when it is no longer needed |
| `VAR_OUTPUT` | Avoid. Use a `REFERENCE TO` input instead. |

**Watch the router memory.** A leak shows as available router memory that keeps shrinking, see [02](02-installation-and-setup.md#real-time-settings).

The [Interface Pointers](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/5502731787.html) page has the complete rule set.

## Displayable images

ADS Image Watch only shows `ITcVnDisplayableImage` variables. There are two ways to get one:

| Function | Effect | Use when |
| --- | --- | --- |
| `F_VN_TransformIntoDisplayableImage` | Moves the image. The source variable is 0 afterwards. | The source is not needed again this cycle. Cheapest option. |
| `F_VN_CopyIntoDisplayableImage` | Copies the image. The source stays usable. | You still need the source after displaying it. |

Do the display step last in the cycle.

## Containers

Results that vary in size (contours, points, code strings, keypoints) come back in an `ITcVnContainer`. A container holds elements of one type, and containers can be nested: a list of contours is a container of containers of points.

```iecst
// A container of 10 REAL values
hr := F_VN_CreateContainer(ipValues, ContainerType_Vector_REAL, 10, hr);

// Reserve space before appending in a loop, to avoid repeated reallocation
hr := F_VN_ReserveContainerMemory(ipValues, 1000, hr);
hr := F_VN_AppendToContainer_REAL(fValue, ipValues, hr);

// Size
hr := F_VN_GetNumberOfElements(ipValues, nCount, hr);
```

Container type constants all start with `ContainerType_`, followed by the structure and element type, for example `ContainerType_Vector_REAL` or `ContainerType_Vector_Vector_TcVnPoint2_DINT`.

To walk through a container of containers, such as contours, use a forward iterator:

```iecst
hr := F_VN_GetForwardIterator(ipContours, ipIterator, hr);
WHILE SUCCEEDED(hr) AND_THEN ipIterator.CheckIfEnd() <> S_OK DO
    hr := F_VN_GetContainer(ipIterator, ipContour, hr);
    hr := F_VN_IncrementIterator(ipIterator, hr);
    // work with ipContour
END_WHILE
```

For single elements by index there are typed `F_VN_GetAt_<Type>` and `F_VN_SetAt_<Type>` functions. The [basic container operations](../reference/functions/basic-container-operations.md) page in the reference lists all variants.

## Watchdogs

How long a Vision function takes depends on the image. A contour search that finds 10 objects in good light may find 500 in bad light. A cycle overrun in the real-time is not acceptable, so wrap anything content dependent in a watchdog:

```iecst
hrWatchdog := F_VN_StartRelWatchdog(5000, hr);           // 5000 us from now
    hr := F_VN_FindContours(ipBinary, ipContours, hr);
    hr := F_VN_DetectBlobs(ipGray, ipBlobs, stParams, hr);
hrWatchdog := F_VN_StopWatchdog(hrWatchdog, nFractionProcessed => nProcessed, tRest => tRemaining);
```

When the time runs out, the running function stops and returns what it has so far, and the rest of the functions inside the block are skipped. Code after `F_VN_StopWatchdog` runs normally. `nProcessed` is 100 only if everything completed.

`F_VN_StartAbsWatchdog` takes a deadline measured from the start of the task cycle instead. It is easier to reason about when several blocks run in one cycle.

Watchdogs only work if **Watchdog stack** is enabled on the task. When picking the time, leave room for everything that still has to run after the watchdog block in the same cycle.

## Other things worth knowing

**Library namespace.** If Tc3_Vision is referenced through another library, call functions with the prefix: `Tc3_Vision.F_VN_CopyImage(...)`.

**Several tasks, one image.** Do not let two tasks access the same image or container without synchronization. The data can change in the middle of a read.

**Exp variants.** Many functions have an `Exp` version with extra parameters, for example `F_VN_PutText` and `F_VN_PutTextExp`. Start with the simple one and switch when you need the extra control. Both are in the reference next to each other.

**Typed variants.** Container functions come in one version per element type, such as `F_VN_AppendToContainer_REAL` or `F_VN_AppendToContainer_TcVnPoint2_DINT`. The reference shows the first signature and lists the rest.

Next: [05 Image acquisition and triggering](05-image-acquisition.md)
