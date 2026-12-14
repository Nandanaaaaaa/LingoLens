from dataclasses import dataclass
from pathlib import Path
from PIL import Image
from ultralytics import YOLOWorld


@dataclass(frozen=True)
class Detection:
    label: str
    confidence: float
    bbox_x: float
    bbox_y: float
    bbox_width: float
    bbox_height: float

    def to_dict(self) -> dict:
        return {
            "label": self.label,
            "confidence": round(self.confidence, 4),
            "bbox_x": round(self.bbox_x, 4),
            "bbox_y": round(self.bbox_y, 4),
            "bbox_width": round(self.bbox_width, 4),
            "bbox_height": round(self.bbox_height, 4),
        }


class ObjectDetector:
    """
    Open-vocabulary object detector powered by YOLO-World.

    Unlike fixed-class YOLOv8 (80 COCO classes), YOLO-World aligns visual
    region features with CLIP text embeddings so we can supply an arbitrary
    vocabulary list (e.g., "kettle", "plate", "mug") without retraining.
    """

    def __init__(
        self,
        model_name: str = "yolov8s-worldv2.pt",
        vocab_path: Path | None = None,
    ) -> None:
        self.model = YOLOWorld(model_name)
        self.default_classes = self._load_vocab(vocab_path)
        self.current_classes = list(self.default_classes)
        self.model.set_classes(self.current_classes)

    def detect(
        self,
        image: Image.Image,
        confidence_threshold: float = 0.15,
        iou_threshold: float = 0.45,
        custom_classes: list[str] | None = None,
    ) -> list[Detection]:
        if custom_classes:
            merged = list(dict.fromkeys([*custom_classes, *self.default_classes]))
            target_classes = merged
        else:
            target_classes = self.default_classes

        if target_classes != self.current_classes:
            self.model.set_classes(target_classes)
            self.current_classes = list(target_classes)

        rgb_image = image.convert("RGB")
        detections = self._run_inference(rgb_image, confidence_threshold, iou_threshold)

        # Open-vocabulary zero-shot scores can be lower than closed-set YOLOv8;
        # if nothing clears the primary threshold, retry at a softer threshold.
        if not detections and confidence_threshold > 0.08:
            detections = self._run_inference(rgb_image, 0.08, iou_threshold)[:5]

        return detections

    def _run_inference(
        self,
        rgb_image: Image.Image,
        confidence_threshold: float,
        iou_threshold: float,
    ) -> list[Detection]:
        img_width, img_height = rgb_image.size

        # Run forward pass + Non-Maximum Suppression (NMS) inside Ultralytics.
        results = self.model.predict(
            source=rgb_image,
            conf=confidence_threshold,
            iou=iou_threshold,
            verbose=False,
        )

        detections: list[Detection] = []
        result = results[0]

        for box in result.boxes:
            x1, y1, x2, y2 = box.xyxy[0].tolist()
            conf = float(box.conf[0])
            class_id = int(box.cls[0])
            label = result.names[class_id]

            # Normalize pixel coordinates to [0.0, 1.0] top-left + width/height
            # so bounding boxes scale cleanly to any screen size in Rails.
            norm_x = max(0.0, min(1.0, x1 / img_width))
            norm_y = max(0.0, min(1.0, y1 / img_height))
            norm_w = max(0.0, min(1.0 - norm_x, (x2 - x1) / img_width))
            norm_h = max(0.0, min(1.0 - norm_y, (y2 - y1) / img_height))

            detections.append(
                Detection(
                    label=label,
                    confidence=conf,
                    bbox_x=norm_x,
                    bbox_y=norm_y,
                    bbox_width=norm_w,
                    bbox_height=norm_h,
                )
            )

        detections.sort(key=lambda d: d.confidence, reverse=True)
        return detections

    @staticmethod
    def _load_vocab(vocab_path: Path | None) -> list[str]:
        path = vocab_path or Path(__file__).resolve().parent.parent / "vocab" / "everyday_objects.txt"
        lines = path.read_text(encoding="utf-8").splitlines()
        cleaned = [line.strip() for line in lines if line.strip() and not line.strip().startswith("#")]
        return list(dict.fromkeys(cleaned))
