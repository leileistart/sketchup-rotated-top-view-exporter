# frozen_string_literal: true

require 'minitest/autorun'
require_relative '../su_top_view_exporter/top_view_exporter'

class TopViewExporterHelperTest < Minitest::Test
  def test_normalize_angle_wraps_values
    assert_equal 0.0, TopViewExporter.normalize_angle(360)
    assert_equal 315.0, TopViewExporter.normalize_angle(-45)
    assert_equal 12.5, TopViewExporter.normalize_angle(372.5)
  end

  def test_up_components_match_top_view_rotation
    assert_in_delta 0.0, TopViewExporter.up_components(0)[0], 0.000001
    assert_in_delta 1.0, TopViewExporter.up_components(0)[1], 0.000001

    assert_in_delta(-1.0, TopViewExporter.up_components(90)[0], 0.000001)
    assert_in_delta 0.0, TopViewExporter.up_components(90)[1], 0.000001
  end

  def test_export_options_use_integer_dimensions
    opts = TopViewExporter.export_options(4000.9, '3000')

    assert_equal '4000', opts['Width']
    assert_equal '3000', opts['Height']
    assert_equal true, opts['Antialias']
    assert_equal false, opts['Transparent']
  end

  def test_validate_camera_slot_accepts_only_five_slots
    assert_equal 1, TopViewExporter.validate_camera_slot('1')
    assert_equal 5, TopViewExporter.validate_camera_slot(5)

    assert_raises(ArgumentError) { TopViewExporter.validate_camera_slot(0) }
    assert_raises(ArgumentError) { TopViewExporter.validate_camera_slot(6) }
  end

  def test_locked_export_size_preserves_viewport_aspect
    assert_equal [5000, 2500], TopViewExporter.locked_export_size(width: 5000, aspect: 2.0)
    assert_equal [6000, 3000], TopViewExporter.locked_export_size(height: 3000, aspect: 2.0)
  end
end
