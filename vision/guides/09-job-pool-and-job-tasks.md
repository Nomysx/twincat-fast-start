# 09 Vision Job Pool and job tasks

A PLC task runs on one CPU core. Image processing on a large image can take longer than you want on one core, while other cores of the IPC sit idle. Job tasks fix that: they are worker tasks on additional cores that TwinCAT Vision can hand parts of a function to. The function is split, the pieces run in parallel, and the result comes back to your PLC task as if nothing special happened.

You do not change any PLC code for this. You create the job tasks once, register them in the **Vision Job Pool**, and from then on the supported functions use them automatically.

## Which functions use job tasks

Every function that can run in parallel says so in its Infosys page with the note "Can use available TwinCAT Job Tasks for executing parallel code regions". In manual version 2.6.0 that applies to about 180 functions:

| Group | Count | Examples |
| --- | --- | --- |
| Geometric and coordinate transformations | 33 | `F_VN_ResizeImage`, `F_VN_WarpAffine`, `F_VN_WarpPerspective`, `F_VN_RotateImageExp`, `F_VN_CompensateLensDistortion`, `F_VN_CalibrateCamera`, `F_VN_DetectPatternPoints` |
| Keypoint features | 28 | `F_VN_KeyPointsAndDescriptorsORB`, `F_VN_FindReferenceKeyPointsInImage`, `F_VN_MatchDescriptorsBF` |
| Image analysis | 24 | `F_VN_FindContours`, `F_VN_DetectBlobs`, `F_VN_CannyEdgeDetection`, `F_VN_HoughCircles`, `F_VN_MatchTemplateAndEvaluate`, `F_VN_FindTemplateWalsh` |
| Measurement | 22 | `F_VN_LocateEdge`, `F_VN_LocateCircularArc`, `F_VN_MeasureEdgeDistance` |
| Color and contrast | 20 | `F_VN_ConvertColorSpace`, `F_VN_Histogram`, `F_VN_Clahe`, `F_VN_ReferenceColorSimilarity_*` |
| Machine learning | 12 | `F_VN_PredictSampleClass`, `F_VN_PredictBatch`, `F_VN_TrainBatch` |
| Code reading | 10 | `F_VN_DetectCodesNeuralNetwork`, `F_VN_ReadDataMatrixCodeRoi`, `F_VN_DetectBarcodesWalsh` |
| Neural network | 8 | All `F_VN_ExecuteNeuralNetwork*` variants |
| Code quality | 5 | `F_VN_GradeDataMatrixCode`, `F_VN_GradeQRCode` |
| Drawing | 5 | `F_VN_DrawComponents`, `F_VN_DrawMatches` |
| Image filtering | 4 | `F_VN_GaussianFilter`, `F_VN_BilateralFilter` |
| Others | 9 | `F_VN_Threshold`, `F_VN_DoubleThreshold`, `F_VN_OCR`, `F_VN_BlendImages`, `F_VN_ExportImageAsBmp`, the polarized image functions |

Functions not in this list always run on the calling task's core only. Simple pixel arithmetic such as `F_VN_AddImages` is usually limited by memory speed anyway, so it would gain little.

## Does it pay off?

It depends, and Beckhoff says so too: the gain depends on the system, its configuration, the functions, the image format, the image content and the number of job tasks. Splitting work has overhead, so a function on a small image or a small region of interest can even get slower. A neural network on a full image, a key point search, a large warp or a blob detection on a 12 megapixel image is where it shows.

Measure before and after (see [Measuring the gain](#measuring-the-gain)) and keep the job tasks only if the numbers justify the cores they occupy.

## Setting it up

### 1. Plan the cores

Job tasks only make sense on cores that are otherwise free. Look at the core layout under **SYSTEM > Real-Time > Settings** first. If needed, change the split between Windows and isolated cores with **Set on Target** and restart the target.

A layout that follows all the rules below, for an 8 core IPC:

| Core | Use |
| --- | --- |
| 0 | Windows only |
| 1 | Windows, plus PlcAuxTask and other non-Vision real-time with a limited real-time share |
| 2 | Machine PLC task, motion |
| 3 | Vision PLC task and Vision device tasks |
| 4 to 7 | One job task each |

With 4 cores the room is tight: one isolated core for Vision and one or two for job tasks is about what fits, and it is often better to give the Vision task a whole core and skip job tasks.

### 2. Create the job tasks

1. In the Solution Explorer, right-click **SYSTEM > Tasks** and choose **Add New Item...**.
2. Select the type **TwinCAT Job Task (Worker Task)** and give it a name, for example `JobTask1`.
3. Repeat for as many job tasks as you planned.
4. Under **SYSTEM > Real-Time**, assign each job task to its core, like any other task.

### 3. Match the floating point setting

Open each job task and set **Floating point exceptions** exactly like on the Vision PLC task that uses it. For Vision tasks that means switched off (see [02](02-installation-and-setup.md)). A mismatch here leads to exceptions and system stops that are hard to trace, because they only show up when a function happens to be split.

### 4. Fill the Vision Job Pool

The **Vision Job Pool** appears under the VISION node as soon as a Vision application exists there.

1. Double-click **Vision Job Pool** and open the **Parameter (Init)** tab.
2. In the first row, enter in the **Unit** column how many job tasks Vision should use.
3. Expand **Job Tasks**. For each array element, pick one of your job tasks in the **Value** column. Each job task can be used only once.
4. Activate the configuration.

From now on all supported functions in all Vision PLC tasks can use these job tasks.

## Rules

The restrictions, which you must follow:

- Job tasks can only be used by TwinCAT Vision.
- Never put more than one job task on the same core.
- Do not put a job task on the core of a Vision PLC task.
- Do not put a job task on the core of the PlcAuxTask.

The recommendations, which you should follow:

- Give each job task its own isolated core.
- Do not put job tasks on the default core.
- If another cyclic task has to share a core with a job task, give that cyclic task the higher priority. That task then wins, which reduces the parallel gain and can switch it off entirely while the other task runs.
- Avoid Windows cores. When Windows or other tasks take time on the same core, the job task's run time varies and the measurement becomes meaningless.

## Several programs sharing the pool

When more than one PLC task runs Vision functions, they share the same job pool. Access is decided by task priority:

- The task with the highest priority gets the job tasks when it has parallel work.
- While that task is in a sequential part of its code, lower priority tasks can use the job tasks.
- As soon as the high priority task has parallel work again, it takes them back.
- A lower priority task that loses the job tasks in the middle of a function finishes the remaining pieces on its own core, so it never waits for job tasks to become free.

In practice this means the fast, important inspection should run in the higher priority task, and a slow background job (logging images, retraining a model) in a lower one.

## Measuring the gain

Measure the time around the part that matters, with real images, and compare with the job pool set to 0 job tasks:

```iecst
VAR
    tStart      : T_DCTIME64;
    tStop       : T_DCTIME64;
    fDurationMs : LREAL;
    fMaxMs      : LREAL;
END_VAR

tStart := F_GetActualDcTime64();

hr := F_VN_FindContours(ipImageBin, ipContours, hr);   // the part you want to measure

tStop := F_GetActualDcTime64();
fDurationMs := ULINT_TO_LREAL(tStop - tStart) / 1000000.0;
fMaxMs := MAX(fMaxMs, fDurationMs);
```

Look at the maximum, not only the average. A cycle overrun is caused by the worst case.

## Troubleshooting

| Symptom | Likely cause |
| --- | --- |
| Exceptions or a system stop that only happen with job tasks enabled | Floating point exceptions differ between the PLC task and a job task |
| No speedup at all | The function is not in the parallel list; the Unit count in the job pool is 0; the configuration was not activated after changing the pool |
| Speedup varies from cycle to cycle | Job tasks share cores with Windows or other tasks; a higher priority Vision task takes the job tasks |
| Slower than without job tasks | Images or ROIs too small for the split to pay off |
| Other tasks start to overrun | A job task shares a core with a cyclic task of lower priority. Move the job task or raise the other task's priority. |

## Related pages

| Source | Content |
| --- | --- |
| [Vision Job Pool](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/5498145035.html) | The job pool parameters |
| [Job tasks](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/5750138123.html) | Creation, restrictions and prioritization |
| [CPU cores and tasks](https://infosys.beckhoff.com/content/1033/tf7xxx_tc3_vision/6917339659.html) | Task and core settings for Vision in general |
| [04 Programming model](04-programming-model.md#watchdogs) | Watchdogs, the other tool against cycle overruns |

Next: [10 Beckhoff cameras](10-beckhoff-cameras.md)
