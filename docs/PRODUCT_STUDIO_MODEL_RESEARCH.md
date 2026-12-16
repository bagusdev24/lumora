# Product Studio model and runtime research

Verified against primary sources on 2026-12-15 (Asia/Jakarta). This is a candidate screen, not a model approval or Android benchmark. No weights have been downloaded, converted, bundled, or tested here.

## Model decision matrix

| Candidate | Published artifact and purpose | Rights evidence | Product Studio decision |
| --- | --- | --- | --- |
| [U²-NetP](https://github.com/xuebinqin/U-2-Net/blob/master/README.md) | Authors link a 4.7 MB PyTorch checkpoint. Salient object segmentation, not true alpha matting. | Repository [LICENSE](https://github.com/xuebinqin/U-2-Net/blob/master/LICENSE) is Apache-2.0. The [maintainer explicitly states](https://github.com/xuebinqin/U-2-Net/issues/208) released models share this license, confirms U²-NetP was trained on DUTS, and asks users to check dataset licenses separately. | **First technical PoC candidate, dataset-rights gate open.** Smallest author-published candidate here. Test diverse products, edge detail, glass, and reflective goods; do not bundle until dataset-derived commercial-use risk is resolved. |
| [U²-Net](https://github.com/xuebinqin/U-2-Net/blob/master/README.md) | Authors list a 176.3 MB PyTorch checkpoint for saliency detection. | Same Apache-2.0 maintainer statement and DUTS training-data caveat as U²-NetP. | Too large as an initial bundled mobile model; useful quality comparison only. |
| [IS-Net / DIS](https://github.com/xuebinqin/DIS) | Dichotomous image segmentation with high-detail targets; official repo supplies weights and implementation. | Weight-specific commercial redistribution and training-data terms remain unverified; [commercial-use request](https://github.com/xuebinqin/DIS/issues/150) shows this is a live question. | Hold. Higher-resolution detail may help product edges, but do not bundle without clear rights, measured size, and mobile profiling. |
| [MODNet](https://github.com/ZHKKKe/MODNet) | Real-time **portrait** matting; the official paper and repo frame its target as people. | Repository [LICENSE](https://github.com/ZHKKKe/MODNet/blob/master/LICENSE) is Apache-2.0; the authors discussed pretrained weights in a [license clarification](https://github.com/ZHKKKe/MODNet/issues/25). Dataset and exact checkpoint terms still need review. | Reject for product-default model because its training target is portraits, regardless of apparent speed. |
| [BiRefNet v1](https://github.com/ZhengPeng7/BiRefNet) | High-resolution dichotomous segmentation. Official [release](https://github.com/ZhengPeng7/BiRefNet/releases) lists ONNX variants from 214 MB (tiny backbone) to 928 MB. | The authors explicitly discuss [commercial use of released weights](https://github.com/ZhengPeng7/BiRefNet), saying MIT applies, with stated caveats. | Reject for bundled mobile baseline on size and likely memory cost; useful offline quality reference. Published GPU figures are not Android CPU measurements. |
| [BiRefNet v2](https://github.com/ZhengPeng7/BiRefNet-V2) | Later model with official statement that code, models, and weights are MIT; backbone weights also carry a DINOv3 license. | Dual obligations require review of the bundled checkpoint and DINOv3 terms. | Hold; no mobile-size or Android CPU proof. |

No candidate has a measured product-category score, CPU latency, peak memory, fine-edge rating, transparency score, reflection score, or quantization validation in this repository. Those cells must remain **unknown** until tested on licensed or synthetic fixtures and target Android hardware. Paper and upstream metrics cannot substitute for this evidence. A saliency mask also does not inherently provide clean alpha for transparent objects.

### U²-NetP training-data rights

The [official DUTS dataset page](https://saliencydetection.net/duts/) says its training images came from ImageNet DET and that the annotation authors reserve all rights. It supplies research citation instructions but no explicit commercial redistribution grant for the images, annotations, or downstream weights. The U²-Net [maintainer's answer](https://github.com/xuebinqin/U-2-Net/issues/208) licenses the released model under Apache-2.0 but expressly leaves dataset terms to users. A [2026 follow-up question](https://github.com/xuebinqin/U-2-Net/issues/409) seeking explicit commercial and redistributed ONNX confirmation remains unanswered. These facts do not establish that a derived checkpoint is prohibited; they leave a genuine unresolved rights question for commercial bundling. Technical PoC using approved fixtures can proceed, but obtain a rights review or explicit clarification before shipping the checkpoint.

### Lightweight alternative screen

No product-oriented model with **both** a small official artifact and unambiguous commercial redistribution evidence was found in this pass. The [Eraser model card](https://huggingface.co/JvasquezT/eraser) describes a 3.9M-parameter, product-photo-focused model and a 7.9 MB FP16 ONNX artifact, but marks it **CC BY-NC 4.0**, so it cannot be the commercial default. The [BRIA RMBG-1.4 card](https://huggingface.co/briaai/RMBG-1.4) is likewise non-commercial. The author-published BiRefNet "tiny" ONNX artifact is 214 MB, far beyond U²-NetP. Third-party conversions or mirrors are not a substitute for primary-source rights and provenance.

## Runtime comparison

| Runtime | Verified capabilities and tradeoff | Decision |
| --- | --- | --- |
| [ONNX Runtime Android](https://onnxruntime.ai/docs/tutorials/mobile/) | Official Java/C/C++ Android package supports CPU and ONNX models. Full prebuilt runtime is the fastest route to a model proof. Official docs show [model-specific reduced-operator builds](https://onnxruntime.ai/docs/build/custom.html) and an example AAR reduction from 24.4 MB to 7.5 MB; those numbers are **Microsoft's example**, not Lumora measurements. [Android build guidance](https://onnxruntime.ai/docs/build/android.html) includes R8 rules. Native Android channel integration and ABI packaging must be measured. | Preferred **PoC runtime** for an ONNX conversion. Keep CPU as reliable fallback; consider a custom single-runtime build only after tensors and operators pass. |
| [LiteRT](https://developers.google.com/edge/litert) | Google documents Android CPU/GPU/NPU inference and conversion from PyTorch/TensorFlow/JAX to `.tflite`. Conversion and operator parity for the chosen model have not been established. Runtime size and memory in this project are unknown. | Alternative if model conversion and actual Android runs outperform ONNX Runtime without quality loss. Do not ship both. |

## Required gate before feature enablement

1. Pin the **exact** upstream checkpoint URL and version; preserve Apache-2.0 license and paper/repository attribution. Resolve the documented DUTS/ImageNet training-data rights question before commercial bundling, despite the maintainer's Apache-2.0 model license.
2. Record SHA-256 of original and converted artifacts, conversion command, tensor names/shapes/ranges, normalization, output validation, and required operators.
3. Run real inference on approved product fixtures covering clothing, cosmetics, packaging, food, glass, glossy objects, and low-contrast edges. Save masks and visually inspect them. Measure CPU time and peak memory on a development host and then Android separately.
4. Build an APK to measure per-ABI size contribution. Verify cancellation, failure recovery, and correct output alpha. Until these gates pass, keep Product Studio background removal disabled with an honest explanation.

Research skill used: `mattpocock-skills:research` for primary-source model and runtime comparison.
