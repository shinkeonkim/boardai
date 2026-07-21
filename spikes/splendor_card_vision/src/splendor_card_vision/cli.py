from __future__ import annotations

from pathlib import Path

import typer
from rich.console import Console
from rich.table import Table

from splendor_card_vision.common.assets import discover_reference_assets
from splendor_card_vision.perception import (
    ClassifiedRegion,
    ComponentKind,
)

app = typer.Typer(help="Splendor card vision spike CLI.")
assets_app = typer.Typer(help="Inspect and preview reference assets.")
perceive_app = typer.Typer(help="Run the heuristic perception pipeline on reference images.")
app.add_typer(assets_app, name="assets")
app.add_typer(perceive_app, name="perceive")

_console = Console()

_WORKSPACE_ROOT = Path(__file__).resolve().parents[4]
_DEFAULT_ASSETS_DIR = _WORKSPACE_ROOT / "private-assets"


@assets_app.command("probe")
def probe_assets(
    directory: Path = typer.Option(
        _DEFAULT_ASSETS_DIR,
        "--dir",
        help="private-assets directory to probe.",
    ),
) -> None:
    assets = discover_reference_assets(directory)
    if not assets:
        _console.print(
            f"[yellow]No assets found under {directory}.[/yellow] "
            "Add reference images to that folder or pass --dir to a different location."
        )
        raise typer.Exit(code=0)

    table = Table(title=f"Reference assets in {directory}")
    table.add_column("Filename")
    table.add_column("Size (bytes)", justify="right")
    for asset in assets:
        table.add_row(asset.name, str(asset.stat().st_size))
    _console.print(table)


@assets_app.command("preview")
def preview_assets(
    directory: Path = typer.Option(
        _DEFAULT_ASSETS_DIR,
        "--dir",
        help="private-assets directory to preview.",
    ),
) -> None:
    try:
        import matplotlib.pyplot as plt
        from PIL import Image
    except ImportError as exc:
        _console.print(f"[red]matplotlib + pillow required: {exc}[/red]")
        raise typer.Exit(code=2) from exc

    assets = discover_reference_assets(directory)
    if not assets:
        _console.print(f"[yellow]No assets under {directory}. Nothing to preview.[/yellow]")
        raise typer.Exit(code=0)

    fig, axes = plt.subplots(1, len(assets), figsize=(6 * len(assets), 6))
    if len(assets) == 1:
        axes = [axes]
    for ax, asset in zip(axes, assets, strict=True):
        with Image.open(asset) as image:
            ax.imshow(image)
        ax.set_title(asset.name)
        ax.axis("off")
    plt.tight_layout()
    plt.show()


@perceive_app.command("summary")
def perceive_summary(
    directory: Path = typer.Option(
        _DEFAULT_ASSETS_DIR,
        "--dir",
        help="Directory holding reference images to analyze.",
    ),
) -> None:
    from splendor_card_vision.perception.classify import analyze_image

    assets = discover_reference_assets(directory)
    if not assets:
        _console.print(f"[yellow]No assets under {directory}. Nothing to analyze.[/yellow]")
        raise typer.Exit(code=0)

    for asset in assets:
        _console.rule(f"[bold]{asset.name}")
        image, regions = analyze_image(asset)
        _print_summary(regions)


def _print_summary(regions: list[ClassifiedRegion]) -> None:
    if not regions:
        _console.print("[yellow]No regions detected above the minimum area threshold.[/yellow]")
        return
    counts: dict[str, int] = {}
    for region in regions:
        key = region.kind.value
        if region.kind == ComponentKind.TOKEN:
            key = f"token:{region.color.value}"
        counts[key] = counts.get(key, 0) + 1
    table = Table("component", "count")
    for key, count in sorted(counts.items()):
        table.add_row(key, str(count))
    _console.print(table)


@perceive_app.command("annotate")
def perceive_annotate(
    directory: Path = typer.Option(
        _DEFAULT_ASSETS_DIR,
        "--dir",
        help="Directory holding reference images to analyze.",
    ),
    output_dir: Path = typer.Option(
        _WORKSPACE_ROOT / "spikes" / "splendor_card_vision" / "experiments" / "annotations",
        "--out",
        help="Directory to write annotated images to.",
    ),
) -> None:
    import cv2

    from splendor_card_vision.perception.classify import analyze_image, annotate_image

    assets = discover_reference_assets(directory)
    if not assets:
        _console.print(f"[yellow]No assets under {directory}. Nothing to annotate.[/yellow]")
        raise typer.Exit(code=0)

    output_dir.mkdir(parents=True, exist_ok=True)
    for asset in assets:
        image, regions = analyze_image(asset)
        annotated = annotate_image(image, regions)
        target = output_dir / f"annotated_{asset.stem}.jpg"
        ok, buf = cv2.imencode(".jpg", annotated)
        if not ok:
            _console.print(f"[red]Failed to encode {asset.name}[/red]")
            continue
        target.write_bytes(buf.tobytes())
        _console.print(
            f"[green]wrote[/green] {target.relative_to(_WORKSPACE_ROOT)} ({len(regions)} regions)"
        )


if __name__ == "__main__":
    app()
