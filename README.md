# SketchUp 顶视图旋转导出插件

[中文](README.md) | [English](README.en.md)

> 面向建筑、景观、规划、总图设计工作流的 SketchUp 小工具：  
> 在保持 **平行投影 + 严格顶视图** 的前提下，自由旋转导出画面方向。

[下载最新版 RBZ 安装包](https://github.com/leileistart/sketchup-rotated-top-view-exporter/releases/download/v3.1.1/TopViewExporter.rbz)

![问题与解决思路](docs/images/problem-solution.svg)

## 这个插件解决什么痛点？

在 SketchUp 里做总平面、景观场地、道路桥梁、园区规划时，经常会遇到这样的情况：

- 模型本身是斜向布置的，不跟世界坐标轴平行。
- SketchUp 默认的“顶视图 + 平行投影”只能沿世界坐标系看下去。
- 导出的总平面图会是斜的，不方便排版、汇报和后期制图。
- 如果手动用鼠标旋转视角，画面方向虽然对了，但相机已经不再是严格顶视图，导出的图不够正交。

这个插件的目标很简单：

**不旋转模型，不破坏坐标，不改变几何体，只旋转顶视图画面方向。**

它会让相机仍然从正上方看模型，并保持平行投影；同时旋转相机的“向上方向”，让导出的图片按你想要的方向摆正。

## 适合谁用？

这个插件主要面向：

- 建筑设计师
- 景观设计师
- 规划设计师
- 总图设计人员
- 道路、桥梁、市政场景下需要导出正交总平面的 SketchUp 用户

如果你经常需要从 SketchUp 导出总平面、彩平、分析底图、汇报底图，这个插件就是为这种小而烦的重复问题准备的。

## 主要特点

![功能总览](docs/images/feature-overview.svg)

### 1. 严格保持顶视图

插件不是靠鼠标“差不多转到俯视”。

它会保持相机从模型正上方垂直向下看，所以导出的仍然是正交顶平面图，适合继续放进 Photoshop、Illustrator、CAD 或汇报图版里使用。

### 2. 画面方向可以自由旋转

你可以输入任意角度，也可以使用常用角度按钮：

- 0 度
- 15 度
- 30 度
- 45 度
- 60 度
- 90 度
- 135 度
- 180 度

### 3. 可以用两点划线确定角度

如果你不知道场地到底偏转了多少度，可以直接在模型里沿道路、建筑边界、场地主轴点两下。

插件会根据这条线自动计算角度，然后把顶视图旋转到这个方向。

### 4. 智能检测模型主方向

插件可以扫描模型里的水平边线，尝试分析主要方向。

这个功能适合模型线条比较规整的情况。如果模型里曲线、装饰线、杂线很多，更推荐使用“两点划线确定角度”，会更可控。

### 5. 支持保存多个视角

可以保存 5 个临时视角槽位。

比如：

- 视角 1：场地主轴方向
- 视角 2：道路方向
- 视角 3：建筑群方向
- 视角 4：汇报图方向
- 视角 5：原始工作视角

注意：当前版本的视角槽位只在本次 SketchUp 会话内有效，重启 SketchUp 后会清空。

### 6. 高分辨率导出锁定当前视口比例

高分辨率导出时，图片比例会锁定为当前 SketchUp 建模视口的比例。

也就是说：

- 你改宽度，高度会自动按比例变化。
- 你改高度，宽度会自动按比例变化。
- SketchUp 窗口变了，比例也会跟着变。
- 换显示器、调整工具栏或停靠面板后，比例也会按当前界面重新计算。

![工作流程](docs/images/workflow.svg)

## 安装方法

1. 下载 [TopViewExporter.rbz](https://github.com/leileistart/sketchup-rotated-top-view-exporter/releases/download/v3.1.1/TopViewExporter.rbz)。
2. 打开 SketchUp。
3. 点击菜单：`扩展程序 -> 扩展程序管理器`。
4. 点击 `安装扩展`。
5. 选择下载好的 `TopViewExporter.rbz`。
6. 安装完成后重启 SketchUp。

如果没有看到工具栏按钮：

1. 点击菜单：`视图 -> 工具栏`。
2. 勾选 `顶视图旋转导出`。
3. 可以把按钮拖到常用工具栏区域。

## 使用方法

安装后，可以从两个入口打开：

```text
扩展程序 -> 顶视图旋转导出 -> 打开工具面板
```

或者点击工具栏上的插件图标。

推荐工作流程：

1. 打开模型。
2. 点击插件工具栏按钮，打开工具面板。
3. 点击 `手绘划线确定角度`。
4. 在模型里沿你希望摆正的方向点两个点。
5. 确认角度并应用。
6. 点击 `导出当前视图` 或设置高分辨率尺寸后导出。

## 面板功能说明

![工具面板说明](docs/images/panel-guide.svg)

| 区域 | 用途 |
| --- | --- |
| 旋转顶视图 | 输入角度或点击常用角度按钮 |
| 取角 | 通过划线或智能检测得到场地主方向 |
| 视角槽位 | 保存和恢复多个临时相机视角 |
| 导出 | 导出当前视图或高分辨率图片 |

## 常见问题

### 这个插件会不会旋转我的模型？

不会。

插件只调整相机视角，不会移动、旋转或修改模型里的任何几何体。

### 为什么不用 SketchUp 自带的顶视图？

SketchUp 自带顶视图固定跟世界坐标系对齐。如果场地是斜向的，导出的总平面也会斜。

这个插件保留顶视图的正交关系，同时让画面方向可以按场地旋转。

### 为什么不用鼠标手动旋转到俯视？

鼠标手动旋转很难保证相机仍然是严格垂直向下。看起来像顶视图，但导出的图可能已经有轻微透视或倾斜。

这个插件的核心就是让画面能旋转，但相机仍然保持严格顶视图。

### 智能检测角度什么时候不准？

当模型里有大量曲线、装饰线、地形等高线、非主体线段时，智能检测可能会受到干扰。

这时建议使用 `手绘划线确定角度`，直接沿道路边、建筑边或场地主轴点两下。

## 版本

当前版本：`v3.1.1`

Release 下载页：  
https://github.com/leileistart/sketchup-rotated-top-view-exporter/releases/tag/v3.1.1

## 开发与测试

如果你只是安装使用，可以忽略这一节。

运行辅助测试：

```powershell
ruby test\top_view_exporter_helper_test.rb
```

重新打包 RBZ：

```powershell
Compress-Archive -LiteralPath 'su_top_view_exporter\top_view_exporter.rb','su_top_view_exporter\top_view_exporter_icon.svg','su_top_view_exporter\安装说明.txt' -DestinationPath 'TopViewExporter.zip' -Force
Copy-Item -LiteralPath 'TopViewExporter.zip' -Destination 'TopViewExporter.rbz' -Force
Remove-Item -LiteralPath 'TopViewExporter.zip' -Force
```

## 兼容性

- SketchUp 2020 及以上版本
- Windows / macOS
- 主要在 Windows + SketchUp 2024 环境下开发和验证

## 许可证

MIT License。详见 [LICENSE](LICENSE)。
