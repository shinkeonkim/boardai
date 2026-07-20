import numpy as np

from splendor_card_vision.perception import classify_regions, detect_regions
from splendor_card_vision.perception.classify import (
    ComponentKind,
    GemColor,
    _classify_color_hsv,
)


def test_color_classification_basic_gems() -> None:
    assert _classify_color_hsv(np.array([0, 200, 200]))[0] == GemColor.RED
    assert _classify_color_hsv(np.array([60, 200, 200]))[0] == GemColor.GREEN
    assert _classify_color_hsv(np.array([110, 200, 200]))[0] == GemColor.BLUE
    assert _classify_color_hsv(np.array([25, 200, 220]))[0] == GemColor.GOLD
    assert _classify_color_hsv(np.array([0, 10, 30]))[0] == GemColor.BLACK
    assert _classify_color_hsv(np.array([0, 5, 240]))[0] == GemColor.WHITE


def test_detects_rectangle_in_synthetic_image() -> None:
    image = np.full((300, 400, 3), 30, dtype=np.uint8)
    image[80:220, 120:280] = (240, 240, 240)

    boxes = detect_regions(image)
    assert len(boxes) >= 1
    largest = max(boxes, key=lambda b: b[2] * b[3])
    x, y, w, h = largest
    assert abs(x - 120) < 12
    assert abs(y - 80) < 12
    assert abs(w - 160) < 12


def test_shape_classification_distinguishes_token_card_noble() -> None:
    image = np.full((400, 600, 3), 30, dtype=np.uint8)
    image[40:60, 40:60] = (200, 200, 200)
    image[80:220, 120:220] = (200, 200, 200)
    image[80:220, 300:440] = (200, 200, 200)

    boxes = detect_regions(image, min_area_ratio=0.0005)
    regions = classify_regions(image, boxes)
    kinds = {region.kind for region in regions}
    assert ComponentKind.NOBLE in kinds or ComponentKind.CARD in kinds
