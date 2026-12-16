"""Measure the experimental ONNX model in a fresh CPU-only host process."""

import argparse
import json
import resource
import statistics
import time
from pathlib import Path

import numpy as np
import onnxruntime as ort
from PIL import Image


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("model", type=Path)
    parser.add_argument("image", type=Path)
    args = parser.parse_args()

    with Image.open(args.image) as source:
        rgb = source.convert("RGB").resize((320, 320), Image.Resampling.BILINEAR)
        values = np.asarray(rgb, dtype=np.float32) / 255.0
    values /= float(values.max())
    values = (values - [0.485, 0.456, 0.406]) / [0.229, 0.224, 0.225]
    values = np.ascontiguousarray(values.transpose(2, 0, 1)[None], dtype=np.float32)

    options = ort.SessionOptions()
    options.intra_op_num_threads = 4
    started = time.perf_counter()
    session = ort.InferenceSession(
        str(args.model), sess_options=options, providers=["CPUExecutionProvider"]
    )
    init_ms = (time.perf_counter() - started) * 1000
    input_name = session.get_inputs()[0].name
    output_name = session.get_outputs()[0].name
    times = []
    for _ in range(6):
        started = time.perf_counter()
        output = session.run([output_name], {input_name: values})[0]
        times.append((time.perf_counter() - started) * 1000)
        if output.shape != (1, 1, 320, 320) or not np.isfinite(output).all():
            raise ValueError("Invalid mask output")
    print(
        json.dumps(
            {
                "host": "macOS CPU",
                "runtime": ort.__version__,
                "threads": 4,
                "input_shape": list(values.shape),
                "output_shape": list(output.shape),
                "init_ms": round(init_ms, 2),
                "first_ms": round(times[0], 2),
                "warm_median_ms": round(statistics.median(times[1:]), 2),
                "process_peak_rss_bytes": resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,
            },
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
