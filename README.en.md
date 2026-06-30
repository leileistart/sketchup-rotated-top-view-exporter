# SketchUp Rotated Top View Exporter

[中文](README.md) | [English](README.en.md)

> A small SketchUp extension for architects, landscape architects, planners, and site designers.  
> It exports a **parallel-projection, true top view** while letting you freely rotate the drawing direction.

[Download the latest RBZ installer](https://github.com/leileistart/sketchup-rotated-top-view-exporter/releases/download/v3.1.1/TopViewExporter.rbz)

![Problem and solution](docs/images/problem-solution-en.svg)

## What Problem Does It Solve?

When preparing site plans, landscape drawings, road layouts, campus plans, or master plans in SketchUp, the model is often not aligned with the world X/Y axes.

SketchUp's default `Top View + Parallel Projection` always follows the world coordinate system. This means a diagonal site is exported as a diagonal drawing. That is awkward for presentation boards, diagram backgrounds, colored plans, and downstream work in Photoshop, Illustrator, CAD, or layout software.

You can manually orbit the camera until the plan "looks right", but then the camera is no longer guaranteed to be a true top view.

This extension solves that small but very common problem:

**It does not rotate your model. It does not change coordinates. It only rotates the top-view image direction.**

The camera still looks straight down in parallel projection. The extension rotates the camera's up direction, so the exported plan can align with the direction you actually want.

## Who Is This For?

This extension is designed for:

- Architects
- Landscape architects
- Urban designers
- Planning designers
- Site and master plan designers
- Road, bridge, infrastructure, and campus modeling workflows

If you often export plan-view images from SketchUp for presentation, analysis, or post-production, this tool removes a small but persistent friction point.

## Key Features

![Feature overview](docs/images/feature-overview-en.svg)

### 1. True Orthographic Top View

The extension does not rely on manually orbiting the camera.

It keeps the camera looking vertically downward and keeps parallel projection enabled. The result is still a proper orthographic top-plan image.

### 2. Free View Rotation

You can type any rotation angle or use quick preset buttons:

- 0 degrees
- 15 degrees
- 30 degrees
- 45 degrees
- 60 degrees
- 90 degrees
- 135 degrees
- 180 degrees

### 3. Pick Two Points to Define the Angle

If you do not know the exact site angle, pick two points along a road edge, building edge, site axis, or any line you want to become horizontal.

The extension calculates the angle from those two points and applies the rotated top view.

### 4. Smart Direction Detection

The extension can scan horizontal model edges and suggest dominant directions.

This works best for clean, rectilinear models. If the model contains many decorative curves, contour lines, terrain edges, or non-primary lines, the two-point angle tool is usually more reliable.

### 5. Five Temporary View Slots

You can save up to five camera states during the current SketchUp session.

Example uses:

- Slot 1: main site axis
- Slot 2: road direction
- Slot 3: building group direction
- Slot 4: presentation export direction
- Slot 5: original working view

Current limitation: these slots are session-based. They are cleared after restarting SketchUp.

### 6. High-Resolution Export With Locked Viewport Aspect Ratio

High-resolution export follows the current SketchUp modeling viewport aspect ratio.

That means:

- Change the width, and the height updates automatically.
- Change the height, and the width updates automatically.
- Resize SketchUp, move toolbars, dock panels, or switch displays, and the export ratio follows the current viewport.

![Workflow](docs/images/workflow-en.svg)

## Installation

1. Download [TopViewExporter.rbz](https://github.com/leileistart/sketchup-rotated-top-view-exporter/releases/download/v3.1.1/TopViewExporter.rbz).
2. Open SketchUp.
3. Go to `Extensions -> Extension Manager`.
4. Click `Install Extension`.
5. Select `TopViewExporter.rbz`.
6. Restart SketchUp.

If the toolbar button is not visible:

1. Go to `View -> Toolbars`.
2. Enable `顶视图旋转导出`.
3. Drag the toolbar button to your preferred toolbar area.

## Basic Workflow

Open the panel from:

```text
Extensions -> 顶视图旋转导出 -> 打开工具面板
```

Or click the toolbar icon.

Recommended workflow:

1. Open your SketchUp model.
2. Open the extension panel.
3. Click `手绘划线确定角度`.
4. Pick two points along the direction you want to align.
5. Confirm and apply the detected angle.
6. Export the current view or choose a high-resolution export size.

## Panel Guide

![Panel guide](docs/images/panel-guide-en.svg)

| Panel Area | Purpose |
| --- | --- |
| Rotate Top View | Type an angle or use preset angle buttons |
| Angle Tools | Pick two points or run smart detection |
| View Slots | Save and restore temporary camera views |
| Export | Export the current viewport or a high-resolution image |

## FAQ

### Does This Extension Rotate My Model?

No.

It only changes the camera. Your geometry, coordinates, groups, components, and model axes are not modified.

### Why Not Just Use SketchUp's Default Top View?

SketchUp's default top view is locked to the world coordinate system. If the site is diagonal, the exported plan is diagonal too.

This extension keeps the orthographic top-view relationship but lets the image direction match your design layout.

### Why Not Manually Orbit the Camera?

Manual orbiting is imprecise. The view may look close to top-down, but the camera can be slightly tilted.

This extension keeps the camera mathematically vertical while rotating only the image direction.

### When Can Smart Detection Be Wrong?

Smart detection may be affected by dense contour lines, decorative curves, terrain edges, or many secondary line segments.

For complex models, use the two-point angle tool and pick a clear site axis or road/building edge.

## Version

Current version: `v3.1.1`

Release page:  
https://github.com/leileistart/sketchup-rotated-top-view-exporter/releases/tag/v3.1.1

## Development

Run helper tests:

```powershell
ruby test\top_view_exporter_helper_test.rb
```

Rebuild the RBZ package on Windows PowerShell:

```powershell
Compress-Archive -LiteralPath 'su_top_view_exporter\top_view_exporter.rb','su_top_view_exporter\top_view_exporter_icon.svg','su_top_view_exporter\安装说明.txt' -DestinationPath 'TopViewExporter.zip' -Force
Copy-Item -LiteralPath 'TopViewExporter.zip' -Destination 'TopViewExporter.rbz' -Force
Remove-Item -LiteralPath 'TopViewExporter.zip' -Force
```

## Compatibility

- SketchUp 2020 or newer
- Windows / macOS
- Developed and tested mainly with SketchUp 2024 on Windows

## License

MIT License. See [LICENSE](LICENSE).
