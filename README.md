# SketchUp Rotated Top View Exporter

A SketchUp extension for exporting orthographic top views at arbitrary rotation angles.

SketchUp's standard top view is locked to the world coordinate system. When a site, road, bridge, campus, or master plan is drawn at an angle, the default `Top View + Parallel Projection` often produces a tilted layout. This extension keeps the camera looking straight down in parallel projection, then rotates the camera `up` vector so the exported top plan can align with the model orientation you actually need.

## Features

- Rotated orthographic top view without rotating the model
- Toolbar button and graphical control panel
- Manual angle input and common angle presets
- Pick two points in the model to calculate the view angle
- Smart angle detection from model edges, including transformed groups and components
- Five in-session camera view slots
- Current viewport export
- High-resolution export with locked viewport aspect ratio
- RBZ installer included

## Installation

1. Download `TopViewExporter.rbz`.
2. Open SketchUp.
3. Go to `Extensions -> Extension Manager -> Install Extension`.
4. Select `TopViewExporter.rbz`.
5. Restart SketchUp.

If the toolbar is not visible, enable it from `View -> Toolbars -> 顶视图旋转导出`.

## Usage

Open the panel from the toolbar button or from:

```text
Extensions -> 顶视图旋转导出 -> 打开工具面板
```

Typical workflow:

1. Click `手绘划线确定角度` and pick two points along the desired plan direction.
2. Confirm the detected angle.
3. Export the current view or choose a high-resolution export size.

High-resolution export keeps the current SketchUp modeling viewport aspect ratio. If you change the width, the height updates automatically; if you change the height, the width updates automatically.

## Development

Run the helper tests with Ruby:

```powershell
ruby test\top_view_exporter_helper_test.rb
```

These tests cover pure Ruby helper behavior. SketchUp API behavior must still be verified inside SketchUp.

To rebuild the RBZ package on Windows PowerShell:

```powershell
Compress-Archive -LiteralPath 'su_top_view_exporter\top_view_exporter.rb','su_top_view_exporter\top_view_exporter_icon.svg','su_top_view_exporter\安装说明.txt' -DestinationPath 'TopViewExporter.zip' -Force
Copy-Item -LiteralPath 'TopViewExporter.zip' -Destination 'TopViewExporter.rbz' -Force
Remove-Item -LiteralPath 'TopViewExporter.zip' -Force
```

## Compatibility

- SketchUp 2020 or newer
- Windows and macOS, subject to SketchUp Ruby API compatibility

The extension has been developed and tested primarily with SketchUp 2024 on Windows.

## License

MIT License. See [LICENSE](LICENSE).
