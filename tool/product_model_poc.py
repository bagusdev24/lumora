"""Internal U²-NetP technical PoC. Never bundles or downloads model weights.

Run with the experiment-only Python environment. The upstream code and the
checkpoint must be placed in .experiments, which Git ignores. Outputs stay
there too. This script is not an app dependency or a license approval.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import resource
import statistics
import subprocess
import sys
import time
from pathlib import Path

import numpy as np
import onnx
import onnxruntime as ort
import torch
from PIL import Image


def digest(path: Path) -> str:
    checksum = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            checksum.update(chunk)
    return checksum.hexdigest()


def input_tensor(path: Path) -> tuple[np.ndarray, tuple[int, int]]:
    with Image.open(path) as source:
        size = source.size
        rgb = source.convert("RGB").resize((320, 320), Image.Resampling.BILINEAR)
        values = np.asarray(rgb, dtype=np.float32) / 255.0
    maximum = float(values.max())
    if maximum <= 0:
        raise ValueError("Image contains no nonzero color values")
    values /= maximum  # Match the upstream ToTensorLab(flag=0) normalization.
    values = (values - [0.485, 0.456, 0.406]) / [0.229, 0.224, 0.225]
    return np.ascontiguousarray(values.transpose(2, 0, 1)[None], dtype=np.float32), size


def normalized_mask(output: np.ndarray) -> np.ndarray:
    if output.shape != (1, 1, 320, 320) or not np.isfinite(output).all():
        raise ValueError(f"Invalid output tensor: {output.shape}")
    alpha = output[0, 0]
    low, high = float(alpha.min()), float(alpha.max())
    if high - low <= 1e-8:
        raise ValueError("Output mask has no dynamic range")
    return (alpha - low) / (high - low)


def time_runs(operation, count: int = 5) -> tuple[np.ndarray, list[float]]:
    times = []
    result = None
    for _ in range(count):
        started = time.perf_counter()
        result = operation()
        times.append((time.perf_counter() - started) * 1000)
    assert result is not None
    return result, times


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--weights", type=Path, required=True)
    parser.add_argument("--upstream", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("images", type=Path, nargs="+")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    torch.set_num_threads(4)
    sys.path.insert(0, str(args.upstream.resolve()))
    # The upstream module was inspected before import. Never execute its
    # train/test scripts or permit arbitrary Python objects from the .pth file.
    from model.u2net import U2NETP  # pylint: disable=import-error

    load_started = time.perf_counter()
    model = U2NETP(3, 1)
    state = torch.load(args.weights, map_location="cpu", weights_only=True)
    if not isinstance(state, dict):
        raise ValueError("Checkpoint is not a state dictionary")
    model.load_state_dict(state, strict=True)
    model.eval()
    load_ms = (time.perf_counter() - load_started) * 1000

    class FirstMask(torch.nn.Module):
        def __init__(self, network):
            super().__init__()
            self.network = network

        def forward(self, image):
            return self.network(image)[0]

    wrapper = FirstMask(model).eval()
    sample, _ = input_tensor(args.images[0])
    onnx_path = args.output / "u2netp.onnx"
    with torch.no_grad():
        torch.onnx.export(
            wrapper,
            torch.from_numpy(sample),
            str(onnx_path),
            input_names=["image"],
            output_names=["mask"],
            opset_version=17,
            do_constant_folding=True,
        )
    onnx.checker.check_model(str(onnx_path))

    options = ort.SessionOptions()
    options.intra_op_num_threads = 4
    session_started = time.perf_counter()
    session = ort.InferenceSession(
        str(onnx_path), sess_options=options, providers=["CPUExecutionProvider"]
    )
    session_ms = (time.perf_counter() - session_started) * 1000
    input_metadata = [(item.name, item.shape, item.type) for item in session.get_inputs()]
    output_metadata = [(item.name, item.shape, item.type) for item in session.get_outputs()]
    if len(input_metadata) != 1 or len(output_metadata) != 1:
        raise ValueError("Unexpected model input or output count")

    results = []
    for image_path in args.images:
        values, size = input_tensor(image_path)
        with torch.no_grad():
            reference = wrapper(torch.from_numpy(values)).numpy()
        prediction, times = time_runs(
            lambda: session.run([output_metadata[0][0]], {input_metadata[0][0]: values})[0]
        )
        mask = normalized_mask(prediction)
        output_name = image_path.stem.replace(" ", "_")
        mask_path = args.output / f"{output_name}_mask.png"
        Image.fromarray(np.uint8(np.rint(mask * 255)), mode="L").resize(
            size, Image.Resampling.BILINEAR
        ).save(mask_path)
        results.append(
            {
                "image": str(image_path),
                "original_size": list(size),
                "first_ms": round(times[0], 2),
                "warm_median_ms": round(statistics.median(times[1:]), 2),
                "onnx_vs_torch_max_abs": round(float(np.max(np.abs(reference - prediction))), 7),
                "mask_min": round(float(mask.min()), 5),
                "mask_max": round(float(mask.max()), 5),
                "mask_path": str(mask_path),
            }
        )

    report = {
        "model": "U2NETP",
        "model_status": "EXPERIMENTAL",
        "commercial_license_status": "PENDING",
        "distribution": "BLOCKED",
        "production_feature": "DISABLED",
        "upstream_commit": subprocess.run(
            ["git", "-C", str(args.upstream), "rev-parse", "HEAD"],
            check=True,
            capture_output=True,
            text=True,
        ).stdout.strip(),
        "weights_sha256": digest(args.weights),
        "weights_bytes": args.weights.stat().st_size,
        "onnx_sha256": digest(onnx_path),
        "onnx_bytes": onnx_path.stat().st_size,
        "versions": {
            "torch": torch.__version__,
            "onnx": onnx.__version__,
            "onnxruntime": ort.__version__,
        },
        "host": sys.platform,
        "threads": 4,
        "input": input_metadata,
        "output": output_metadata,
        "model_load_ms": round(load_ms, 2),
        "ort_session_ms": round(session_ms, 2),
        "process_peak_rss_bytes": resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,
        "images": results,
    }
    (args.output / "report.json").write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
