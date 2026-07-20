from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from pathlib import Path

import cv2
import numpy as np


class ComponentKind(str, Enum):
    CARD = "card"
    NOBLE = "noble"
    TOKEN = "token"
    UNKNOWN = "unknown"


class GemColor(str, Enum):
    WHITE = "white"
    BLUE = "blue"
    GREEN = "green"
    RED = "red"
    BLACK = "black"
    GOLD = "gold"
    UNKNOWN = "unknown"


@dataclass(frozen=True)
class ClassifiedRegion:
    kind: ComponentKind
    bbox: tuple[int, int, int, int]
    aspect_ratio: float
    relative_area: float
    color: GemColor
    confidence: float


_GEM_HSV_RANGES: dict[GemColor, list[tuple[np.ndarray, np.ndarray]]] = {
    GemColor.RED: [
        (np.array([0, 90, 60], dtype=np.uint8), np.array([10, 255, 255], dtype=np.uint8)),
        (np.array([170, 90, 60], dtype=np.uint8), np.array([180, 255, 255], dtype=np.uint8)),
    ],
    GemColor.GREEN: [
        (np.array([40, 60, 60], dtype=np.uint8), np.array([85, 255, 255], dtype=np.uint8)),
    ],
    GemColor.BLUE: [
        (np.array([95, 60, 60], dtype=np.uint8), np.array([130, 255, 255], dtype=np.uint8)),
    ],
    GemColor.GOLD: [
        (np.array([15, 90, 120], dtype=np.uint8), np.array([32, 255, 255], dtype=np.uint8)),
    ],
}


def _classify_color_hsv(mean_hsv: np.ndarray) -> tuple[GemColor, float]:
    h, s, v = int(mean_hsv[0]), int(mean_hsv[1]), int(mean_hsv[2])
    if v < 55 and s < 80:
        return GemColor.BLACK, 0.7
    if v > 200 and s < 55:
        return GemColor.WHITE, 0.7
    for color, ranges in _GEM_HSV_RANGES.items():
        for lo, hi in ranges:
            if lo[0] <= h <= hi[0] and s >= lo[1] and v >= lo[2]:
                return color, 0.75
    return GemColor.UNKNOWN, 0.2


def _load_image(path: Path) -> np.ndarray:
    data = np.fromfile(str(path), dtype=np.uint8)
    image = cv2.imdecode(data, cv2.IMREAD_COLOR)
    if image is None:
        raise ValueError(f"cannot decode image: {path}")
    return image


def detect_regions(image: np.ndarray, *, min_area_ratio: float = 0.0015) -> list[tuple[int, int, int, int]]:
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)
    edges = cv2.Canny(blurred, 40, 130)
    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (5, 5))
    closed = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, kernel, iterations=2)
    contours, _ = cv2.findContours(closed, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    h, w = image.shape[:2]
    frame_area = float(h * w)
    boxes: list[tuple[int, int, int, int]] = []
    for c in contours:
        x, y, cw, ch = cv2.boundingRect(c)
        area = cw * ch
        if area / frame_area < min_area_ratio:
            continue
        if cw < 20 or ch < 20:
            continue
        boxes.append((x, y, cw, ch))
    return boxes


def _classify_shape(cw: int, ch: int, relative_area: float) -> ComponentKind:
    if ch == 0:
        return ComponentKind.UNKNOWN
    aspect = cw / ch
    if 0.55 <= aspect <= 0.85 and relative_area >= 0.02:
        return ComponentKind.CARD
    if 0.85 <= aspect <= 1.15 and 0.02 <= relative_area < 0.15:
        return ComponentKind.NOBLE
    if 0.85 <= aspect <= 1.15 and relative_area < 0.02:
        return ComponentKind.TOKEN
    if 0.9 <= aspect <= 1.1 and relative_area >= 0.15:
        return ComponentKind.NOBLE
    return ComponentKind.UNKNOWN


def classify_regions(image: np.ndarray, boxes: list[tuple[int, int, int, int]]) -> list[ClassifiedRegion]:
    h, w = image.shape[:2]
    frame_area = float(h * w)
    hsv = cv2.cvtColor(image, cv2.COLOR_BGR2HSV)
    results: list[ClassifiedRegion] = []
    for x, y, cw, ch in boxes:
        crop = hsv[y : y + ch, x : x + cw]
        if crop.size == 0:
            continue
        mean_hsv = np.mean(crop.reshape(-1, 3), axis=0)
        color, color_conf = _classify_color_hsv(mean_hsv)
        aspect = cw / ch if ch else 0.0
        relative_area = (cw * ch) / frame_area
        kind = _classify_shape(cw, ch, relative_area)
        results.append(
            ClassifiedRegion(
                kind=kind,
                bbox=(x, y, cw, ch),
                aspect_ratio=aspect,
                relative_area=relative_area,
                color=color if kind == ComponentKind.TOKEN else GemColor.UNKNOWN,
                confidence=(color_conf if kind == ComponentKind.TOKEN else 0.55),
            )
        )
    return results


def annotate_image(image: np.ndarray, regions: list[ClassifiedRegion]) -> np.ndarray:
    output = image.copy()
    color_map: dict[ComponentKind, tuple[int, int, int]] = {
        ComponentKind.CARD: (255, 200, 0),
        ComponentKind.NOBLE: (180, 60, 240),
        ComponentKind.TOKEN: (60, 220, 60),
        ComponentKind.UNKNOWN: (100, 100, 100),
    }
    for region in regions:
        x, y, cw, ch = region.bbox
        color = color_map[region.kind]
        cv2.rectangle(output, (x, y), (x + cw, y + ch), color, 3)
        label = region.kind.value
        if region.kind == ComponentKind.TOKEN and region.color != GemColor.UNKNOWN:
            label = f"token:{region.color.value}"
        cv2.putText(
            output,
            label,
            (x, max(y - 8, 12)),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.65,
            color,
            2,
        )
    return output


def analyze_image(path: Path) -> tuple[np.ndarray, list[ClassifiedRegion]]:
    image = _load_image(path)
    boxes = detect_regions(image)
    regions = classify_regions(image, boxes)
    return image, regions
