from __future__ import annotations

from pathlib import Path

import typer
from rich.console import Console
from rich.table import Table

from splendor_card_vision.common.assets import discover_reference_assets

app = typer.Typer(help="Splendor card vision spike CLI.")
assets_app = typer.Typer(help="Inspect and preview reference assets.")
app.add_typer(assets_app, name="assets")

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


if __name__ == "__main__":
    app()
