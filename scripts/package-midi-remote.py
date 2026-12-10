"""Build the MIDI Remote ZIP in Cubase's expected directory structure."""

from pathlib import Path
import sys
from zipfile import ZIP_DEFLATED, ZipFile


def package_driver(output_path: Path) -> None:
    """Archive only the MIDI Remote driver, with its installation path."""
    root = Path(__file__).resolve().parent.parent
    script_name = "Behringer_BehringerFCB1010UnO2.js"
    archive_path = f"Behringer/BehringerFCB1010UnO2/{script_name}"
    with ZipFile(output_path, "w", compression=ZIP_DEFLATED) as package:
        package.write(root / script_name, archive_path)
    print(f"Created {output_path}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: package-midi-remote.py OUTPUT.zip")
    package_driver(Path(sys.argv[1]))
