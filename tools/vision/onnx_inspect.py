"""Show what a PLC program needs to know about an ONNX model.

Prints the inputs and outputs of an ONNX file with their shapes and element
types, the opset version and the operators it uses, and suggests the matching
TwinCAT Vision constants: the ETcVnDataLayout for F_VN_ConvertDataLayout, the
aInputShape array for FB_VN_ReadNeuralNetwork and the input size.

This is an offline convenience. It does not tell you whether TwinCAT Vision
supports every operator in the model. Run Beckhoff's Neural Network
Compatibility Check (OnnxCompatibilityCheck.exe) for that.

Usage:
    pip install onnx
    python onnx_inspect.py model.onnx
    python onnx_inspect.py model.onnx --json      # machine readable output
"""

import argparse
import json
import sys
from collections import Counter
from pathlib import Path

try:
    import onnx
except ImportError:
    sys.exit("The onnx package is missing. Install it with: pip install onnx")


def element_type_name(code):
    try:
        return onnx.TensorProto.DataType.Name(code)
    except ValueError:
        return f"type {code}"


def shape_of(value_info):
    """Return the shape as a list of ints, with None for dynamic dimensions,
    plus the names of the dynamic dimensions."""
    dims, dynamic = [], []
    tensor_type = value_info.type.tensor_type
    if not tensor_type.HasField("shape"):
        return None, []
    for dim in tensor_type.shape.dim:
        if dim.HasField("dim_value"):
            dims.append(dim.dim_value)
        else:
            dims.append(None)
            dynamic.append(dim.dim_param or "?")
    return dims, dynamic


def guess_layout(dims):
    """Guess the ETcVnDataLayout of an image-like input. Like Beckhoff's tool,
    this assumes a batch size of 1 and fewer channels than width or height."""
    if not dims or any(d is None for d in dims):
        return None
    if len(dims) == 4:
        _, a, b, c = dims
        if a <= 4 and a < b and a < c:
            return "TCVN_DL_4D_NCHW"
        if c <= 4 and c < a and c < b:
            return "TCVN_DL_4D_NHWC"
    if len(dims) == 3:
        a, b, c = dims
        if a <= 4 and a < b and a < c:
            return "TCVN_DL_3D_CHW"
        if c <= 4 and c < a and c < b:
            return "TCVN_DL_3D_HWC"
    if len(dims) == 2:
        return "TCVN_DL_2D_HW"
    return None


def image_size(dims, layout):
    """Return (channels, height, width) for a known layout."""
    if layout == "TCVN_DL_4D_NCHW":
        return dims[1], dims[2], dims[3]
    if layout == "TCVN_DL_4D_NHWC":
        return dims[3], dims[1], dims[2]
    if layout == "TCVN_DL_3D_CHW":
        return dims[0], dims[1], dims[2]
    if layout == "TCVN_DL_3D_HWC":
        return dims[2], dims[0], dims[1]
    return None


def describe(path):
    model = onnx.load(str(path), load_external_data=False)
    graph = model.graph
    initializers = {init.name for init in graph.initializer}

    def tensors(values):
        result = []
        for value in values:
            if value.name in initializers:
                continue
            dims, dynamic = shape_of(value)
            entry = {
                "name": value.name,
                "element_type": element_type_name(value.type.tensor_type.elem_type),
                "shape": dims,
                "dynamic_dims": dynamic,
            }
            layout = guess_layout(dims)
            if layout:
                entry["layout"] = layout
            result.append(entry)
        return result

    return {
        "file": str(path),
        "ir_version": model.ir_version,
        "producer": f"{model.producer_name} {model.producer_version}".strip(),
        "opsets": {imp.domain or "ai.onnx": imp.version for imp in model.opset_import},
        "inputs": tensors(graph.input),
        "outputs": tensors(graph.output),
        "operators": dict(sorted(Counter(node.op_type for node in graph.node).items())),
    }


def fmt_shape(entry):
    if entry["shape"] is None:
        return "unknown"
    return "[" + ", ".join("?" if d is None else str(d) for d in entry["shape"]) + "]"


def plc_hints(info):
    lines = []
    inputs = info["inputs"]
    if len(inputs) == 1:
        lines.append("Single input: use F_VN_ExecuteNeuralNetwork (or _SO / _MO for chosen outputs).")
    else:
        names = ";".join(i["name"] for i in inputs)
        lines.append(f"{len(inputs)} inputs: use F_VN_ExecuteNeuralNetwork_MI, _MISO or _MIMO_String.")
        lines.append(f"  sInputNames := '{names}';")
    if len(info["outputs"]) > 1:
        names = ";".join(o["name"] for o in info["outputs"])
        lines.append(f"{len(info['outputs'])} outputs: names for _MIMO_String: '{names}'")

    for entry in inputs:
        dims = entry["shape"]
        lines.append("")
        lines.append(f"Input '{entry['name']}':")
        if entry["element_type"] != "FLOAT":
            lines.append(f"  Element type is {entry['element_type']}, not FLOAT (REAL). Check the conversion step.")
        if entry["dynamic_dims"]:
            lines.append(f"  Dynamic dimensions {entry['dynamic_dims']}: choose a size and test it with")
            lines.append("  OnnxCompatibilityCheck.exe <model> \"1,3,224,224\" and with aInputShape when loading.")
            continue
        if not dims:
            continue
        shape_array = ", ".join(str(d) for d in [len(dims)] + dims)
        lines.append(f"  aInputShape : TcVnArray33_UDINT := [{shape_array}];")
        layout = entry.get("layout")
        if layout:
            channels, height, width = image_size(dims, layout)
            lines.append(f"  F_VN_ConvertDataLayout(..., TCVN_DL_DEFAULT, {layout}, hr);")
            lines.append(f"  cInputWidth := {width}; cInputHeight := {height}; cInputChannels := {channels};")
        else:
            lines.append("  Not an image layout. Build the tensor with F_VN_ReshapeImage.")

    for entry in info["outputs"]:
        dims = entry["shape"]
        if dims and all(d is not None for d in dims):
            count = 1
            for d in dims:
                count *= d
            lines.append("")
            lines.append(f"Output '{entry['name']}' {fmt_shape(entry)}: {count} values.")
            if len(dims) == 2 and dims[0] == 1:
                lines.append(f"  Looks like a classifier with {dims[1]} classes: F_VN_SoftMax, then F_VN_MaxPixelValue.")
    return lines


def main():
    parser = argparse.ArgumentParser(description="Inspect an ONNX model for use with TwinCAT Vision")
    parser.add_argument("model", type=Path)
    parser.add_argument("--json", action="store_true", help="print machine readable JSON")
    args = parser.parse_args()

    if not args.model.is_file():
        sys.exit(f"File not found: {args.model}")

    info = describe(args.model)
    if args.json:
        print(json.dumps(info, indent=2))
        return

    print(f"Model:     {info['file']}")
    if info["producer"]:
        print(f"Producer:  {info['producer']}")
    print("Opsets:    " + ", ".join(f"{d} {v}" for d, v in info["opsets"].items()))
    print()
    print(f"Inputs ({len(info['inputs'])}):")
    for entry in info["inputs"]:
        extra = f"  {entry['layout']}" if "layout" in entry else ""
        print(f"  '{entry['name']}' {fmt_shape(entry)} {entry['element_type']}{extra}")
    print(f"Outputs ({len(info['outputs'])}):")
    for entry in info["outputs"]:
        print(f"  '{entry['name']}' {fmt_shape(entry)} {entry['element_type']}")
    print()
    print("Operators: " + ", ".join(f"{op} x{n}" for op, n in info["operators"].items()))
    print()
    print("For the PLC program")
    print("-------------------")
    for line in plc_hints(info):
        print(line)
    print()
    print("Run Beckhoff's OnnxCompatibilityCheck.exe to confirm TwinCAT Vision supports this model.")


if __name__ == "__main__":
    main()
