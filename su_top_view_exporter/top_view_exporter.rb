# frozen_string_literal: true

# ============================================================================
# Top View Exporter - SketchUp 顶视图旋转导出插件
# ============================================================================
# 保持相机垂直向下和平行投影，仅旋转相机 up 向量，从而得到可旋转的
# 正交顶视图，而不旋转模型本身。
# ============================================================================

begin
  require 'json'
  require 'sketchup'
  require 'extensions'
rescue LoadError
  # Allows helper tests to load this file outside SketchUp.
end

module TopViewExporter
  VERSION = '3.1.1'
  NAME = '顶视图旋转导出'
  PREF_KEY = 'TopViewExporter'
  CAMERA_SLOT_COUNT = 5
  DEFAULT_WIDTH = 4000
  DEFAULT_HEIGHT = 3000

  @saved_cameras = {}
  @dialog = nil
  @loaded = false

  class << self
    attr_reader :saved_cameras
  end

  # --------------------------------------------------------------------------
  # Testable helpers
  # --------------------------------------------------------------------------
  def self.normalize_angle(angle)
    value = angle.to_f % 360.0
    value += 360.0 if value.negative?
    value.round(6)
  end

  def self.up_components(angle_deg)
    rad = normalize_angle(angle_deg) * Math::PI / 180.0
    [-Math.sin(rad), Math.cos(rad), 0.0]
  end

  def self.up_vector(angle_deg)
    x, y, z = up_components(angle_deg)
    Geom::Vector3d.new(x, y, z)
  end

  def self.export_options(width, height)
    {
      'Width' => width.to_i.to_s,
      'Height' => height.to_i.to_s,
      'Antialias' => true,
      'Transparent' => false
    }
  end

  def self.locked_export_size(width: nil, height: nil, aspect: 1.0)
    ratio = aspect.to_f
    ratio = 1.0 if ratio <= 0.0

    if width && width.to_i > 0
      w = width.to_i
      h = [(w / ratio).round, 1].max
    elsif height && height.to_i > 0
      h = height.to_i
      w = [(h * ratio).round, 1].max
    else
      w = DEFAULT_WIDTH
      h = [(w / ratio).round, 1].max
    end

    [w, h]
  end

  def self.validate_camera_slot(slot)
    value = slot.to_i
    unless value.between?(1, CAMERA_SLOT_COUNT)
      raise ArgumentError, "视角槽位必须在 1-#{CAMERA_SLOT_COUNT} 之间"
    end

    value
  end

  def self.extension_dir
    if defined?(__dir__)
      __dir__
    else
      File.dirname(__FILE__)
    end
  end

  def self.icon_path
    File.join(extension_dir, 'top_view_exporter_icon.svg')
  end

  # --------------------------------------------------------------------------
  # Camera
  # --------------------------------------------------------------------------
  def self.set_rotated_top_view(angle_deg = 0.0)
    model = Sketchup.active_model
    return false unless model

    view = model.active_view
    camera = view.camera
    bounds = model.bounds

    if bounds.empty?
      UI.messagebox('当前模型为空，无法计算顶视图范围。', MB_OK, NAME)
      return false
    end

    center = Geom::Point3d.new(
      (bounds.min.x + bounds.max.x) / 2.0,
      (bounds.min.y + bounds.max.y) / 2.0,
      (bounds.min.z + bounds.max.z) / 2.0
    )

    diagonal = Math.sqrt(
      (bounds.max.x - bounds.min.x)**2 +
      (bounds.max.y - bounds.min.y)**2 +
      (bounds.max.z - bounds.min.z)**2
    )
    distance = [diagonal * 1.5, 1000.0].max

    camera.perspective = false
    eye = Geom::Point3d.new(center.x, center.y, center.z + distance)
    target = Geom::Point3d.new(center.x, center.y, center.z)
    camera.set(eye, target, up_vector(angle_deg))

    Sketchup.write_default(PREF_KEY, 'last_angle', normalize_angle(angle_deg).to_s)
    view.zoom_extents
    view.refresh
    update_panel_status("已应用 #{format_angle(angle_deg)}° 顶视图")
    true
  rescue StandardError => e
    show_error('设置旋转顶视图失败', e)
    false
  end

  def self.camera_to_hash(camera)
    {
      eye: point_to_a(camera.eye),
      target: point_to_a(camera.target),
      up: vector_to_a(camera.up),
      perspective: camera.perspective?,
      fov: camera.fov
    }
  end

  def self.save_camera(slot = 1)
    slot = validate_camera_slot(slot)
    model = Sketchup.active_model
    return false unless model

    @saved_cameras[slot] = camera_to_hash(model.active_view.camera)
    update_panel_slots
    UI.messagebox("当前视角已保存到视角 #{slot}。", MB_OK, NAME)
    true
  rescue StandardError => e
    show_error('保存视角失败', e)
    false
  end

  def self.restore_camera(slot = 1)
    slot = validate_camera_slot(slot)
    state = @saved_cameras[slot]

    unless state
      UI.messagebox("视角 #{slot} 还没有保存。", MB_OK, NAME)
      return false
    end

    model = Sketchup.active_model
    return false unless model

    camera = model.active_view.camera
    camera.perspective = state[:perspective]
    camera.set(
      Geom::Point3d.new(*state[:eye]),
      Geom::Point3d.new(*state[:target]),
      Geom::Vector3d.new(*state[:up])
    )
    camera.fov = state[:fov] if state[:perspective]
    model.active_view.refresh
    update_panel_status("已恢复视角 #{slot}")
    true
  rescue StandardError => e
    show_error('恢复视角失败', e)
    false
  end

  def self.point_to_a(point)
    [point.x, point.y, point.z]
  end

  def self.vector_to_a(vector)
    [vector.x, vector.y, vector.z]
  end

  # --------------------------------------------------------------------------
  # Export
  # --------------------------------------------------------------------------
  def self.export_current_view
    model = Sketchup.active_model
    return false unless model

    filepath = ask_export_path('导出当前顶视图', 'topview.png')
    return false unless filepath

    view = model.active_view
    write_view_image(view, filepath, view.vpwidth, view.vpheight)
  end

  def self.export_high_res
    model = Sketchup.active_model
    return false unless model

    filepath = ask_export_path('导出高分辨率顶视图', 'topview_hd.png')
    return false unless filepath

    aspect = viewport_aspect(model.active_view)
    prompts = ["宽度 (px，当前视口比例 #{aspect.round(4)}:1，自动计算高度)"]
    defaults = [
      Sketchup.read_default(PREF_KEY, 'last_width', DEFAULT_WIDTH).to_s
    ]
    input = UI.inputbox(prompts, defaults, '设置导出尺寸')
    return false unless input

    width, height = locked_export_size(width: input[0], aspect: aspect)

    if width < 100 || height < 100
      UI.messagebox('导出尺寸不能小于 100 px。', MB_OK, NAME)
      return false
    end

    Sketchup.write_default(PREF_KEY, 'last_width', width.to_s)
    Sketchup.write_default(PREF_KEY, 'last_height', height.to_s)
    write_view_image(model.active_view, filepath, width, height)
  end

  def self.export_high_res_size(width, height)
    model = Sketchup.active_model
    return false unless model

    width = width.to_i
    height = height.to_i
    if width < 100 || height < 100
      UI.messagebox('导出尺寸不能小于 100 px。', MB_OK, NAME)
      return false
    end

    filepath = ask_export_path('导出高分辨率顶视图', 'topview_hd.png')
    return false unless filepath

    Sketchup.write_default(PREF_KEY, 'last_width', width.to_s)
    Sketchup.write_default(PREF_KEY, 'last_height', height.to_s)
    write_view_image(model.active_view, filepath, width, height)
  end

  def self.viewport_aspect(view = nil)
    view ||= Sketchup.active_model.active_view
    width = view.vpwidth.to_f
    height = view.vpheight.to_f
    return 1.0 if width <= 0.0 || height <= 0.0

    width / height
  rescue StandardError
    1.0
  end

  def self.ask_export_path(title, default_name)
    default_dir = Sketchup.read_default(PREF_KEY, 'last_dir', '')
    default_dir = '' unless File.directory?(default_dir.to_s)

    filepath = UI.savepanel(title, default_dir.to_s, default_name)
    return nil unless filepath

    filepath =~ /\.(png|jpg|jpeg|bmp|tif|tiff)$/i ? filepath : "#{filepath}.png"
  end

  def self.write_view_image(view, filepath, width, height)
    opts = export_options(width, height).merge('filename' => filepath)

    success = begin
      view.write_image(opts)
    rescue ArgumentError, TypeError
      view.write_image(filepath, width.to_i, height.to_i, true, 0.92)
    end

    if success
      Sketchup.write_default(PREF_KEY, 'last_dir', File.dirname(filepath))
      update_panel_status("导出成功：#{filepath}")
      UI.messagebox("导出成功！\n\n#{filepath}", MB_OK, NAME)
      true
    else
      UI.messagebox('导出失败，请检查保存路径和文件权限。', MB_OK, NAME)
      false
    end
  rescue StandardError => e
    show_error('导出失败', e)
    false
  end

  # --------------------------------------------------------------------------
  # Angle detection
  # --------------------------------------------------------------------------
  def self.detect_angle
    result = detected_angles.first

    unless result
      UI.messagebox('未检测到明显的水平边线方向，请手动输入角度或使用划线取角。', MB_OK, NAME)
      return nil
    end

    choices = detected_angles.map.with_index do |item, index|
      "#{index + 1}. #{format_angle(item[:angle])}°，权重 #{item[:strength].round(1)}"
    end.join("\n")

    input = UI.inputbox(
      ['旋转角度 (0-359°)'],
      [format_angle(result[:angle])],
      "检测到的主要方向：\n\n#{choices}\n\n可直接确认推荐角度，也可手动修改。"
    )
    return nil unless input

    angle = input[0].to_f
    set_rotated_top_view(angle)
    angle
  rescue StandardError => e
    show_error('智能检测角度失败', e)
    nil
  end

  def self.detected_angles
    model = Sketchup.active_model
    return [] unless model

    angles = Hash.new(0.0)
    state = { count: 0, limit: 20_000 }
    identity = Geom::Transformation.new
    analyze_entities(model.active_entities, identity, angles, state)

    merge_angles(angles).first(5)
  end

  def self.analyze_entities(entities, transform, angles, state)
    entities.each do |entity|
      break if state[:count] >= state[:limit]

      if entity.is_a?(Sketchup::Edge)
        analyze_edge(entity, transform, angles)
        state[:count] += 1
      elsif entity.is_a?(Sketchup::Group)
        analyze_entities(entity.entities, transform * entity.transformation, angles, state)
      elsif entity.is_a?(Sketchup::ComponentInstance)
        analyze_entities(entity.definition.entities, transform * entity.transformation, angles, state)
      end
    end
  rescue StandardError
    nil
  end

  def self.analyze_edge(edge, transform, angles)
    p1 = edge.start.position.transform(transform)
    p2 = edge.end.position.transform(transform)
    dx = p2.x - p1.x
    dy = p2.y - p1.y
    dz = p2.z - p1.z
    xy_length = Math.sqrt(dx * dx + dy * dy)

    return if xy_length < 0.001
    return if dz.abs > xy_length * 0.05

    angle = normalize_angle(Math.atan2(dy, dx) * 180.0 / Math::PI) % 180.0
    angles[angle.round] += xy_length
  rescue StandardError
    nil
  end

  def self.merge_angles(angles)
    merged = []

    angles.sort_by { |_, strength| -strength }.each do |angle, strength|
      next if strength < 10.0

      existing = merged.find { |item| angular_distance_180(item[:angle], angle) < 2.0 }
      if existing
        total = existing[:strength] + strength
        existing[:angle] = ((existing[:angle] * existing[:strength]) + (angle * strength)) / total
        existing[:strength] = total
      else
        merged << { angle: angle.to_f, strength: strength }
      end
    end

    merged.sort_by { |item| -item[:strength] }
  end

  def self.angular_distance_180(a, b)
    diff = (a.to_f - b.to_f).abs % 180.0
    [diff, 180.0 - diff].min
  end

  # --------------------------------------------------------------------------
  # Line tool
  # --------------------------------------------------------------------------
  class LineTool
    def initialize
      @points = []
      @hover_point = nil
    end

    def activate
      @points = []
      @hover_point = nil
      Sketchup.status_text = "#{TopViewExporter::NAME}: 点击第一点"
    end

    def deactivate(view)
      Sketchup.status_text = ''
      view.invalidate
    end

    def onMouseMove(_flags, x, y, view)
      ip = view.inputpoint(x, y)
      @hover_point = ip.valid? ? ip.position : nil
      view.invalidate
    end

    def onLButtonUp(_flags, x, y, view)
      ip = view.inputpoint(x, y)
      return unless ip.valid?

      @points << ip.position

      if @points.length == 1
        Sketchup.status_text = "#{TopViewExporter::NAME}: 点击第二点"
      elsif @points.length == 2
        finish(view)
      end

      view.invalidate
    end

    def finish(view)
      angle = angle_from_points(@points[0], @points[1])
      if angle.nil?
        UI.messagebox('两点距离太近，无法计算角度。', MB_OK, TopViewExporter::NAME)
        Sketchup.active_model.select_tool(nil)
        return
      end

      result = UI.messagebox(
        "检测到角度：#{TopViewExporter.format_angle(angle)}°\n\n是否应用为旋转顶视图？",
        MB_YESNO,
        TopViewExporter::NAME
      )
      TopViewExporter.set_rotated_top_view(angle) if result == IDYES
      Sketchup.active_model.select_tool(nil)
      view.invalidate
    end

    def angle_from_points(a, b)
      dx = b.x - a.x
      dy = b.y - a.y
      return nil if Math.sqrt(dx * dx + dy * dy) < 0.001

      TopViewExporter.normalize_angle(Math.atan2(dy, dx) * 180.0 / Math::PI)
    end

    def draw(view)
      draw_points(view)
      draw_preview_line(view)
    end

    def draw_points(view)
      @points.each { |pt| view.draw_points(pt, 10, 6, 'red') }
    end

    def draw_preview_line(view)
      return if @points.empty?

      endpoint = @points[1] || @hover_point
      return unless endpoint

      view.drawing_color = 'red'
      view.line_width = 3
      view.draw(GL_LINES, @points[0], endpoint)

      angle = angle_from_points(@points[0], endpoint)
      return unless angle

      mid = Geom::Point3d.new(
        (@points[0].x + endpoint.x) / 2.0,
        (@points[0].y + endpoint.y) / 2.0,
        (@points[0].z + endpoint.z) / 2.0
      )
      view.draw_text(mid, "#{TopViewExporter.format_angle(angle)}°", bold: true, font_size: 16, color: 'red')
    end

    def onCancel(_reason, view)
      Sketchup.active_model.select_tool(nil)
      view.invalidate
    end

    def getExtents
      bounds = Geom::BoundingBox.new
      @points.each { |pt| bounds.add(pt) }
      bounds.add(@hover_point) if @hover_point
      bounds
    end
  end

  def self.start_line_tool
    Sketchup.active_model.select_tool(LineTool.new)
  end

  # --------------------------------------------------------------------------
  # Dialog
  # --------------------------------------------------------------------------
  def self.show_dialog
    unless defined?(UI::HtmlDialog)
      UI.messagebox('当前 SketchUp 版本不支持 HtmlDialog，请使用菜单命令。', MB_OK, NAME)
      return
    end

    @dialog ||= build_dialog
    @dialog.set_html(dialog_html)
    @dialog.show
    update_panel_slots
    update_panel_status('面板已打开')
  end

  def self.build_dialog
    dialog = UI::HtmlDialog.new(
      dialog_title: NAME,
      preferences_key: "#{PREF_KEY}_dialog",
      scrollable: true,
      resizable: true,
      width: 360,
      height: 560,
      style: UI::HtmlDialog::STYLE_DIALOG
    )

    dialog.add_action_callback('applyAngle') { |_ctx, angle| set_rotated_top_view(angle.to_f) }
    dialog.add_action_callback('startLineTool') { |_ctx| start_line_tool }
    dialog.add_action_callback('detectAngle') { |_ctx| detect_angle }
    dialog.add_action_callback('saveSlot') { |_ctx, slot| save_camera(slot) }
    dialog.add_action_callback('restoreSlot') { |_ctx, slot| restore_camera(slot) }
    dialog.add_action_callback('exportCurrent') { |_ctx| export_current_view }
    dialog.add_action_callback('exportHighRes') { |_ctx| export_high_res }
    dialog.add_action_callback('exportHighResSize') { |_ctx, width, height| export_high_res_size(width, height) }

    dialog
  end

  def self.dialog_html
    last_angle = Sketchup.read_default(PREF_KEY, 'last_angle', '0')
    aspect = viewport_aspect
    default_width = Sketchup.read_default(PREF_KEY, 'last_width', DEFAULT_WIDTH).to_i
    default_width = DEFAULT_WIDTH if default_width < 100
    default_width, default_height = locked_export_size(width: default_width, aspect: aspect)
    slot_rows = (1..CAMERA_SLOT_COUNT).map do |slot|
      <<~HTML
        <div class="slot">
          <span id="slot-#{slot}" class="slot-name">视角 #{slot}</span>
          <button onclick="sketchup.saveSlot('#{slot}')">保存</button>
          <button onclick="sketchup.restoreSlot('#{slot}')">恢复</button>
        </div>
      HTML
    end.join

    <<~HTML
      <!doctype html>
      <html>
      <head>
        <meta charset="utf-8">
        <style>
          body { margin: 0; padding: 16px; font: 13px/1.45 -apple-system, BlinkMacSystemFont, "Segoe UI", "Microsoft YaHei", sans-serif; color: #1f2933; background: #f6f7f8; }
          h1 { font-size: 18px; margin: 0 0 12px; }
          h2 { font-size: 14px; margin: 18px 0 8px; }
          .row { display: flex; gap: 8px; align-items: center; margin: 8px 0; }
          input { width: 92px; padding: 6px 8px; border: 1px solid #b8c0c8; border-radius: 4px; }
          button { padding: 6px 10px; border: 1px solid #8794a1; border-radius: 4px; background: #fff; color: #1f2933; cursor: pointer; }
          button.primary { background: #0f6b63; border-color: #0f6b63; color: #fff; }
          button:hover { filter: brightness(0.96); }
          .grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 6px; }
          .stack { display: grid; gap: 8px; }
          .export-size { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
          .field label { display: block; margin-bottom: 4px; color: #40505f; }
          .field input { box-sizing: border-box; width: 100%; }
          .hint { margin: 4px 0 8px; color: #65717d; font-size: 12px; }
          .slot { display: grid; grid-template-columns: 1fr auto auto; gap: 6px; align-items: center; margin: 6px 0; }
          .slot-name { white-space: nowrap; }
          .status { margin-top: 16px; padding: 8px; border-left: 3px solid #0f6b63; background: #fff; min-height: 20px; }
        </style>
      </head>
      <body>
        <h1>#{NAME}</h1>

        <h2>旋转顶视图</h2>
        <div class="row">
          <input id="angle" type="number" min="0" max="359.999" step="0.1" value="#{last_angle}">
          <button class="primary" onclick="applyAngle()">应用</button>
        </div>
        <div class="grid">
          <button onclick="setAngle(0)">0°</button>
          <button onclick="setAngle(15)">15°</button>
          <button onclick="setAngle(30)">30°</button>
          <button onclick="setAngle(45)">45°</button>
          <button onclick="setAngle(60)">60°</button>
          <button onclick="setAngle(90)">90°</button>
          <button onclick="setAngle(135)">135°</button>
          <button onclick="setAngle(180)">180°</button>
        </div>

        <h2>取角</h2>
        <div class="stack">
          <button onclick="sketchup.startLineTool()">手绘划线确定角度</button>
          <button onclick="sketchup.detectAngle()">智能检测角度</button>
        </div>

        <h2>视角槽位</h2>
        #{slot_rows}

        <h2>导出</h2>
        <div class="hint">高分辨率导出锁定当前建模视口比例：#{aspect.round(4)}:1</div>
        <div class="export-size">
          <div class="field">
            <label for="export-width">宽度</label>
            <input id="export-width" type="number" min="100" step="1" value="#{default_width}" oninput="syncSize('width')">
          </div>
          <div class="field">
            <label for="export-height">高度</label>
            <input id="export-height" type="number" min="100" step="1" value="#{default_height}" oninput="syncSize('height')">
          </div>
        </div>
        <div class="stack">
          <button onclick="sketchup.exportCurrent()">导出当前视图</button>
          <button onclick="exportHighResLocked()">导出高分辨率视图</button>
        </div>

        <div id="status" class="status">就绪</div>

        <script>
          var viewportAspect = #{aspect};
          var syncing = false;
          function setAngle(value) {
            document.getElementById('angle').value = value;
            applyAngle();
          }
          function applyAngle() {
            sketchup.applyAngle(document.getElementById('angle').value || '0');
          }
          function setStatus(text) {
            document.getElementById('status').textContent = text;
          }
          function setSlot(slot, saved) {
            var el = document.getElementById('slot-' + slot);
            if (el) el.textContent = saved ? ('视角 ' + slot + ' 已保存') : ('视角 ' + slot);
          }
          function syncSize(source) {
            if (syncing) return;
            syncing = true;
            var width = document.getElementById('export-width');
            var height = document.getElementById('export-height');
            if (source === 'width') {
              var w = parseInt(width.value || '0', 10);
              if (w > 0) height.value = Math.max(1, Math.round(w / viewportAspect));
            } else {
              var h = parseInt(height.value || '0', 10);
              if (h > 0) width.value = Math.max(1, Math.round(h * viewportAspect));
            }
            syncing = false;
          }
          function exportHighResLocked() {
            syncSize('width');
            sketchup.exportHighResSize(
              document.getElementById('export-width').value,
              document.getElementById('export-height').value
            );
          }
        </script>
      </body>
      </html>
    HTML
  end

  def self.update_panel_status(text)
    return unless @dialog

    @dialog.execute_script("setStatus(#{text.to_s.to_json})")
  rescue StandardError
    nil
  end

  def self.update_panel_slots
    return unless @dialog

    (1..CAMERA_SLOT_COUNT).each do |slot|
      @dialog.execute_script("setSlot(#{slot}, #{@saved_cameras.key?(slot) ? 'true' : 'false'})")
    end
  rescue StandardError
    nil
  end

  # --------------------------------------------------------------------------
  # UI registration
  # --------------------------------------------------------------------------
  def self.register_ui
    return if @loaded

    command = UI::Command.new(NAME) { show_dialog }
    command.tooltip = NAME
    command.status_bar_text = '打开旋转顶视图导出面板'
    if File.exist?(icon_path)
      command.small_icon = icon_path
      command.large_icon = icon_path
    end

    toolbar = UI::Toolbar.new(NAME)
    toolbar.add_item(command)
    toolbar.show

    menu = UI.menu('extensions')
    submenu = menu.add_submenu(NAME)
    submenu.add_item('打开工具面板') { show_dialog }
    submenu.add_separator
    submenu.add_item('设置旋转角度...') { prompt_angle }
    [0, 15, 30, 45, 60, 90, 135, 180].each do |angle|
      submenu.add_item("常用角度 -> #{angle}°") { set_rotated_top_view(angle) }
    end
    submenu.add_separator
    submenu.add_item('智能检测角度...') { detect_angle }
    submenu.add_item('手绘划线确定角度') { start_line_tool }
    submenu.add_separator
    (1..CAMERA_SLOT_COUNT).each do |slot|
      submenu.add_item("保存当前视角到 #{slot}") { save_camera(slot) }
      submenu.add_item("恢复视角 #{slot}") { restore_camera(slot) }
    end
    submenu.add_separator
    submenu.add_item('导出当前视图...') { export_current_view }
    submenu.add_item('导出高分辨率视图...') { export_high_res }
    submenu.add_separator
    submenu.add_item("关于 #{NAME} v#{VERSION}") { about }

    @loaded = true
    puts "#{NAME} v#{VERSION} 已加载"
  end

  def self.prompt_angle
    input = UI.inputbox(
      ['旋转角度 (0-359°)'],
      [Sketchup.read_default(PREF_KEY, 'last_angle', '0').to_s],
      '设置旋转顶视图角度'
    )
    return unless input

    set_rotated_top_view(input[0].to_f)
  end

  def self.about
    UI.messagebox(
      "#{NAME} v#{VERSION}\n\n" \
      "保持平行投影和垂直顶视图，只旋转相机 up 向量。\n" \
      "可通过工具栏按钮打开图形化面板，支持划线取角、智能检测、多个视角槽位和导出。",
      MB_OK,
      NAME
    )
  end

  def self.format_angle(angle)
    value = normalize_angle(angle)
    value == value.to_i ? value.to_i.to_s : value.round(2).to_s
  end

  def self.show_error(title, error)
    message = "#{title}：\n#{error.class}: #{error.message}"
    puts message
    UI.messagebox(message, MB_OK, NAME) if defined?(UI)
  end
end

TopViewExporter.register_ui if defined?(Sketchup) && defined?(UI)
