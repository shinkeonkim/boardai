from pathlib import Path

from splendor_card_vision.common.assets import discover_reference_assets


def test_discover_returns_empty_for_missing_directory(tmp_path: Path) -> None:
    result = discover_reference_assets(tmp_path / "does-not-exist")

    assert result == []


def test_discover_filters_image_files(tmp_path: Path) -> None:
    (tmp_path / "card.jpg").write_bytes(b"jpeg-bytes")
    (tmp_path / "notes.txt").write_text("ignore me", encoding="utf-8")
    (tmp_path / "token.PNG").write_bytes(b"png-bytes")

    result = discover_reference_assets(tmp_path)

    assert [p.name for p in result] == ["card.jpg", "token.PNG"]
