from contextlib import asynccontextmanager
import io
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from PIL import Image, UnidentifiedImageError
from pydantic import BaseModel, Field

from nlp.enricher import NLLB_LANGUAGE_CODES, VocabularyEnricher
from vision.detector import ObjectDetector

detector: ObjectDetector | None = None
enricher: VocabularyEnricher | None = None


class EnrichRequest(BaseModel):
    labels: list[str] = Field(..., min_length=1)
    target_language: str


@asynccontextmanager
async def lifespan(_app: FastAPI):
    global detector, enricher
    detector = ObjectDetector()
    enricher = VocabularyEnricher()
    yield


app = FastAPI(title="LingoLens ML Service", lifespan=lifespan)


@app.get("/health")
def health() -> dict:
    return {
        "status": "ok",
        "detector_loaded": detector is not None,
        "enricher_loaded": enricher is not None,
    }


@app.post("/detect")
async def detect_objects(
    image: UploadFile = File(...),
    confidence: float = Form(0.15),
    classes: str | None = Form(None),
) -> dict:
    if detector is None:
        raise HTTPException(status_code=503, detail="Object detector is not initialized")

    raw_bytes = await image.read()
    try:
        pil_image = Image.open(io.BytesIO(raw_bytes))
    except UnidentifiedImageError as exc:
        raise HTTPException(status_code=400, detail="Uploaded file is not a valid image") from exc

    custom_classes = (
        [item.strip() for item in classes.split(",") if item.strip()]
        if classes
        else None
    )

    detections = detector.detect(
        pil_image,
        confidence_threshold=confidence,
        custom_classes=custom_classes,
    )

    return {
        "image_width": pil_image.width,
        "image_height": pil_image.height,
        "count": len(detections),
        "detections": [item.to_dict() for item in detections],
    }


@app.post("/enrich")
def enrich_vocabulary(payload: EnrichRequest) -> dict:
    if enricher is None:
        raise HTTPException(status_code=503, detail="Vocabulary enricher is not initialized")

    if payload.target_language not in NLLB_LANGUAGE_CODES:
        raise HTTPException(
            status_code=400,
            detail=f"Unsupported language code: {payload.target_language}",
        )

    items = enricher.enrich_many(payload.labels, payload.target_language)
    return {
        "target_language": payload.target_language,
        "items": [item.to_dict() for item in items],
    }
